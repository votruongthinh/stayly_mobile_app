import 'package:app_stayly/services/api_exception.dart';
import 'package:flutter/foundation.dart';

({String message, bool unauthorized}) parseAdminProviderError(
  Object error, {
  String fallback = 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.',
}) {
  final statusCode = error is ApiException ? error.statusCode : null;
  final message = error is ApiException ? error.message : fallback;
  final unauthorized = statusCode == 401 || statusCode == 403;
  return (
    message: message.trim().isEmpty ? fallback : message.trim(),
    unauthorized: unauthorized,
  );
}

mixin AdminSessionMixin on ChangeNotifier {
  int? _activeUserId;
  bool _isUnauthorized = false;

  bool get isUnauthorized => _isUnauthorized;

  @protected
  void setUnauthorized(bool value) {
    _isUnauthorized = value;
  }

  @protected
  void resetAdminState();

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null || _isUnauthorized) {
        clear();
      }
      return;
    }
    if (_activeUserId != userId) {
      clear();
      _activeUserId = userId;
    }
  }

  void clear() {
    _activeUserId = null;
    _isUnauthorized = false;
    resetAdminState();
    notifyListeners();
  }
}
