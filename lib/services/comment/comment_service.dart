import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/comment/comment_model.dart';
import 'package:app_stayly/models/host/host_review_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:http/http.dart' as http;

const _commentRequestTimeout = Duration(seconds: 15);

class CommentException extends ApiException {
  const CommentException(super.message, {super.statusCode});
}

class CommentService {
  Future<HostReviewPage> getAdminComments({
    int page = 1,
    int pageSize = 10,
    String? search,
    int? rating,
    String? sort,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/comments').replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (rating != null && rating >= 1 && rating <= 5)
            'sao_binh_luan': rating.toString(),
          if (sort != null && sort.isNotEmpty) 'sort': sort,
        },
      );
      final response = await _authorizedRequest(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_commentRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CommentException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải danh sách đánh giá.',
          ),
          statusCode: response.statusCode,
        );
      }
      return HostReviewPage.fromJson(_extractDataMap(jsonDecode(bodyText)));
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const CommentException('Dữ liệu đánh giá từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const CommentException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const CommentException('Không thể tải danh sách đánh giá.');
    }
  }

  Future<HostReviewPage> getHostReviews({
    int page = 1,
    int pageSize = 10,
    String? search,
    int? roomId,
    int? rating,
    String? sort,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/comments/host').replace(
        queryParameters: {
          'page': page.toString(),
          'pageSize': pageSize.toString(),
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (roomId != null && roomId > 0) 'ma_phong': roomId.toString(),
          if (rating != null && rating >= 1 && rating <= 5)
            'sao_binh_luan': rating.toString(),
          if (sort != null && sort.isNotEmpty) 'sort': sort,
        },
      );
      final response = await _authorizedRequest(
        (headers) => http.get(uri, headers: headers),
      ).timeout(_commentRequestTimeout);
      final bodyText = utf8.decode(response.bodyBytes);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CommentException(
          _extractErrorMessage(
            bodyText,
            fallback: 'Không thể tải đánh giá của Host.',
          ),
          statusCode: response.statusCode,
        );
      }
      return HostReviewPage.fromJson(_extractDataMap(jsonDecode(bodyText)));
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException('Kết nối đến máy chủ quá thời gian chờ.');
    } on FormatException {
      throw const CommentException('Dữ liệu đánh giá Host không hợp lệ.');
    } on http.ClientException {
      throw const CommentException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw const CommentException('Không thể tải đánh giá của Host.');
    }
  }

  Future<List<CommentModel>> getCommentsByRoom(int roomId) async {
    try {
      final uri = Uri.parse('$baseUrl/comments/room/$roomId');
      final res = await http
          .get(uri, headers: const {'Content-Type': 'application/json'})
          .timeout(_commentRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final list = _extractCommentList(decoded);
        return list
            .whereType<Map<String, dynamic>>()
            .where((item) => item['isDeleted'] != true)
            .map(CommentModel.fromJson)
            .toList();
      }

      throw CommentException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể tải danh sách bình luận.',
        ),
        statusCode: res.statusCode,
      );
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const CommentException(
        'Dữ liệu bình luận từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const CommentException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const CommentException('Đã xảy ra lỗi khi tải bình luận.');
    }
  }

  Future<CommentModel> createComment({
    required int maPhong,
    int? datPhongId,
    required String noiDung,
    required int saoBinhLuan,
    DateTime? ngayBinhLuan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/comments');
      final payload = {
        'ma_phong': maPhong,
        if (datPhongId != null && datPhongId > 0) 'dat_phong_id': datPhongId,
        'ngay_binh_luan': (ngayBinhLuan ?? DateTime.now())
            .toUtc()
            .toIso8601String(),
        'noi_dung': noiDung.trim(),
        'sao_binh_luan': saoBinhLuan,
      };

      final res = await _authorizedRequest(
        (headers) =>
            http.post(uri, headers: headers, body: jsonEncode(payload)),
      ).timeout(_commentRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final item = _extractSingleComment(decoded, key: 'newComment');
        return CommentModel.fromJson(item);
      }

      throw CommentException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể gửi đánh giá. Vui lòng thử lại.',
        ),
        statusCode: res.statusCode,
      );
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const CommentException('Phản hồi từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const CommentException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const CommentException('Đã xảy ra lỗi khi gửi đánh giá.');
    }
  }

  Future<CommentModel> updateComment({
    required int commentId,
    required String noiDung,
    required int saoBinhLuan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/comments/$commentId');
      final payload = {
        'noi_dung': noiDung.trim(),
        'sao_binh_luan': saoBinhLuan,
      };

      final res = await _authorizedRequest(
        (headers) =>
            http.patch(uri, headers: headers, body: jsonEncode(payload)),
      ).timeout(_commentRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(bodyText);
        final item = _extractSingleComment(decoded, key: 'updateComment');
        return CommentModel.fromJson(item);
      }

      throw CommentException(
        _extractErrorMessage(
          bodyText,
          fallback: 'Không thể cập nhật bình luận.',
        ),
        statusCode: res.statusCode,
      );
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const CommentException('Phản hồi từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const CommentException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const CommentException('Đã xảy ra lỗi khi cập nhật bình luận.');
    }
  }

  Future<void> deleteComment(int commentId) async {
    try {
      final uri = Uri.parse('$baseUrl/comments/$commentId');

      final res = await _authorizedRequest(
        (headers) => http.delete(uri, headers: headers),
      ).timeout(_commentRequestTimeout);

      final bodyText = utf8.decode(res.bodyBytes);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return;
      }

      throw CommentException(
        _extractErrorMessage(bodyText, fallback: 'Không thể xóa bình luận.'),
        statusCode: res.statusCode,
      );
    } on CommentException {
      rethrow;
    } on TimeoutException {
      throw const CommentException(
        'Kết nối đến máy chủ quá thời gian chờ. Vui lòng thử lại.',
      );
    } on FormatException {
      throw const CommentException('Phản hồi từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const CommentException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.',
      );
    } catch (_) {
      throw const CommentException('Đã xảy ra lỗi khi xóa bình luận.');
    }
  }

  Future<http.Response> _authorizedRequest(
    Future<http.Response> Function(Map<String, String> headers) send,
  ) async {
    try {
      return await AuthService.authorizedSend(send);
    } on AuthException catch (error) {
      throw CommentException(error.message, statusCode: error.statusCode);
    }
  }

  List<dynamic> _extractCommentList(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        if (data['comment'] is List) {
          return data['comment'] as List<dynamic>;
        }
        if (data['items'] is List) {
          return data['items'] as List<dynamic>;
        }
      }
      if (data is List) {
        return data;
      }
      if (decoded['comment'] is List) {
        return decoded['comment'] as List<dynamic>;
      }
    }
    throw const FormatException('Invalid comment list payload');
  }

  Map<String, dynamic> _extractSingleComment(
    dynamic decoded, {
    required String key,
  }) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        if (data[key] is Map<String, dynamic>) {
          return data[key] as Map<String, dynamic>;
        }
        if (data['id'] != null) {
          return data;
        }
      }
      if (decoded[key] is Map<String, dynamic>) {
        return decoded[key] as Map<String, dynamic>;
      }
      if (decoded['id'] != null) {
        return decoded;
      }
    }
    throw const FormatException('Invalid comment item payload');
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

Map<String, dynamic> _extractDataMap(dynamic decoded) {
  if (decoded is Map<String, dynamic>) {
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    if (decoded['items'] is List) return decoded;
  }
  throw const FormatException('Payload không hợp lệ.');
}
