import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _bookingRequestTimeout = Duration(seconds: 15);

class BookingException extends ApiException {
  const BookingException(super.message, {super.statusCode});
}

class BookingService {
  Future<HostBookingPage> getAdminBookings({
    int page = 1,
    int pageSize = 10,
    String? search,
    String? status,
  }) async {
    try {
      final query = <String, String>{
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'trang_thai': status,
      };
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/admin').replace(queryParameters: query),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách đơn đặt phòng.',
          ),
          statusCode: response.statusCode,
        );
      }
      return HostBookingPage.fromJson(_extractDataMap(jsonDecode(bodyText)));
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu đơn đặt phòng không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải danh sách đơn đặt phòng.');
    }
  }

  Future<HostBookingModel> getAdminBookingDetail(int bookingId) async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/admin/$bookingId'),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải chi tiết đơn đặt phòng.',
          ),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final item = data['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return HostBookingModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu chi tiết đơn không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải chi tiết đơn đặt phòng.');
    }
  }

  Future<HostAnalyticsModel> getAdminAnalytics() async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/admin/analytics'),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải dữ liệu phân tích hệ thống.',
          ),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final item = data['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return HostAnalyticsModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu phân tích Admin không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải dữ liệu phân tích hệ thống.');
    }
  }

  Future<HostBookingModel> confirmAdminBooking(int bookingId) =>
      _updateBookingRoleStatus(
        rolePrefix: 'admin',
        action: 'confirm',
        bookingId: bookingId,
      );

  Future<HostBookingModel> cancelAdminBooking(
    int bookingId, {
    String? reason,
  }) => _updateBookingRoleStatus(
    rolePrefix: 'admin',
    action: 'cancel',
    bookingId: bookingId,
    reason: reason,
  );

  Future<HostBookingModel> checkInAdminBooking(int bookingId) =>
      _updateBookingRoleStatus(
        rolePrefix: 'admin',
        action: 'check-in',
        bookingId: bookingId,
      );

  Future<HostBookingModel> checkOutAdminBooking(int bookingId) =>
      _updateBookingRoleStatus(
        rolePrefix: 'admin',
        action: 'check-out',
        bookingId: bookingId,
      );

  Future<HostBookingModel> markNoShowAdminBooking(int bookingId) =>
      _updateBookingRoleStatus(
        rolePrefix: 'admin',
        action: 'no-show',
        bookingId: bookingId,
      );

  Future<HostBookingPage> getHostBookings({
    int page = 1,
    int pageSize = 10,
    String? search,
    String? status,
    int? roomId,
    DateTime? checkInFrom,
    DateTime? checkInTo,
  }) async {
    try {
      final query = <String, String>{
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null && status.isNotEmpty) 'trang_thai': status,
        if (roomId != null && roomId > 0) 'ma_phong': roomId.toString(),
        if (checkInFrom != null) 'ngay_den_from': _dateOnly(checkInFrom),
        if (checkInTo != null) 'ngay_den_to': _dateOnly(checkInTo),
      };
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/host').replace(queryParameters: query),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách booking của Host.',
          ),
          statusCode: response.statusCode,
        );
      }

      return HostBookingPage.fromJson(_extractDataMap(jsonDecode(bodyText)));
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu booking Host không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải danh sách booking của Host.');
    }
  }

  Future<HostBookingModel> getHostBookingDetail(int bookingId) async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/host/$bookingId'),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải chi tiết booking của Host.',
          ),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final item = data['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return HostBookingModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException(
        'Dữ liệu chi tiết booking Host không hợp lệ.',
      );
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải chi tiết booking của Host.');
    }
  }

  Future<HostBookingModel> confirmHostBooking(int bookingId) =>
      _updateHostBookingStatus('confirm', bookingId);

  /// Đơn đã thanh toán được Backend hoàn 100% cho khách.
  Future<HostBookingModel> cancelHostBooking(int bookingId, {String? reason}) =>
      _updateBookingRoleStatus(
        rolePrefix: 'host',
        action: 'cancel',
        bookingId: bookingId,
        reason: reason,
      );

  Future<HostBookingModel> checkInHostBooking(int bookingId) =>
      _updateHostBookingStatus('check-in', bookingId);

  Future<HostBookingModel> checkOutHostBooking(int bookingId) =>
      _updateHostBookingStatus('check-out', bookingId);

  Future<HostBookingModel> markNoShowHostBooking(int bookingId) =>
      _updateHostBookingStatus('no-show', bookingId);

  Future<HostAnalyticsModel> getHostAnalytics() async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/host/analytics'),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(bodyText, fallback: 'Không thể tải dữ liệu tổng quan.'),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final item = data['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return HostAnalyticsModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu tổng quan Host không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải dữ liệu tổng quan Host.');
    }
  }

  Future<List<HostBookingModel>> getHostBookingCalendar({
    required DateTime from,
    required DateTime to,
    int? roomId,
  }) async {
    try {
      final queryParams = <String, String>{
        'from': _dateOnly(from),
        'to': _dateOnly(to),
        if (roomId != null && roomId > 0) 'ma_phong': roomId.toString(),
      };
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse(
            '$baseUrl/bookings/host/calendar',
          ).replace(queryParameters: queryParams),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(bodyText, fallback: 'Không thể tải lịch đặt phòng.'),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final items = data['items'];
      if (items is! List) throw const FormatException();
      return items
          .whereType<Map<String, dynamic>>()
          .map(HostBookingModel.fromJson)
          .toList(growable: false);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Dữ liệu lịch đặt phòng không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải lịch đặt phòng.');
    }
  }

  Future<HostBookingModel> _updateHostBookingStatus(
    String action,
    int bookingId,
  ) => _updateBookingRoleStatus(
    rolePrefix: 'host',
    action: action,
    bookingId: bookingId,
  );

  Future<HostBookingModel> _updateBookingRoleStatus({
    required String rolePrefix,
    required String action,
    required int bookingId,
    String? reason,
  }) async {
    final trimmedReason = reason?.trim();
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.patch(
          Uri.parse('$baseUrl/bookings/$rolePrefix/$action/$bookingId'),
          headers: headers,
          body: (trimmedReason != null && trimmedReason.isNotEmpty)
              ? jsonEncode({'ly_do_huy': trimmedReason})
              : null,
        ),
      ).timeout(_bookingRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(bodyText, fallback: 'Không thể cập nhật booking.'),
          statusCode: response.statusCode,
        );
      }
      final data = _extractDataMap(jsonDecode(bodyText));
      final item = data['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return HostBookingModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const BookingException('Phản hồi cập nhật booking không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể cập nhật booking.');
    }
  }

  Future<RoomAvailabilityResult> getRoomAvailabilityDetail(
    int roomId, {
    int? loaiPhongId,
    DateTime? checkIn,
    DateTime? checkOut,
  }) async {
    try {
      final queryParams = <String, String>{
        if (loaiPhongId != null && loaiPhongId > 0)
          'loai_phong_id': loaiPhongId.toString(),
        if (checkIn != null && checkOut != null) ...{
          'checkIn': checkIn.toUtc().toIso8601String(),
          'checkOut': checkOut.toUtc().toIso8601String(),
        },
      };
      final baseUri = Uri.parse('$baseUrl/room/$roomId/availability');
      final uri = queryParams.isNotEmpty
          ? baseUri.replace(queryParameters: queryParams)
          : baseUri;
      final response = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể kiểm tra lịch trống của phòng.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final dataMap = _extractDataMap(decoded);
      final rawUnavailable = _extractUnavailableList(decoded);
      final unavailableRanges = rawUnavailable
          .whereType<Map<String, dynamic>>()
          .map(BookingUnavailableRange.fromJson)
          .toList(growable: false);
      final rawRoomTypes = dataMap['roomTypesAvailability'];
      final roomTypesAvailability = rawRoomTypes is List
          ? rawRoomTypes
                .whereType<Map<String, dynamic>>()
                .map(RoomTypeAvailabilityModel.fromJson)
                .toList(growable: false)
          : const <RoomTypeAvailabilityModel>[];
      final isHotel =
          dataMap['isHotel'] == true || roomTypesAvailability.isNotEmpty;

      return RoomAvailabilityResult(
        isHotel: isHotel,
        unavailableRanges: unavailableRanges,
        roomTypesAvailability: roomTypesAvailability,
      );
    } on BookingException {
      rethrow;
    } on TimeoutException {
      throw const BookingException(
        'Kết nối đến máy chủ quá thời gian chờ khi kiểm tra lịch trống.',
      );
    } on FormatException {
      throw const BookingException(
        'Dữ liệu lịch trống của phòng từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải lịch trống của phòng.');
    }
  }

  Future<List<BookingUnavailableRange>> getRoomAvailability(
    int roomId, {
    int? loaiPhongId,
  }) async {
    final detail = await getRoomAvailabilityDetail(
      roomId,
      loaiPhongId: loaiPhongId,
    );
    return detail.unavailableRanges;
  }

  Future<List<BookingModel>> getMyBookings({
    String? status,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'pageSize': pageSize.toString(),
        if (status != null && status.isNotEmpty) 'trang_thai': status,
      };
      final uri = Uri.parse(
        '$baseUrl/bookings/my-bookings',
      ).replace(queryParameters: queryParams);

      final response = await AuthService.authorizedSend(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách chuyến đi của bạn.',
          ),
          statusCode: response.statusCode,
        );
      }

      final payload = jsonDecode(bodyText);
      final items = _extractBookingItems(payload);
      return items
          .whereType<Map<String, dynamic>>()
          .map(BookingModel.fromJson)
          .toList();
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const BookingException(
        'Phản hồi danh sách chuyến đi không hợp lệ.',
      );
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể tải danh sách chuyến đi.');
    }
  }

  Future<RefundPreviewModel> getRefundPreview(int bookingId) async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) => http.get(
          Uri.parse('$baseUrl/bookings/$bookingId/refund-preview'),
          headers: headers,
        ),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể tải thông tin hoàn tiền dự kiến.',
          ),
          statusCode: response.statusCode,
        );
      }

      final payload = _extractDataMap(jsonDecode(bodyText));
      final item = payload['item'];
      if (item is! Map<String, dynamic>) throw const FormatException();
      return RefundPreviewModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const BookingException('Phản hồi dự kiến hoàn tiền không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException(
        'Không thể tải thông tin hoàn tiền dự kiến.',
      );
    }
  }

  Future<BookingModel> cancelBooking(int bookingId, {String? reason}) async {
    try {
      final trimmedReason = reason?.trim();
      final response = await AuthService.authorizedSend(
        (headers) => http.delete(
          Uri.parse('$baseUrl/bookings/$bookingId'),
          headers: headers,
          body: (trimmedReason != null && trimmedReason.isNotEmpty)
              ? jsonEncode({'ly_do_huy': trimmedReason})
              : null,
        ),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(bodyText, fallback: 'Không thể hủy đơn đặt phòng.'),
          statusCode: response.statusCode,
        );
      }

      final payload = jsonDecode(bodyText);
      final dataMap = _extractDataMap(payload);
      final item = _extractCreatedBookingItem(payload);
      if (item['HoanTien'] == null &&
          dataMap['refund'] is Map<String, dynamic>) {
        item['HoanTien'] = dataMap['refund'];
      }
      return BookingModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const BookingException('Phản hồi hủy đơn đặt phòng không hợp lệ.');
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể hủy đơn đặt phòng.');
    }
  }

  Future<BookingModel> updateBooking(
    int bookingId, {
    int? roomTypeId,
    int? roomQuantity,
    DateTime? checkIn,
    DateTime? checkOut,
    int? adultsCount,
    int? childrenCount,
    List<int>? childAges,
    int? petsCount,
  }) async {
    try {
      final payloadMap = <String, dynamic>{
        'loai_phong_id': ?roomTypeId,
        'so_luong_phong_dat': ?roomQuantity,
        if (checkIn != null) 'ngay_den': checkIn.toUtc().toIso8601String(),
        if (checkOut != null) 'ngay_di': checkOut.toUtc().toIso8601String(),
        'so_nguoi_lon': ?adultsCount,
        'so_tre_em': ?childrenCount,
        'do_tuoi_tre_em': ?childAges,
        'so_thu_cung': ?petsCount,
      };

      final response = await AuthService.authorizedSend(
        (headers) => http.patch(
          Uri.parse('$baseUrl/bookings/$bookingId'),
          headers: headers,
          body: jsonEncode(payloadMap),
        ),
      ).timeout(_bookingRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BookingException(
          _errorMessage(
            bodyText,
            fallback: 'Không thể cập nhật đơn đặt phòng.',
          ),
          statusCode: response.statusCode,
        );
      }

      final payload = jsonDecode(bodyText);
      final item = _extractCreatedBookingItem(payload);
      return BookingModel.fromJson(item);
    } on BookingException {
      rethrow;
    } on AuthException catch (error) {
      throw BookingException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const BookingException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const BookingException(
        'Phản hồi cập nhật đơn đặt phòng không hợp lệ.',
      );
    } on http.ClientException {
      throw const BookingException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const BookingException('Không thể cập nhật đơn đặt phòng.');
    }
  }

  List<dynamic> _extractBookingItems(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic> && data['items'] is List) {
        return data['items'] as List<dynamic>;
      }
      if (data is List) {
        return data;
      }
      if (decoded['items'] is List) {
        return decoded['items'] as List<dynamic>;
      }
    }
    if (decoded is List) return decoded;
    return const [];
  }

  List<dynamic> _extractUnavailableList(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic> && data['unavailableRanges'] is List) {
        return data['unavailableRanges'] as List<dynamic>;
      }
      if (decoded['unavailableRanges'] is List) {
        return decoded['unavailableRanges'] as List<dynamic>;
      }
    }
    return const [];
  }

  Map<String, dynamic> _extractCreatedBookingItem(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        if (data['item'] is Map<String, dynamic>) {
          return data['item'] as Map<String, dynamic>;
        }
        if (data['id'] != null) {
          return data;
        }
      }
      if (decoded['item'] is Map<String, dynamic>) {
        return decoded['item'] as Map<String, dynamic>;
      }
      if (decoded['id'] != null) {
        return decoded;
      }
    }
    throw const FormatException('Phản hồi tạo booking không hợp lệ.');
  }

  String _errorMessage(
    String body, {
    String fallback = 'Không thể tạo yêu cầu đặt phòng.',
  }) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.isNotEmpty) return message;
        if (message is List && message.isNotEmpty) {
          return message.first.toString();
        }
      }
    } catch (_) {}
    return fallback;
  }
}

Map<String, dynamic> _extractDataMap(dynamic decoded) {
  if (decoded is Map<String, dynamic>) {
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    if (decoded['items'] is List || decoded['item'] is Map<String, dynamic>) {
      return decoded;
    }
  }
  throw const FormatException('Payload không hợp lệ.');
}

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
