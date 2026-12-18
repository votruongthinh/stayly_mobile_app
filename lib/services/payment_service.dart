import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _paymentRequestTimeout = Duration(seconds: 20);

class PaymentException extends ApiException {
  const PaymentException(super.message, {super.statusCode});
}

class PaymentService {
  /// Tải ảnh QR chuyển khoản VietQR từ URL công khai backend trả trong `qr_code_url`
  /// (không phải API Stayly nên không gửi token). Trả về `null` nếu URL không hợp lệ hoặc HTTP khác 200;
  /// lỗi mạng/timeout (12 giây) được ném ra để widget hiển thị trạng thái lỗi và nút thử lại.
  Future<({Uint8List bytes, bool isSvg})?> fetchVietQrImage(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
    return (bytes: response.bodyBytes, isSvg: _isSvgPayload(response));
  }

  static bool _isSvgPayload(http.Response response) {
    final contentType = (response.headers['content-type'] ?? '').toLowerCase();
    if (contentType.contains('svg')) return true;
    final bytes = response.bodyBytes;
    if (bytes.isEmpty) return false;
    final sample = bytes.length > 256 ? bytes.sublist(0, 256) : bytes;
    final prefix = utf8
        .decode(sample, allowMalformed: true)
        .trimLeft()
        .toLowerCase();
    return prefix.startsWith('<svg') ||
        (prefix.startsWith('<?xml') && prefix.contains('<svg'));
  }

