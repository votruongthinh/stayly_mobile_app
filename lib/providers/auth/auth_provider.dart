import 'dart:async';

import 'package:app_stayly/core/utils/local_storage.dart';
import 'package:app_stayly/models/auth/login_model.dart';
import 'package:app_stayly/models/auth/register_model.dart';
import 'package:app_stayly/models/auth/user_model.dart';
import 'package:app_stayly/services/auth_service.dart';
import 'package:flutter/material.dart';

enum AuthStatus { authenticated, initial, loading, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  AuthProvider({this.minimumSplashDuration = Duration.zero}) {
    AuthService.onSessionExpired = _handleSessionExpired;
    _restoreSession();
  }

  final Duration minimumSplashDuration;
  Timer? _transitionTimer;
  Timer? _fallbackSplashTimer;
  bool _disposed = false;
  bool _restoreCompleted = false;
  bool _splashTimerStarted = false;
  bool _splashMinElapsed = false;
  AuthStatus? _pendingInitialStatus;
  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;
  bool _isRequestInProgress = false;
  bool _isTransitioning = false;
  bool _hasSeenOnboarding = false;
  String? _pendingAuthRoute;
  String _splashStatusMessage = 'Đang chuẩn bị không gian Stayly...';

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isInitializing => _status == AuthStatus.initial || _isTransitioning;
  bool get isTransitioning => _isTransitioning;
  bool get isLoading => _status == AuthStatus.loading || _isRequestInProgress;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  String? get pendingAuthRoute => _pendingAuthRoute;
  String get splashStatusMessage => _splashStatusMessage;

  @override
  void dispose() {
    _disposed = true;
    _transitionTimer?.cancel();
    _fallbackSplashTimer?.cancel();
    super.dispose();
  }

  bool get isAdmin => isAuthenticated && (_user?.isAdmin ?? false);
  bool get isHost => isAuthenticated && (_user?.isHost ?? false);

  String get homeRoute => isAdmin
      ? '/admin'
      : isHost
      ? '/host'
      : '/home';

  Future<bool> login(LoginModel data) async {
    if (_isRequestInProgress) return false;

    _transitionTimer?.cancel();
    _isTransitioning = false;
    _pendingAuthRoute = null;
    _isRequestInProgress = true;
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await AuthService.login(data);
      await saveAuthTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );

