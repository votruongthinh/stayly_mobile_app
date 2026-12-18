import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/models/chat/chat_message_model.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';

// Gọi LLM kèm tra cứu phòng nên chậm hơn các API khác.
const _chatRequestTimeout = Duration(seconds: 30);

const chatHistoryLimit = 20;

class ChatException extends ApiException {
  const ChatException(super.message, {super.statusCode});
}

class ChatService {
  Future<ChatReply> sendMessage(List<ChatMessage> history) async {
    return _runRequest(
      fallbackError: 'Không thể gửi tin nhắn. Vui lòng thử lại.',
      action: () async {
        final uri = Uri.parse('$baseUrl/ai/chat');
        final body = jsonEncode({
          'messages': history.map((message) => message.toJson()).toList(),
        });
        final response = await AuthService.authorizedSend(
          (headers) => http.post(uri, headers: headers, body: body),
        ).timeout(_chatRequestTimeout);
        final decoded = _decodeOrThrow(
          response,
          fallbackError: 'Trợ lý AI đang bận, vui lòng thử lại sau.',
        );
        return ChatReply.fromJson(_extractDataMap(decoded));
      },
    );
  }

  Future<T> _runRequest<T>({
    required String fallbackError,
    required Future<T> Function() action,
  }) async {
    try {
      return await action();
    } on ChatException {
      rethrow;
    } on AuthException catch (error) {
      throw ChatException(error.message, statusCode: error.statusCode);
    } on TimeoutException {
      throw const ChatException('Trợ lý trả lời quá lâu. Vui lòng thử lại.');
    } on FormatException {
      throw const ChatException('Dữ liệu trả lời từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const ChatException('Không thể kết nối đến máy chủ.');
    } catch (_) {
      throw ChatException(fallbackError);
    }
  }

  dynamic _decodeOrThrow(
    http.Response response, {
    required String fallbackError,
  }) {
    final bodyText = utf8.decode(response.bodyBytes);
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      // 500 của Nest là "Internal server error" (tiếng Anh, kỹ thuật) nên dùng thông báo chung.
      final message = status == 500
          ? fallbackError
          : _extractErrorMessage(bodyText, fallback: fallbackError);
      throw ChatException(message, statusCode: status);
    }
    if (bodyText.trim().isEmpty) return const <String, dynamic>{};
    return jsonDecode(bodyText);
  }

  Map<String, dynamic> _extractDataMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
    }
    throw const FormatException('Invalid chat payload');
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
