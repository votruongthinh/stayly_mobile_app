import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _locationRequestTimeout = Duration(seconds: 15);

class LocationException extends ApiException {
  const LocationException(super.message, {super.statusCode});
}

class LocationService {
  Future<List<LocationModel>> getLocations({
    String? sort,
    String? query,
    String? tenViTri,
    String? tinhThanh,
    String? quocGia,
    int? page,
    int? pageSize,
  }) async {
    try {
      final baseUri = Uri.parse('$baseUrl/locations');
      final queryParams = <String, String>{
        if (sort != null && sort.trim().isNotEmpty) 'sort': sort.trim(),
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (tenViTri != null && tenViTri.trim().isNotEmpty)
          'ten_vi_tri': tenViTri.trim(),
        if (tinhThanh != null && tinhThanh.trim().isNotEmpty)
          'tinh_thanh': tinhThanh.trim(),
        if (quocGia != null && quocGia.trim().isNotEmpty)
          'quoc_gia': quocGia.trim(),
        if (page != null) 'page': page.toString(),
        if (pageSize != null) 'pageSize': pageSize.toString(),
      };

      final uri = queryParams.isNotEmpty
          ? baseUri.replace(queryParameters: queryParams)
          : baseUri;

      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_locationRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final items = _extractLocationItems(decoded);
        return items
            .whereType<Map<String, dynamic>>()
            .where((item) => item['isDeleted'] != true)
            .map(LocationModel.fromJson)
            .toList();
      }

      throw LocationException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể tải danh sách địa điểm.',
        ),
        statusCode: res.statusCode,
      );
    } on LocationException {
      rethrow;
    } on TimeoutException {
      throw const LocationException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const LocationException(
        'Dữ liệu địa điểm từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const LocationException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const LocationException('Đã xảy ra lỗi khi tải địa điểm.');
    }
  }

  Future<List<LocationModel>> getPopularLocations({int? pageSize}) {
    return getLocations(sort: 'popular', pageSize: pageSize);
  }

  Future<AdminLocationPage> getAdminLocations({
    int page = 1,
    int pageSize = 10,
    String? search,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/locations').replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          if (search != null && search.trim().isNotEmpty)
            'ten_vi_tri': search.trim(),
        },
      );
      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_locationRequestTimeout);
      final bodyText = utf8.decode(res.bodyBytes);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw LocationException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách địa điểm.',
          ),
          statusCode: res.statusCode,
        );
      }
      final decoded = jsonDecode(bodyText);
      final dataMap =
          decoded is Map<String, dynamic> &&
              decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : (decoded is Map<String, dynamic> ? decoded : null);
      if (dataMap == null) throw const FormatException();
      return AdminLocationPage.fromJson(dataMap);
    } on LocationException {
      rethrow;
    } on TimeoutException {
      throw const LocationException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const LocationException('Dữ liệu địa điểm không hợp lệ.');
    } on http.ClientException {
      throw const LocationException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const LocationException('Không thể tải danh sách địa điểm.');
    }
  }

  Future<LocationModel> createLocation({
    required String tenViTri,
    required String tinhThanh,
    required String quocGia,
    double? viDo,
    double? kinhDo,
  }) async {
    return _authorizedLocationAction(
      fallback: 'Không thể tạo địa điểm mới.',
      request: (headers) => http.post(
        Uri.parse('$baseUrl/locations'),
        headers: headers,
        body: jsonEncode({
          'ten_vi_tri': tenViTri.trim(),
          'tinh_thanh': tinhThanh.trim(),
          'quoc_gia': quocGia.trim(),
          'vi_do_trung_tam': ?viDo,
          'kinh_do_trung_tam': ?kinhDo,
        }),
      ),
    );
  }

  Future<LocationModel> updateLocation(
    int id, {
    required String tenViTri,
    required String tinhThanh,
    required String quocGia,
    double? viDo,
    double? kinhDo,
  }) async {
    return _authorizedLocationAction(
      fallback: 'Không thể cập nhật địa điểm.',
      request: (headers) => http.patch(
        Uri.parse('$baseUrl/locations/$id'),
        headers: headers,
        body: jsonEncode({
          'ten_vi_tri': tenViTri.trim(),
          'tinh_thanh': tinhThanh.trim(),
          'quoc_gia': quocGia.trim(),
          'vi_do_trung_tam': ?viDo,
          'kinh_do_trung_tam': ?kinhDo,
        }),
      ),
    );
  }

  Future<void> deleteLocation(int id) async {
    try {
      final response = await AuthService.authorizedSend(
        (headers) =>
            http.delete(Uri.parse('$baseUrl/locations/$id'), headers: headers),
      ).timeout(_locationRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LocationException(
          _extractErrorMessage(bodyText, fallback: 'Không thể xóa địa điểm.'),
          statusCode: response.statusCode,
        );
      }
    } on LocationException {
      rethrow;
    } on AuthException catch (error) {
      throw LocationException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const LocationException('Kết nối đến máy chủ quá thời gian chờ.');
    } on http.ClientException {
      throw const LocationException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const LocationException('Không thể xóa địa điểm.');
    }
  }

  Future<LocationModel> _authorizedLocationAction({
    required String fallback,
    required Future<http.Response> Function(Map<String, String> headers)
    request,
  }) async {
    try {
      final response = await AuthService.authorizedSend(
        request,
      ).timeout(_locationRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LocationException(
          _extractErrorMessage(bodyText, fallback: fallback),
          statusCode: response.statusCode,
        );
      }
      final item = _extractSingleLocationItem(jsonDecode(bodyText));
      return LocationModel.fromJson(item);
    } on LocationException {
      rethrow;
    } on AuthException catch (error) {
      throw LocationException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const LocationException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const LocationException(
        'Phản hồi địa điểm từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const LocationException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw LocationException(fallback);
    }
  }

  List<dynamic> _extractLocationItems(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }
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
    throw const FormatException('Invalid location list payload');
  }

  Map<String, dynamic> _extractSingleLocationItem(dynamic decoded) {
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
    throw const FormatException('Invalid location detail payload');
  }

  String _extractErrorMessage(String body, {required String fallback}) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final msg = decoded['message'];
        if (msg is String && msg.isNotEmpty) return msg;
        if (msg is List && msg.isNotEmpty) return msg.first.toString();
      }
    } catch (_) {}
    return fallback;
  }
}
