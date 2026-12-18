import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/notification/notification_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

const _notificationRequestTimeout = Duration(seconds: 15);

class NotificationException extends ApiException {
  const NotificationException(super.message, {super.statusCode});
}

class NotificationService {
  Future<NotificationFeed> getMyNotifications({int limit = 30}) async {
    return _runRequest(
      fallbackError: 'Không thể tải danh sách thông báo.',
      action: () async {
        final safeLimit = limit.clamp(1, 50);
        final uri = Uri.parse(
          '$baseUrl/notifications',
        ).replace(queryParameters: {'limit': safeLimit.toString()});
        final response = await AuthService.authorizedSend(
          (headers) => http.get(uri, headers: headers),
        ).timeout(_notificationRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Không thể tải danh sách thông báo.',
        );
        return NotificationFeed.fromJson(_extractDataMap(decoded));
      },
    );
  }

  Future<void> markAsRead(int notificationId) async {
    await _runRequest<void>(
      fallbackError: 'Không thể cập nhật trạng thái đã đọc.',
      action: () async {
        final uri = Uri.parse('$baseUrl/notifications/$notificationId/read');
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers),
        ).timeout(_notificationRequestTimeout);
        _decodeOrThrow(
          response,
          fallbackError: 'Không thể cập nhật trạng thái đã đọc.',
        );
      },
    );
  }

  Future<void> markAllAsRead() async {
    await _runRequest<void>(
      fallbackError: 'Không thể đánh dấu đọc tất cả thông báo.',
      action: () async {
        final uri = Uri.parse('$baseUrl/notifications/read-all');
        final response = await AuthService.authorizedSend(
          (headers) => http.patch(uri, headers: headers),
        ).timeout(_notificationRequestTimeout);
        _decodeOrThrow(
          response,
          fallbackError: 'Không thể đánh dấu đọc tất cả thông báo.',
        );
      },
    );
  }

  Future<T> _runRequest<T>({
    required String fallbackError,
    required Future<T> Function() action,
  }) async {
    try {
      return await action();
    } on NotificationException {
      rethrow;
    } on AuthException catch (error) {
      throw NotificationException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const NotificationException(
        'Kết nối đến máy chủ quá thời gian chờ.',
      );
    } on FormatException {
      throw const NotificationException(
        'Dữ liệu thông báo từ máy chủ không hợp lệ.',
      );
    } on http.ClientException {
      throw const NotificationException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw NotificationException(fallbackError);
    }
  }

  dynamic _decodeOrThrow(
    http.Response response, {
    required String fallbackError,
  }) {
    final bodyText = utf8.decode(response.bodyBytes);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw NotificationException(
        _extractErrorMessage(bodyText, fallback: fallbackError),
        statusCode: response.statusCode,
      );
    }
    if (bodyText.trim().isEmpty) return const <String, dynamic>{};
    return jsonDecode(bodyText);
  }

  Map<String, dynamic> _extractDataMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      if (decoded['items'] is List) return decoded;
    }
    throw const FormatException('Invalid notification payload');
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
