import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/vip/vip_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _vipTimeout = Duration(seconds: 15);

class VipException extends ApiException {
  const VipException(super.message, {super.statusCode});
}

class VipService {
  Future<List<VipTierModel>> getActiveTiers() async {
    final data = await _requestPublicJson(
      () => http.get(
        Uri.parse('$baseUrl/vip/tiers'),
        headers: const {'Content-Type': 'application/json'},
      ),
      fallbackError: 'Không thể tải danh sách hạng VIP.',
    );
    final rawItems = data['items'];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(VipTierModel.fromJson)
        .toList(growable: false);
  }

  Future<MyVipOverviewModel> getMyVipOverview() async {
    final data = await _requestJson(
      (headers) => http.get(Uri.parse('$baseUrl/vip/me'), headers: headers),
      fallbackError: 'Không thể tải thông tin hạng thành viên VIP.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      return const MyVipOverviewModel();
    }
    return MyVipOverviewModel.fromJson(item);
  }

  Future<List<VipTierModel>> getAdminTiers() async {
    final data = await _requestJson(
      (headers) =>
          http.get(Uri.parse('$baseUrl/vip/admin/tiers'), headers: headers),
      fallbackError: 'Không thể tải danh sách cấp VIP quản trị.',
    );
    final rawItems = data['items'];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(VipTierModel.fromJson)
        .toList(growable: false);
  }

  Future<VipTierModel> updateAdminTier(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final data = await _requestJson(
      (headers) => http.patch(
        Uri.parse('$baseUrl/vip/admin/tiers/$id'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể cập nhật cấp VIP.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VipException('Phản hồi cập nhật cấp VIP không hợp lệ.');
    }
    return VipTierModel.fromJson(item);
  }

  Future<List<VipMemberModel>> getAdminMembers({
    String? search,
    int? hangVipId,
    String? trangThai,
  }) async {
    final uri = Uri.parse('$baseUrl/vip/admin/members').replace(
      queryParameters: {
        'page': '1',
        'pageSize': '50',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (hangVipId != null) 'hang_vip_id': '$hangVipId',
        if (trangThai != null && trangThai.isNotEmpty) 'trang_thai': trangThai,
      },
    );
    final data = await _requestJson(
      (headers) => http.get(uri, headers: headers),
      fallbackError: 'Không thể tải danh sách thành viên VIP.',
    );
    final rawItems = data['items'];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(VipMemberModel.fromJson)
        .toList(growable: false);
  }

  Future<VipMemberModel> adjustMemberVip(
    int userId, {
    int? hangVipId,
    String? trangThai,
    required String lyDo,
  }) async {
    final payload = <String, dynamic>{
      'hang_vip_id': ?hangVipId,
      if (trangThai != null && trangThai.isNotEmpty) 'trang_thai': trangThai,
      'ly_do': lyDo.trim(),
    };
    final data = await _requestJson(
      (headers) => http.patch(
        Uri.parse('$baseUrl/vip/admin/members/$userId'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      fallbackError: 'Không thể điều chỉnh hạng VIP.',
    );
    final item = data['item'];
    if (item is! Map<String, dynamic>) {
      throw const VipException('Phản hồi điều chỉnh VIP không hợp lệ.');
    }
    return VipMemberModel.fromJson(item);
  }

  Future<Map<String, dynamic>> _requestPublicJson(
    Future<http.Response> Function() request, {
    required String fallbackError,
  }) async {
    try {
      final response = await request().timeout(_vipTimeout);
      return _decodeVipResponse(response, fallbackError: fallbackError);
    } on VipException {
      rethrow;
    } on TimeoutException {
      throw const VipException('Kết nối máy chủ quá thời gian chờ.');
    } on http.ClientException {
      throw const VipException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw VipException(fallbackError);
    }
  }

  Future<Map<String, dynamic>> _requestJson(
    Future<http.Response> Function(Map<String, String> headers) request, {
    required String fallbackError,
  }) async {
    try {
      final response = await AuthService.authorizedSend(
        request,
      ).timeout(_vipTimeout);
      return _decodeVipResponse(response, fallbackError: fallbackError);
    } on VipException {
      rethrow;
    } on AuthException catch (e) {
      throw VipException(e.message, statusCode: e.statusCode);
    } on TimeoutException {
      throw const VipException('Kết nối máy chủ quá thời gian chờ.');
    } on http.ClientException {
      throw const VipException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw VipException(fallbackError);
    }
  }

  Map<String, dynamic> _decodeVipResponse(
    http.Response response, {
    required String fallbackError,
  }) {
    final bodyText = utf8.decode(response.bodyBytes);
    final decoded = bodyText.isNotEmpty ? jsonDecode(bodyText) : null;

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VipException(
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