      _user = session.user;
      _status = AuthStatus.authenticated;
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.error;
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _status = AuthStatus.error;
      _errorMessage = 'Không thể lưu thông tin phiên đăng nhập.';
      return false;
    } finally {
      _isRequestInProgress = false;
      notifyListeners();
    }
  }

  Future<bool> register(RegisterModel data) async {
    if (_isRequestInProgress) return false;
    _isRequestInProgress = true;
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await AuthService.register(data);
      if (!result.isSuccessful) {
        throw const AuthException("Đăng ký không thành công");
      }
      _status = AuthStatus.unauthenticated;
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.error;
      _errorMessage = error.message;
      return false;
    } finally {
      _isRequestInProgress = false;
      notifyListeners();
    }
  }

  /// Được `SplashScreen` gọi ngay sau khi khung hình đầu tiên lên màn hình để
  /// đảm bảo thời lượng hiển thị logo không bị trừ vào thời gian khởi động Engine.
  void notifySplashFrameRendered() {
    if (minimumSplashDuration <= Duration.zero ||
        _splashTimerStarted ||
        _disposed) {
      return;
    }
    _splashTimerStarted = true;
    _fallbackSplashTimer?.cancel();
    _transitionTimer?.cancel();
    _transitionTimer = Timer(minimumSplashDuration, () {
      if (_disposed) return;
      _splashMinElapsed = true;
      _finishInitialSplashIfReady();
    });
  }

  void _finishInitialSplashIfReady() {
    if (_disposed || !_restoreCompleted) return;
    if (minimumSplashDuration > Duration.zero && !_splashMinElapsed) {
      return;
    }
    _status = _pendingInitialStatus ?? AuthStatus.unauthenticated;
    _isRequestInProgress = false;
    notifyListeners();
  }

  bool _startBrandTransition({
    required String message,
    required String targetRoute,
    Duration? duration,
  }) {
    final delay =
        duration ??
        (minimumSplashDuration > Duration.zero
            ? const Duration(milliseconds: 700)
            : Duration.zero);

    _transitionTimer?.cancel();
    _pendingAuthRoute = targetRoute;
    if (delay > Duration.zero && !_disposed) {
      _isTransitioning = true;
      _splashStatusMessage = message;
      _transitionTimer = Timer(delay, () {
        if (_disposed) return;
        _isTransitioning = false;
        notifyListeners();
      });
      notifyListeners();
      return true;
    }

    _isTransitioning = false;
    if (!_disposed) {
      notifyListeners();
    }
    return false;
  }

  Future<void> completeOnboarding({Duration? transitionDuration}) async {
    await saveOnboardingComplete();
    _hasSeenOnboarding = true;

    _startBrandTransition(
      message: 'Đang chuẩn bị trang đăng nhập...',
      targetRoute: '/login',
      duration:
          transitionDuration ??
          (minimumSplashDuration > Duration.zero
              ? const Duration(milliseconds: 800)
              : Duration.zero),
    );
  }

  bool openRegisterFromLogin({Duration? transitionDuration}) {
    return _startBrandTransition(
      message: 'Đang chuẩn bị trang đăng ký...',
      targetRoute: '/register',
      duration:
          transitionDuration ??
          (minimumSplashDuration > Duration.zero
              ? const Duration(milliseconds: 600)
              : Duration.zero),
    );
  }

  bool openLoginFromRegister({Duration? transitionDuration}) {
    return _startBrandTransition(
      message: 'Đang chuẩn bị trang đăng nhập...',
      targetRoute: '/login',
      duration:
          transitionDuration ??
          (minimumSplashDuration > Duration.zero
              ? const Duration(milliseconds: 600)
              : Duration.zero),
    );
  }

  /// Nếu `roleId` thay đổi (ví dụ được duyệt hoặc bị thu hồi quyền Host), GoRouter
  /// sẽ tự động điều hướng về đúng khu vực tương ứng.
  void syncUserProfile({
    int? id,
    String? name,
    String? email,
    String? avatar,
    int? roleId,
  }) {
    if (_status != AuthStatus.authenticated || _user == null) return;
    if (id != null && id > 0 && _user!.id != id) return;

    final current = _user!;
    final nextName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : current.name;
    final nextEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : current.email;
    final nextAvatar = (avatar != null && avatar.trim().isNotEmpty)
        ? avatar.trim()
        : current.avatar;
    final nextRoleId = (roleId != null && roleId > 0) ? roleId : current.roleId;

    final hasChanged =
        nextName != current.name ||
        nextEmail != current.email ||
        nextAvatar != current.avatar ||
        nextRoleId != current.roleId;

    if (!hasChanged) return;

    _user = UserModel(
      id: current.id,
      name: nextName,
      email: nextEmail,
      roleId: nextRoleId,
      avatar: nextAvatar,
    );
    notifyListeners();
  }

  Future<bool> logout() async {
    if (_isRequestInProgress) return false;
    _isRequestInProgress = true;
    _errorMessage = null;
    notifyListeners();

    String? accessToken;
    try {
      accessToken = (await readAuthTokens()).accessToken;
    } catch (_) {
      // Không đọc được token thì vẫn tiếp tục xóa token trên máy.
    }

    // Vô hiệu hóa refresh/request đang chạy để chúng không ghi lại token.
    AuthService.endSession();

    final cleared = await _clearTokens();
    if (!cleared) {
      _errorMessage = 'Không thể đăng xuất. Vui lòng thử lại.';
      _isRequestInProgress = false;
      notifyListeners();
      return false;
    }

    _user = null;
    _status = AuthStatus.unauthenticated;
    _isRequestInProgress = false;
    _pendingAuthRoute = '/login';
    if (minimumSplashDuration > Duration.zero && !_disposed) {
      _startBrandTransition(
        message: 'Đang quay về trang đăng nhập...',
        targetRoute: '/login',
        duration: const Duration(milliseconds: 600),
      );
    } else {
      _transitionTimer?.cancel();
      _isTransitioning = false;
      notifyListeners();
    }

    // Báo Backend sau khi đã đăng xuất cục bộ, không chờ kết quả. Hàm này tự
    // bắt mọi lỗi và có timeout nên không làm treo hay ném lỗi.
    if (accessToken != null) {
      unawaited(AuthService.logout(accessToken: accessToken));
    }
    return true;
  }

  Future<bool> _clearTokens() async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await deleteAuthTokens();
        return true;
      } catch (_) {}
    }
    return false;
  }

  Future<void> _handleSessionExpired() async {
    try {
      await deleteAuthTokens();
    } catch (_) {
      // The state still becomes unauthenticated if secure storage fails.
    }
    if (_status != AuthStatus.authenticated) return;
    _transitionTimer?.cancel();
    _isTransitioning = false;
    _pendingAuthRoute = null;
    _user = null;
    _status = AuthStatus.unauthenticated;
    if (!_disposed) notifyListeners();
  }

  Future<void> _restoreSession() async {
    _isRequestInProgress = true;
    _restoreCompleted = false;
    _splashMinElapsed = minimumSplashDuration <= Duration.zero;
    var nextStatus = AuthStatus.unauthenticated;

    if (minimumSplashDuration > Duration.zero && !_disposed) {
      _fallbackSplashTimer?.cancel();
      _fallbackSplashTimer = Timer(
        minimumSplashDuration + const Duration(seconds: 2),
        () {
          if (_disposed || _splashMinElapsed) return;
          _splashMinElapsed = true;
          _finishInitialSplashIfReady();
        },
      );
    }

    try {
      _hasSeenOnboarding = await readOnboardingComplete();

      final tokens = await readAuthTokens();
      if (tokens.accessToken == null || tokens.refreshToken == null) {
        _splashStatusMessage = _hasSeenOnboarding
            ? 'Đang chuẩn bị trang đăng nhập...'
            : 'Chào mừng bạn đến với Stayly...';
        if (minimumSplashDuration > Duration.zero && !_disposed) {
          notifyListeners();
        }
        nextStatus = AuthStatus.unauthenticated;
        return;
      }

      _splashStatusMessage = 'Đang khôi phục phiên đăng nhập...';
      if (minimumSplashDuration > Duration.zero && !_disposed) {
        notifyListeners();
      }

      final session = await AuthService.refreshToken(
        accessToken: tokens.accessToken!,
        refreshToken: tokens.refreshToken!,
      );
      await saveAuthTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      _user = session.user;
      nextStatus = AuthStatus.authenticated;
    } on AuthException catch (error) {
      // Backend từ chối phiên (400/401/403) → xóa token. Lỗi 5xx hoặc mất mạng
      // → giữ token để lần sau khôi phục lại.
      if (error.rejectsSession) {
        try {
          await deleteAuthTokens();
        } catch (_) {
          // The state still becomes unauthenticated if secure storage fails.
        }
      }
      nextStatus = AuthStatus.unauthenticated;
    } catch (_) {
      // Network errors do not remove tokens. A later successful refresh can
      // restore the session without forcing the user to log in again.
      nextStatus = AuthStatus.unauthenticated;
    } finally {
      _pendingInitialStatus = nextStatus;
      _restoreCompleted = true;
      _finishInitialSplashIfReady();
    }
  }
}
