import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/models/host/host_request_model.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/services/profile_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';

class AdminDashboardProvider extends ChangeNotifier with AdminSessionMixin {
  AdminDashboardProvider({
    BookingService? bookingService,
    ProfileService? profileService,
    RoomService? roomService,
  }) : _bookingService = bookingService ?? BookingService(),
       _profileService = profileService ?? ProfileService(),
       _roomService = roomService ?? RoomService();

  final BookingService _bookingService;
  final ProfileService _profileService;
  final RoomService _roomService;

  HostAnalyticsModel? _analytics;
  List<HostBookingModel> _recentBookings = const [];
  int _pendingHostRequestsCount = 0;
  int _pendingRoomsCount = 0;
  int _totalUsersCount = 0;
  int _totalRoomsCount = 0;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  HostAnalyticsModel? get analytics => _analytics;
  List<HostBookingModel> get recentBookings => _recentBookings;
  int get pendingHostRequestsCount => _pendingHostRequestsCount;
  int get pendingRoomsCount => _pendingRoomsCount;
  int get totalUsersCount => _totalUsersCount;
  int get totalRoomsCount => _totalRoomsCount;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  @override
  void resetAdminState() {
    _analytics = null;
    _recentBookings = const [];
    _pendingHostRequestsCount = 0;
    _pendingRoomsCount = 0;
    _totalUsersCount = 0;
    _totalRoomsCount = 0;
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
  }

  bool _reloadQueued = false;

  void refreshIfLoaded() {
    if (!_hasLoaded) return;
    if (_isLoading) {
      _reloadQueued = true;
      return;
    }
    load(forceRefresh: true);
  }

  Future<void> load({bool forceRefresh = false}) async {
    if (_isLoading || (_hasLoaded && !forceRefresh)) return;

    _isLoading = true;
    _errorMessage = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _bookingService.getAdminAnalytics(),
        _bookingService.getAdminBookings(page: 1, pageSize: 5),
        _profileService.getAdminHostRequests(
          page: 1,
          pageSize: 1,
          status: 'pending',
        ),
        _roomService.getAdminRooms(page: 1, pageSize: 1, trangThai: 'pending'),
        _profileService.getAdminUsers(page: 1, pageSize: 1),
        _roomService.getAdminRooms(page: 1, pageSize: 1),
      ]);

      final analytics = results[0] as HostAnalyticsModel;
      final recentPage = results[1] as HostBookingPage;
      final pendingHostPage = results[2] as HostRequestPage;
      final pendingRoomPage = results[3] as HostRoomPage;
      final usersPage = results[4] as AdminUserPage;
      final roomsPage = results[5] as HostRoomPage;

      _analytics = analytics;
      _recentBookings = recentPage.items.take(5).toList(growable: false);
      _pendingHostRequestsCount = pendingHostPage.totalItem;
      _pendingRoomsCount = pendingRoomPage.totalItem;
      _totalUsersCount = usersPage.totalItem;
      _totalRoomsCount = roomsPage.totalItem;
      _hasLoaded = true;
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải dữ liệu tổng quan quản trị.',
      );
      _errorMessage = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    if (_reloadQueued) {
      _reloadQueued = false;
      await load(forceRefresh: true);
    }
  }
}
