import 'dart:async';
import 'dart:convert';

import 'package:app_stayly/core/utils/env.dart';
import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/auth/auth_response_model.dart';
import 'package:app_stayly/models/auth/login_model.dart';
import 'package:app_stayly/models/auth/register_model.dart';
import 'package:app_stayly/models/auth/register_response.dart';
import 'package:app_stayly/services/api_exception.dart';
import 'package:http/http.dart' as http;

const _logoutTimeout = Duration(seconds: 5);
// Mạng treo không được giữ app ở splash/đăng nhập mãi.
const _authTimeout = Duration(seconds: 15);
const _authTimeoutError = AuthException('Kết nối máy chủ quá thời gian chờ.');

class AuthService {
  static Future<AuthResponseModel> login(LoginModel data) {
    return _postSession(Uri.parse('$baseUrl/auth/login'), body: data.toJson());
  }

  static Future<RegisterResponseModel> register(RegisterModel data) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(data.toJson()),
          )
          .timeout(_authTimeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final response = jsonDecode(res.body) as Map<String, dynamic>;
        return RegisterResponseModel.fromJson(response);
      }

      throw AuthException(_errorMessage(res.body), statusCode: res.statusCode);
    } on AuthException {
      rethrow;
    } on FormatException {
      throw const AuthException('Phản hồi từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const AuthException('Không thể kết nối đến máy chủ.');
    } on TimeoutException {
      throw _authTimeoutError;
    } catch (_) {
      throw const AuthException('Đã xảy ra lỗi khi đăng ký.');
    }
  }

  static Future<AuthResponseModel> refreshToken({
    required String accessToken,
    required String refreshToken,
  }) {
    return _postSession(
      Uri.parse('$baseUrl/auth/refresh-token'),
      body: {'accessToken': accessToken, 'refreshToken': refreshToken},
    );
  }

  static void Function()? onSessionExpired;

  static Future<AuthResponseModel>? _refreshInFlight;

  static int _sessionGeneration = 0;

  static void endSession() => _sessionGeneration++;

  static Future<http.Response> authorizedSend(
    Future<http.Response> Function(Map<String, String> headers) send,
  ) async {
    final generation = _sessionGeneration;
    final tokens = await readAuthTokens();
    final usedToken = tokens.accessToken;
    if (usedToken == null || usedToken.isEmpty) {
      onSessionExpired?.call();
      throw const AuthException('Phiên đăng nhập đã hết hạn.', statusCode: 401);
    }

    final response = await send(_authHeaders(usedToken));
    if (!_isAuthFailure(response.statusCode)) return response;
    if (generation != _sessionGeneration) throw const _SessionEndedException();

    String freshToken;
    final latest = (await readAuthTokens()).accessToken;
    if (latest != null && latest.isNotEmpty && latest != usedToken) {
      freshToken = latest;
    } else {
      try {
        freshToken = (await _refreshSession()).accessToken;
      } on _SessionEndedException {
        rethrow;
      } on AuthException catch (error) {
        if (error.rejectsSession) onSessionExpired?.call();
        rethrow;
      }
    }
    if (generation != _sessionGeneration) throw const _SessionEndedException();

    final retried = await send(_authHeaders(freshToken));
    if (retried.statusCode == 401 && generation == _sessionGeneration) {
      onSessionExpired?.call();
    }
    return retried;
  }

  /// Gửi `MultipartRequest` có đính kèm `Authorization: Bearer <token>` và tự động
  /// refresh token khi gặp lỗi xác thực (401/403). Không ép `Content-Type: application/json`
  /// để `MultipartRequest` tự sinh header `multipart/form-data; boundary=...`.
  static Future<http.Response> authorizedMultipartSend(
    Future<http.MultipartRequest> Function() buildRequest,
  ) async {
    final generation = _sessionGeneration;
    final tokens = await readAuthTokens();
    final usedToken = tokens.accessToken;
    if (usedToken == null || usedToken.isEmpty) {
      onSessionExpired?.call();
      throw const AuthException('Phiên đăng nhập đã hết hạn.', statusCode: 401);
    }

    final response = await _sendMultipartOnce(buildRequest, usedToken);
    if (!_isAuthFailure(response.statusCode)) return response;
    if (generation != _sessionGeneration) throw const _SessionEndedException();

    String freshToken;
    final latest = (await readAuthTokens()).accessToken;
    if (latest != null && latest.isNotEmpty && latest != usedToken) {
      freshToken = latest;
    } else {
      try {
        freshToken = (await _refreshSession()).accessToken;
      } on _SessionEndedException {
        rethrow;
      } on AuthException catch (error) {
        if (error.rejectsSession) onSessionExpired?.call();
        rethrow;
      }
    }
    if (generation != _sessionGeneration) throw const _SessionEndedException();

    final retried = await _sendMultipartOnce(buildRequest, freshToken);
    if (retried.statusCode == 401 && generation == _sessionGeneration) {
      onSessionExpired?.call();
    }
    return retried;
  }

  static Future<http.Response> _sendMultipartOnce(
    Future<http.MultipartRequest> Function() buildRequest,
    String accessToken,
  ) async {
    final request = await buildRequest();
    request.headers.remove('Content-Type');
    request.headers.remove('content-type');
    request.headers['Authorization'] = 'Bearer $accessToken';

    final streamedResponse = await request.send();
    try {
      return await http.Response.fromStream(streamedResponse);
    } catch (_) {
      streamedResponse.stream.drain<void>().ignore();
      rethrow;
    }
  }

  static bool _isAuthFailure(int statusCode) =>
      statusCode == 401 || statusCode == 403;

  static Map<String, String> _authHeaders(String accessToken) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $accessToken',
  };

  static Future<AuthResponseModel> _refreshSession() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;

    final future = _performRefresh();
    _refreshInFlight = future;
    return future;
  }

  static Future<AuthResponseModel> _performRefresh() async {
    final generation = _sessionGeneration;
    try {
      final tokens = await readAuthTokens();
      final accessToken = tokens.accessToken;
      final refreshToken = tokens.refreshToken;
      if (accessToken == null || refreshToken == null) {
        throw const AuthException(
          'Phiên đăng nhập đã hết hạn.',
          statusCode: 401,
        );
      }

      final session = await AuthService.refreshToken(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      // Đã đăng xuất trong lúc chờ Backend: bỏ kết quả, không ghi token.
      if (generation != _sessionGeneration) {
        throw const _SessionEndedException();
      }

      await saveAuthTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      // Đăng xuất xen vào giữa lúc ghi token: gỡ lại token vừa ghi.
      if (generation != _sessionGeneration) {
        await deleteAuthTokens();
        throw const _SessionEndedException();
      }
      return session;
    } finally {
      _refreshInFlight = null;
    }
  }

  static Future<bool> logout({String? accessToken}) async {
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (accessToken != null && accessToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $accessToken';
      }

      final res = await http
          .post(Uri.parse('$baseUrl/auth/logout'), headers: headers)
          .timeout(_logoutTimeout);

      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<AuthResponseModel> _postSession(
    Uri url, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final res = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_authTimeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final response = jsonDecode(res.body) as Map<String, dynamic>;
        return AuthResponseModel.fromJson(
          response['data'] as Map<String, dynamic>,
        );
      }

      throw AuthException(_errorMessage(res.body), statusCode: res.statusCode);
    } on AuthException {
      rethrow;
    } on FormatException {
      throw const AuthException('Phản hồi từ máy chủ không hợp lệ.');
    } on http.ClientException {
      throw const AuthException('Không thể kết nối đến máy chủ.');
    } on TimeoutException {
      throw _authTimeoutError;
    } catch (_) {
      throw const AuthException('Đã xảy ra lỗi khi xác thực.');
    }
  }

  static String _errorMessage(String responseBody) {
    try {
      final response = jsonDecode(responseBody) as Map<String, dynamic>;
      final message = response['message'];
      if (message is String && message.isNotEmpty) return message;
      if (message is List) {
        final messages = message.whereType<String>().toList();
        if (messages.isNotEmpty) return messages.join('\n');
      }
    } on FormatException {
      // The fallback below is used when the server response is not JSON.
    }
    return 'Xác thực không thành công.';
  }
}

class AuthException extends ApiException {
  const AuthException(super.message, {super.statusCode});

  /// Backend thật sự từ chối phiên. Lỗi 5xx (gateway, DB tạm lỗi) không tính, giữ token như mất mạng.
  bool get rejectsSession =>
      statusCode == 400 || statusCode == 401 || statusCode == 403;
}

class _SessionEndedException extends AuthException {
  const _SessionEndedException()
    : super('Phiên đăng nhập đã kết thúc.', statusCode: 401);
}
