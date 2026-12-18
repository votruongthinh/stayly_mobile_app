import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _favoriteRequestTimeout = Duration(seconds: 15);

class FavoriteException extends ApiException {
  const FavoriteException(super.message, {super.statusCode});
}

class FavoriteService {
  Future<List<FavoriteModel>> getFavorites() async {
    try {
      final uri = Uri.parse('$baseUrl/favorite');
      final response = await AuthService.authorizedSend(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_favoriteRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FavoriteException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách phòng yêu thích.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final rawList = _extractListPayload(decoded);

      return rawList
          .whereType<Map<String, dynamic>>()
          .map(FavoriteModel.fromJson)
          .where((fav) => fav.maPhong > 0 && fav.phong?.isDeleted != true)
          .toList();
    } on FavoriteException {
      rethrow;
    } on AuthException catch (error) {
      throw FavoriteException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const FavoriteException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const FavoriteException(
        'Dữ liệu danh sách yêu thích từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const FavoriteException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const FavoriteException(
        'Đã xảy ra lỗi khi tải danh sách phòng yêu thích.',
      );
    }
  }

  Future<FavoriteModel> addFavorite(int roomId) async {
    try {
      final uri = Uri.parse('$baseUrl/favorite');
      final requestBody = CreateFavoriteRequest(maPhong: roomId).toJson();

      final response = await AuthService.authorizedSend(
        (headers) =>
            http.post(uri, headers: headers, body: jsonEncode(requestBody)),
      ).timeout(_favoriteRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FavoriteException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể thêm phòng vào danh sách yêu thích.',
          ),
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(bodyText);
      final rawItem = _extractSinglePayload(decoded);
      return FavoriteModel.fromJson(rawItem);
    } on FavoriteException {
      rethrow;
    } on AuthException catch (error) {
      throw FavoriteException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const FavoriteException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const FavoriteException(
        'Phản hồi thêm yêu thích từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const FavoriteException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const FavoriteException(
        'Đã xảy ra lỗi khi thêm phòng vào yêu thích.',
      );
    }
  }

  /// Bắt buộc truyền `favoriteId` (ID của bản ghi `YeuThich`), không truyền `roomId`.
  Future<void> deleteFavorite(int favoriteId) async {
    try {
      final uri = Uri.parse('$baseUrl/favorite/$favoriteId');
      final response = await AuthService.authorizedSend(
        (headers) => http.delete(uri, headers: headers),
      ).timeout(_favoriteRequestTimeout);

      final bodyText = utf8.decode(response.bodyBytes);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FavoriteException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể xóa phòng khỏi danh sách yêu thích.',
          ),
          statusCode: response.statusCode,
        );
      }
    } on FavoriteException {
      rethrow;
    } on AuthException catch (error) {
      throw FavoriteException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const FavoriteException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const FavoriteException(
        'Phản hồi xóa yêu thích từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const FavoriteException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const FavoriteException(
        'Đã xảy ra lỗi khi xóa phòng khỏi danh sách yêu thích.',
      );
    }
  }

  List<dynamic> _extractListPayload(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is List) return data;
      if (data is Map<String, dynamic>) {
        if (data['items'] is List) return data['items'] as List<dynamic>;
        if (data['favorites'] is List) {
          return data['favorites'] as List<dynamic>;
        }
      }
      if (decoded['items'] is List) return decoded['items'] as List<dynamic>;
    }
    throw const FormatException('Invalid favorite list payload');
  }

  Map<String, dynamic> _extractSinglePayload(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        if (data['item'] is Map<String, dynamic>) {
          return data['item'] as Map<String, dynamic>;
        }
        if (data['id'] != null) return data;
      }
      if (decoded['item'] is Map<String, dynamic>) {
        return decoded['item'] as Map<String, dynamic>;
      }
      if (decoded['id'] != null) return decoded;
    }
    throw const FormatException('Invalid favorite item payload');
  }

  String _extractErrorMessage(String body, {required String fallback}) {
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
