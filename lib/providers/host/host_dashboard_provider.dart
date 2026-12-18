import 'package:app_stayly/models/host/host_analytics_model.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/models/host/host_room_page.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/services/room_service.dart';
import 'package:flutter/foundation.dart';

class HostDashboardProvider extends ChangeNotifier {
  HostDashboardProvider({
    BookingService? bookingService,
    RoomService? roomService,
    DateTime Function()? now,
  }) : _bookingService = bookingService ?? BookingService(),
       _roomService = roomService ?? RoomService(),
       _now = now ?? DateTime.now;

  final BookingService _bookingService;
  final RoomService _roomService;

  /// Đồng hồ xác định "hôm nay" cho nhận/trả phòng; test truyền ngày cố định.
  final DateTime Function() _now;

  DateTime get now => _now();

  HostAnalyticsModel? _analytics;
  List<HostBookingModel> _recentBookings = const [];
  List<HostBookingModel> _pendingBookings = const [];
  List<HostBookingModel> _todayCheckIns = const [];
  List<HostBookingModel> _todayCheckOuts = const [];
  int _totalRooms = 0;
  int _approvedRoomsCount = 0;
  int _pendingRoomsCount = 0;
  int _rejectedRoomsCount = 0;
  int _pendingBookingsCount = 0;
  int _awaitingPaymentCount = 0;
  bool _isLoading = false;
  bool _reloadQueued = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  HostAnalyticsModel? get analytics => _analytics;
  List<HostBookingModel> get recentBookings => _recentBookings;
  List<HostBookingModel> get pendingBookings => _pendingBookings;
  List<HostBookingModel> get todayCheckIns => _todayCheckIns;
  List<HostBookingModel> get todayCheckOuts => _todayCheckOuts;
  int get totalRooms => _totalRooms;
  int get approvedRoomsCount => _approvedRoomsCount;
  int get pendingRoomsCount => _pendingRoomsCount;
  int get rejectedRoomsCount => _rejectedRoomsCount;

  /// Đơn `pending` ĐÃ thanh toán — chủ nhà cần bấm Xác nhận.
  int get pendingBookingsCount => _pendingBookingsCount;

  /// Đơn `pending` chưa thanh toán — chờ khách, chủ nhà không cần thao tác.
  int get awaitingPaymentCount => _awaitingPaymentCount;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _hasLoaded ||
          _analytics != null ||
          _recentBookings.isNotEmpty ||
          _pendingBookings.isNotEmpty) {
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
    _analytics = null;
    _recentBookings = const [];
    _pendingBookings = const [];
    _todayCheckIns = const [];
    _todayCheckOuts = const [];
    _totalRooms = 0;
    _approvedRoomsCount = 0;
    _pendingRoomsCount = 0;
    _rejectedRoomsCount = 0;
    _pendingBookingsCount = 0;
    _awaitingPaymentCount = 0;
    _isLoading = false;
    _reloadQueued = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }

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
    notifyListeners();
    try {
      final now = _now();
      final today = DateTime(now.year, now.month, now.day);

      final results = await Future.wait([
        _bookingService.getHostAnalytics(),
        _bookingService.getHostBookings(page: 1, pageSize: 5),
        _roomService.getMyRooms(page: 1, pageSize: 100),
        // shortcut: Backend không lọc theo trạng thái thanh toán nên lọc ở client; >100 đơn pending thì cần API riêng.
        _bookingService.getHostBookings(
          page: 1,
          pageSize: 100,
          status: 'pending',
        ),
        _bookingService.getHostBookingCalendar(from: today, to: today),
      ]);

      _analytics = results[0] as HostAnalyticsModel;
      _recentBookings = List<HostBookingModel>.unmodifiable(
        (results[1] as HostBookingPage).items,
      );

      final firstRoomPage = results[2] as HostRoomPage;
      final allRooms = <RoomModel>[...firstRoomPage.items];
      if (firstRoomPage.totalPage > 1) {
        final extraPages = await Future.wait([
          for (var p = 2; p <= firstRoomPage.totalPage; p++)
            _roomService.getMyRooms(page: p, pageSize: 100),
        ]);
        for (final extra in extraPages) {
          allRooms.addAll(extra.items);
        }
      }

      _totalRooms = firstRoomPage.totalItem;
      _approvedRoomsCount = allRooms
          .where((room) => room.trangThai?.toLowerCase().trim() == 'approved')
          .length;
      _pendingRoomsCount = allRooms
          .where((room) => room.trangThai?.toLowerCase().trim() == 'pending')
          .length;
      _rejectedRoomsCount = allRooms
          .where((room) => room.trangThai?.toLowerCase().trim() == 'rejected')
          .length;

      final pendingPage = results[3] as HostBookingPage;
      final paidPending = pendingPage.items
          .where((booking) => booking.hasPaidPayment)
          .toList(growable: false);
      _pendingBookingsCount = paidPending.length;
      _awaitingPaymentCount = pendingPage.totalItem - paidPending.length;
      _pendingBookings = List<HostBookingModel>.unmodifiable(paidPending);

      final todayBookings = results[4] as List<HostBookingModel>;
      final checkIns =
          todayBookings
              .where((booking) => _isSameLocalDay(booking.checkIn, today))
              .toList()
            ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
      final checkOuts =
          todayBookings
              .where((booking) => _isSameLocalDay(booking.checkOut, today))
              .toList()
            ..sort((a, b) => a.checkOut.compareTo(b.checkOut));

      _todayCheckIns = List<HostBookingModel>.unmodifiable(checkIns);
      _todayCheckOuts = List<HostBookingModel>.unmodifiable(checkOuts);
      _hasLoaded = true;
    } on BookingException catch (error) {
      _errorMessage = error.message;
    } on RoomException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Không thể tải dữ liệu tổng quan Host.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    if (_reloadQueued) {
      _reloadQueued = false;
      await load(forceRefresh: true);
    }
  }

  static bool _isSameLocalDay(DateTime value, DateTime day) {
    final local = value.toLocal();
    return local.year == day.year &&
        local.month == day.month &&
        local.day == day.day;
  }
}
