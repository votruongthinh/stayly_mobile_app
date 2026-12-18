import 'package:app_stayly/models/notification/notification_model.dart';
import 'package:app_stayly/services/notification_service.dart';
import 'package:flutter/foundation.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider({NotificationService? notificationService})
    : _notificationService = notificationService ?? NotificationService();

  final NotificationService _notificationService;

  List<NotificationModel> _items = const [];
  int _unreadCount = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  final Set<int> _activeReadIds = <int>{};

  List<NotificationModel> get items => _items;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _items.isNotEmpty ||
          _hasLoaded ||
          _unreadCount > 0) {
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
    _items = const [];
    _unreadCount = 0;
    _isLoading = false;
    _isSubmitting = false;
    _hasLoaded = false;
    _errorMessage = null;
    _actionErrorMessage = null;
    _activeReadIds.clear();
    notifyListeners();
  }

  Future<void> fetchNotifications({
    int limit = 30,
    bool forceRefresh = false,
  }) async {
    if (_isLoading) return;
    if (!forceRefresh && _hasLoaded) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final feed = await _notificationService.getMyNotifications(limit: limit);
      _items = feed.items;
      _unreadCount = feed.unreadCount;
      _hasLoaded = true;
    } on NotificationException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Không thể tải danh sách thông báo.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> markAsRead(int notificationId) async {
    final index = _items.indexWhere((item) => item.id == notificationId);
    if (index != -1 && _items[index].daDoc) {
      return true;
    }
    if (_activeReadIds.contains(notificationId)) {
      return false;
    }

    _activeReadIds.add(notificationId);
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await _notificationService.markAsRead(notificationId);
      if (index != -1) {
        final updated = List<NotificationModel>.from(_items);
        updated[index] = updated[index].copyWith(
          daDoc: true,
          daDocLuc: DateTime.now(),
        );
        _items = List<NotificationModel>.unmodifiable(updated);
      }
      if (_unreadCount > 0) {
        _unreadCount -= 1;
      }
      return true;
    } on NotificationException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể đánh dấu đã đọc.';
      return false;
    } finally {
      _activeReadIds.remove(notificationId);
      notifyListeners();
    }
  }

  Future<bool> markAllAsRead() async {
    if (_isSubmitting || _unreadCount == 0) {
      return _unreadCount == 0;
    }

    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      await _notificationService.markAllAsRead();
      final now = DateTime.now();
      _items = List<NotificationModel>.unmodifiable(
        _items.map(
          (item) =>
              item.daDoc ? item : item.copyWith(daDoc: true, daDocLuc: now),
        ),
      );
      _unreadCount = 0;
      return true;
    } on NotificationException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể đánh dấu đọc tất cả thông báo.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
