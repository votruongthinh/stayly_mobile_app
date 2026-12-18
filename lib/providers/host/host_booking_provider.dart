import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:flutter/foundation.dart';

class HostBookingProvider extends ChangeNotifier {
  HostBookingProvider({BookingService? bookingService})
    : _bookingService = bookingService ?? BookingService();

  final BookingService _bookingService;

  List<HostBookingModel> _bookings = const [];
  List<HostBookingModel> _calendarBookings = const [];
  final Map<String, List<HostBookingModel>> _calendarCache = {};
  int _calendarRequestId = 0;
  HostBookingModel? _selectedBooking;
  int _totalItem = 0;
  int _totalPage = 0;
  int _page = 1;
  int _pageSize = 10;
  bool _isLoading = false;
  int _listRequestId = 0;

  VoidCallback? onDataChanged;
  bool _isLoadingDetail = false;
  bool _isLoadingCalendar = false;
  int? _mutatingBookingId;
  String? _errorMessage;
  String? _calendarErrorMessage;
  String? _detailErrorMessage;
  String? _actionErrorMessage;

  List<HostBookingModel> get bookings => _bookings;
  List<HostBookingModel> get calendarBookings => _calendarBookings;
  HostBookingModel? get selectedBooking => _selectedBooking;
  int get totalItem => _totalItem;
  int get totalPage => _totalPage;
  int get page => _page;
  int get pageSize => _pageSize;
  bool get isLoading => _isLoading;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isLoadingCalendar => _isLoadingCalendar;
  int? get mutatingBookingId => _mutatingBookingId;
  String? get errorMessage => _errorMessage;
  String? get calendarErrorMessage => _calendarErrorMessage;
  String? get detailErrorMessage => _detailErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _bookings.isNotEmpty ||
          _calendarBookings.isNotEmpty ||
          _selectedBooking != null) {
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
    _listRequestId++;
    _bookings = const [];
    _calendarBookings = const [];
    _calendarCache.clear();
    _calendarRequestId++;
    _selectedBooking = null;
    _totalItem = 0;
    _totalPage = 0;
    _page = 1;
    _pageSize = 10;
    _isLoading = false;
    _isLoadingDetail = false;
    _isLoadingCalendar = false;
    _mutatingBookingId = null;
    _errorMessage = null;
    _calendarErrorMessage = null;
    _detailErrorMessage = null;
    _actionErrorMessage = null;
    notifyListeners();
  }

  Future<void> fetchBookings({
    int page = 1,
    int pageSize = 10,
    String? search,
    String? status,
    int? roomId,
    DateTime? checkInFrom,
    DateTime? checkInTo,
  }) async {
    final targetPage = page == _page + 1 ? page : 1;
    final requestId = ++_listRequestId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _bookingService.getHostBookings(
        page: targetPage,
        pageSize: pageSize,
        search: search,
        status: status,
        roomId: roomId,
        checkInFrom: checkInFrom,
        checkInTo: checkInTo,
      );
      // Bộ lọc đã đổi trong lúc chờ -> bỏ kết quả cũ.
      if (requestId != _listRequestId) return;
      _bookings = List<HostBookingModel>.unmodifiable(
        targetPage > 1 ? [..._bookings, ...result.items] : result.items,
      );
      _totalItem = result.totalItem;
      _totalPage = result.totalPage;
      _page = result.page;
      _pageSize = result.pageSize;
    } on BookingException catch (error) {
      if (requestId == _listRequestId) _errorMessage = error.message;
    } catch (_) {
      if (requestId == _listRequestId) {
        _errorMessage = 'Không thể tải danh sách booking của Host.';
      }
    } finally {
      if (requestId == _listRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchBookingDetail(int bookingId) async {
    if (_isLoadingDetail) return;

    _isLoadingDetail = true;
    _detailErrorMessage = null;
    notifyListeners();
    try {
      _selectedBooking = await _bookingService.getHostBookingDetail(bookingId);
    } on BookingException catch (error) {
      _detailErrorMessage = error.message;
    } catch (_) {
      _detailErrorMessage = 'Không thể tải chi tiết booking của Host.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  String _calendarCacheKey(DateTime from, DateTime to, int? roomId) {
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '${fmt(from)}_${fmt(to)}_${roomId ?? 0}';
  }

  Future<void> fetchCalendar({
    required DateTime from,
    required DateTime to,
    int? roomId,
    bool forceRefresh = false,
  }) async {
    final normalizedRoomId = (roomId != null && roomId > 0) ? roomId : null;
    final key = _calendarCacheKey(from, to, normalizedRoomId);

    if (!forceRefresh && _calendarCache.containsKey(key)) {
      _calendarBookings = _calendarCache[key]!;
      _calendarErrorMessage = null;
      _isLoadingCalendar = false;
      notifyListeners();
      return;
    }

    final requestId = ++_calendarRequestId;
    _isLoadingCalendar = true;
    _calendarErrorMessage = null;
    notifyListeners();
    try {
      final fetched = List<HostBookingModel>.unmodifiable(
        await _bookingService.getHostBookingCalendar(
          from: from,
          to: to,
          roomId: normalizedRoomId,
        ),
      );
      if (requestId != _calendarRequestId) return;
      _calendarCache[key] = fetched;
      _calendarBookings = fetched;
    } on BookingException catch (error) {
      if (requestId != _calendarRequestId) return;
      _calendarErrorMessage = error.message;
    } catch (_) {
      if (requestId != _calendarRequestId) return;
      _calendarErrorMessage = 'Không thể tải lịch booking của Host.';
    } finally {
      if (requestId == _calendarRequestId) {
        _isLoadingCalendar = false;
        notifyListeners();
      }
    }
  }

  Future<bool> confirmBooking(int bookingId) =>
      _updateBooking(bookingId, _bookingService.confirmHostBooking);

  Future<bool> cancelBooking(int bookingId, {String? reason}) => _updateBooking(
    bookingId,
    (id) => _bookingService.cancelHostBooking(id, reason: reason),
  );

  Future<bool> checkInBooking(int bookingId) =>
      _updateBooking(bookingId, _bookingService.checkInHostBooking);

  Future<bool> checkOutBooking(int bookingId) =>
      _updateBooking(bookingId, _bookingService.checkOutHostBooking);

  Future<bool> markNoShowBooking(int bookingId) =>
      _updateBooking(bookingId, _bookingService.markNoShowHostBooking);

  Future<bool> _updateBooking(
    int bookingId,
    Future<HostBookingModel> Function(int) operation,
  ) async {
    if (_mutatingBookingId != null) return false;

    _mutatingBookingId = bookingId;
    _actionErrorMessage = null;
    notifyListeners();
    try {
      final updated = await operation(bookingId);
      _bookings = List<HostBookingModel>.unmodifiable(
        _bookings.map((item) => item.id == bookingId ? updated : item),
      );
      _calendarBookings = List<HostBookingModel>.unmodifiable(
        _calendarBookings.map((item) => item.id == bookingId ? updated : item),
      );
      _calendarCache.clear();
      if (_selectedBooking?.id == bookingId) _selectedBooking = updated;
      onDataChanged?.call();
      return true;
    } on BookingException catch (error) {
      _actionErrorMessage = error.message;
      return false;
    } catch (_) {
      _actionErrorMessage = 'Không thể cập nhật booking.';
      return false;
    } finally {
      _mutatingBookingId = null;
      notifyListeners();
    }
  }
}