  Future<PaymentSessionResult> checkoutBooking(
    BookingDraft draft, {
    String paymentMethod = 'MOCK_WALLET',
  }) {
    final method = normalizeMockPaymentMethod(paymentMethod);
    final payload = <String, dynamic>{
      ...draft.toJson(),
      'paymentMethod': method,
    };
    return _sendPaymentRequest(
      request: (headers) => http.post(
        Uri.parse('$baseUrl/payments/checkout'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      timeoutMessage:
          'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      invalidFormatMessage:
          'Dữ liệu giao dịch thanh toán từ máy chủ không hợp lệ.',
      fallbackMessage: 'Không thể khởi tạo đơn đặt phòng và thanh toán.',
    );
  }

  Future<PaymentSessionResult> getBookingPayment(int bookingId) {
    return _sendPaymentRequest(
      request: (headers) => http.get(
        Uri.parse('$baseUrl/payments/bookings/$bookingId'),
        headers: headers,
      ),
      timeoutMessage:
          'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      invalidFormatMessage:
          'Dữ liệu thông tin thanh toán từ máy chủ không hợp lệ.',
      fallbackMessage: 'Không thể tải thông tin thanh toán.',
    );
  }

  Future<PaymentSessionResult> confirmMockPayment(
    int bookingId, {
    int? paymentId,
    String? paymentMethod,
  }) {
    final payload = <String, dynamic>{
      'paymentId': ?paymentId,
      if (paymentMethod != null)
        'paymentMethod': normalizeMockPaymentMethod(paymentMethod),
    };
    return _sendPaymentRequest(
      request: (headers) => http.post(
        Uri.parse('$baseUrl/payments/bookings/$bookingId/confirm'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      timeoutMessage: 'Kết nối xác nhận thanh toán quá thời gian chờ.',
      invalidFormatMessage: 'Phản hồi xác nhận thanh toán không hợp lệ.',
      fallbackMessage: 'Không thể xác nhận thanh toán.',
    );
  }

  Future<PaymentSessionResult> failMockPayment(
    int bookingId, {
    int? paymentId,
    String? reason,
  }) {
    final payload = <String, dynamic>{
      'paymentId': ?paymentId,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    };
    return _sendPaymentRequest(
      request: (headers) => http.post(
        Uri.parse('$baseUrl/payments/bookings/$bookingId/fail'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      timeoutMessage: 'Kết nối cập nhật trạng thái thất bại quá thời gian chờ.',
      invalidFormatMessage: 'Phản hồi cập nhật trạng thái không hợp lệ.',
      fallbackMessage: 'Không thể ghi nhận thanh toán thất bại.',
    );
  }

  Future<PaymentSessionResult> retryMockPayment(
    int bookingId, {
    String? paymentMethod,
  }) {
    final payload = <String, dynamic>{
      if (paymentMethod != null)
        'paymentMethod': normalizeMockPaymentMethod(paymentMethod),
    };
    return _sendPaymentRequest(
      request: (headers) => http.post(
        Uri.parse('$baseUrl/payments/bookings/$bookingId/retry'),
        headers: headers,
        body: jsonEncode(payload),
      ),
      timeoutMessage: 'Kết nối tạo phiên thanh toán mới quá thời gian chờ.',
      invalidFormatMessage: 'Phản hồi tạo phiên thanh toán mới không hợp lệ.',
      fallbackMessage: 'Không thể tạo phiên thanh toán mới.',
    );
  }

  Future<PaymentSessionResult> cancelBookingPayment(int bookingId) {
    return _sendPaymentRequest(
      request: (headers) => http.post(
        Uri.parse('$baseUrl/payments/bookings/$bookingId/cancel'),
        headers: headers,
      ),
      timeoutMessage:
          'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      invalidFormatMessage: 'Phản hồi hủy thanh toán từ máy chủ không hợp lệ.',
      fallbackMessage: 'Không thể hủy phiên thanh toán hiện tại.',
    );
  }

  Future<AdminPaymentPage> getAdminPayments({
    int page = 1,
    int pageSize = 10,
    String? status,
    String? search,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/payments/admin').replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          if (status != null && status.isNotEmpty) 'trang_thai': status,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final response = await AuthService.authorizedSend(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_paymentRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PaymentException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách giao dịch thanh toán.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final dataMap =
          decoded is Map<String, dynamic> &&
              decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : (decoded is Map<String, dynamic> ? decoded : null);
      if (dataMap == null) throw const FormatException();
      return AdminPaymentPage.fromJson(dataMap);
    } on PaymentException {
      rethrow;
    } on AuthException catch (error) {
      throw PaymentException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const PaymentException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const PaymentException(
        'Dữ liệu thanh toán từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const PaymentException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const PaymentException(
        'Không thể tải danh sách giao dịch thanh toán.',
      );
    }
  }

  Future<PaymentSessionResult> _sendPaymentRequest({
    required Future<http.Response> Function(Map<String, String> headers)
    request,
    required String timeoutMessage,
    required String invalidFormatMessage,
    required String fallbackMessage,
  }) => _send(
    request: request,
    parse: PaymentSessionResult.fromResponse,
    timeoutMessage: timeoutMessage,
    invalidFormatMessage: invalidFormatMessage,
    fallbackMessage: fallbackMessage,
  );

  Future<T> _send<T>({
    required Future<http.Response> Function(Map<String, String> headers)
    request,
    required T Function(dynamic decoded) parse,
    required String timeoutMessage,
    required String invalidFormatMessage,
    required String fallbackMessage,
  }) async {
    try {
      final response = await AuthService.authorizedSend(
        request,
      ).timeout(_paymentRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PaymentException(
          _errorMessage(bodyText, fallback: fallbackMessage),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      return parse(decoded);
    } on PaymentException {
      rethrow;
    } on AuthException catch (error) {
      throw PaymentException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw PaymentException(timeoutMessage);
    } on FormatException {
      throw PaymentException(invalidFormatMessage);
    } on http.ClientException {
      throw const PaymentException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw PaymentException(fallbackMessage);
    }
  }

  String _errorMessage(String body, {required String fallback}) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
        if (message is List && message.isNotEmpty) {
          return message.first.toString();
        }
        final data = decoded['data'];
        if (data is Map<String, dynamic>) {
          final nestedMessage = data['message'];
          if (nestedMessage is String && nestedMessage.trim().isNotEmpty) {
            return nestedMessage.trim();
          }
        }
      }
    } catch (_) {}
    return fallback;
  }
}
