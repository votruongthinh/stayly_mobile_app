import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _voucherTimeout = Duration(seconds: 15);

class VoucherException extends ApiException {
  const VoucherException(super.message, {super.statusCode});
}

class VoucherService {
  Future<List<VoucherModel>> getPublicVouchers() async {
    final data = await _requestJson(
      (headers) =>
          http.get(Uri.parse('$baseUrl/vouchers/public'), headers: headers),
      fallbackError: 'Không thể tải danh sách mã giảm giá.',
    );
    final raw = data['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(VoucherModel.fromJson)
        .toList(growable: false);
  }

  Future<List<UserVoucherModel>> getMyWallet({String? status}) async {
    final uri = Uri.parse('$baseUrl/vouchers/my').replace(
      queryParameters: {
        if (status != null && status.isNotEmpty) 'trang_thai': status,
      },
    );
    final data = await _requestJson(
      (headers) => http.get(uri, headers: headers),
      fallbackError: 'Không thể tải ví voucher của bạn.',
    );
    final raw = data['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(UserVoucherModel.fromJson)
        .toList(growable: false);
  }

  Future<UserVoucherModel> claimVoucher({
    int? voucherId,
    String? maVoucher,
  }) async {
    final payload = <String, dynamic>{
      'voucher_id': ?voucherId,
      if (maVoucher != null && maVoucher.trim().isNotEmpty)
        'ma_voucher': maVoucher.trim().toUpperCase(),
    };
    final data = await _requestJson(
      (headers) => http.post(
        Uri.parse('$baseUrl/vouchers/claim'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể lưu mã giảm giá.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VoucherException('Phản hồi lưu mã giảm giá không hợp lệ.');
    }
    return UserVoucherModel.fromJson(item);
  }

  Future<DiscountPreviewModel> previewBookingDiscount(
    BookingDraft draft, {
    String? voucherCode,
    int? voucherKhachHangId,
  }) async {
    final payload = <String, dynamic>{
      'ma_phong': draft.roomId,
      if (draft.roomTypeId != null) 'loai_phong_id': draft.roomTypeId,
      if (draft.roomTypeId != null || draft.roomQuantity > 1)
        'so_luong_phong_dat': draft.roomQuantity,
      'ngay_den': draft.checkIn.toUtc().toIso8601String(),
      'ngay_di': draft.checkOut.toUtc().toIso8601String(),
      'so_luong_khach': draft.effectiveTotalGuests,
      'so_nguoi_lon': draft.effectiveAdults,
      'so_tre_em': draft.childrenCount,
      'do_tuoi_tre_em': draft.childrenAges,
      'so_thu_cung': draft.petsCount,
      if (voucherCode != null && voucherCode.trim().isNotEmpty)
        'voucher_code': voucherCode.trim().toUpperCase(),
      if (voucherKhachHangId != null && voucherKhachHangId > 0)
        'voucher_khach_hang_id': voucherKhachHangId,
    };

    final data = await _requestJson(
      (headers) => http.post(
        Uri.parse('$baseUrl/vouchers/preview'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể tính tạm tính ưu đãi VIP & Voucher.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VoucherException('Dữ liệu tạm tính ưu đãi không hợp lệ.');
    }
    return DiscountPreviewModel.fromJson(item);
  }

  Future<List<VoucherModel>> getAdminVouchers({
    String? search,
    String? status,
  }) async {
    final uri = Uri.parse('$baseUrl/vouchers/admin').replace(
      queryParameters: {
        'page': '1',
        'pageSize': '50',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'trang_thai': status,
      },
    );
    final data = await _requestJson(
      (headers) => http.get(uri, headers: headers),
      fallbackError: 'Không thể tải danh sách voucher quản trị.',
    );
    final raw = data['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(VoucherModel.fromJson)
        .toList(growable: false);
  }

  Future<VoucherModel> createAdminVoucher(Map<String, dynamic> payload) async {
    final data = await _requestJson(
      (headers) => http.post(
        Uri.parse('$baseUrl/vouchers/admin'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể tạo mã giảm giá.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VoucherException('Phản hồi tạo voucher không hợp lệ.');
    }
    return VoucherModel.fromJson(item);
  }

  Future<VoucherModel> updateAdminVoucher(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final data = await _requestJson(
      (headers) => http.patch(
        Uri.parse('$baseUrl/vouchers/admin/$id'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể cập nhật mã giảm giá.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VoucherException('Phản hồi cập nhật voucher không hợp lệ.');
    }
    return VoucherModel.fromJson(item);
  }

  Future<void> grantVoucherToUser(
    int voucherId, {
    required int userId,
    String? reason,
  }) async {
    await _requestJson(
      (headers) => http.post(
        Uri.parse('$baseUrl/vouchers/admin/$voucherId/grant'),
        headers: headers,
        body: jsonEncode({
          'ma_nguoi_dung': userId,
          if (reason != null && reason.trim().isNotEmpty)
            'ly_do': reason.trim(),
        }),
      ),
      fallbackError: 'Không thể cấp phát voucher cho khách hàng.',
    );
  }

  Future<void> revokeUserVoucher(int userVoucherId, String reason) async {
    await _requestJson(
      (headers) => http.patch(
        Uri.parse(
          '$baseUrl/vouchers/admin/user-vouchers/$userVoucherId/revoke',
        ),
        headers: headers,
        body: jsonEncode({'ly_do': reason.trim()}),
      ),
      fallbackError: 'Không thể thu hồi voucher.',
    );
  }

  Future<Map<String, dynamic>> _requestJson(
    Future<http.Response> Function(Map<String, String> headers) request, {
    required String fallbackError,
  }) async {
    try {
      final response = await AuthService.authorizedSend(
        request,
      ).timeout(_voucherTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      final decoded = bodyText.isNotEmpty ? jsonDecode(bodyText) : null;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw VoucherException(
          _extractError(decoded, fallbackError),
          statusCode: response.statusCode,
        );
      }

      if (decoded is Map<String, dynamic>) {
        final inner = decoded['data'];
        if (inner is Map<String, dynamic>) return inner;
        return decoded;
      }
      return const {};
    } on VoucherException {
      rethrow;
    } on AuthException catch (e) {
      throw VoucherException(e.message, statusCode: e.statusCode);
    } on TimeoutException {
      throw const VoucherException('Kết nối máy chủ quá thời gian chờ.');
    } on http.ClientException {
      throw const VoucherException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw VoucherException(fallbackError);
    }
  }

  String _extractError(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      final msg = decoded['message'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
      if (msg is List && msg.isNotEmpty) return msg.first.toString();
    }
    return fallback;
  }
}
