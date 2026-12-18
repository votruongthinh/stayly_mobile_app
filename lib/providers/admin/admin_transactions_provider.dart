import 'package:app_stayly/models/admin/admin_models.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/admin/admin_provider_helpers.dart';
import 'package:app_stayly/services/booking_service.dart';
import 'package:app_stayly/services/payment_service.dart';
import 'package:flutter/foundation.dart';

class AdminTransactionsProvider extends ChangeNotifier with AdminSessionMixin {
  AdminTransactionsProvider({
    BookingService? bookingService,
    PaymentService? paymentService,
  }) : _bookingService = bookingService ?? BookingService(),
       _paymentService = paymentService ?? PaymentService();

  final BookingService _bookingService;
  final PaymentService _paymentService;

  static const int _pageSize = 10;

  List<HostBookingModel> _bookings = const [];
  int _bookingPage = 1;
  int _bookingTotalPage = 1;
  int _bookingTotalItem = 0;
  String _bookingSearch = '';
  String _bookingStatusFilter = 'all';
  HostBookingModel? _selectedBooking;
  bool _isLoadingBookings = false;
  int _bookingsRequestId = 0;
  bool _isLoadingBookingDetail = false;
  bool _hasLoadedBookings = false;
  String? _bookingsError;

  List<AdminPaymentItem> _payments = const [];
  int _paymentPage = 1;
  int _paymentTotalPage = 1;
  int _paymentTotalItem = 0;
  String _paymentSearch = '';
  String _paymentStatusFilter = 'all';
  bool _isLoadingPayments = false;
  int _paymentsRequestId = 0;
  bool _hasLoadedPayments = false;
  String? _paymentsError;

  bool _isSubmitting = false;

  VoidCallback? onDataChanged;

  List<HostBookingModel> get bookings => _bookings;
  int get bookingPage => _bookingPage;
  int get bookingTotalPage => _bookingTotalPage;
  int get bookingTotalItem => _bookingTotalItem;
  String get bookingStatusFilter => _bookingStatusFilter;
  HostBookingModel? get selectedBooking => _selectedBooking;
  bool get isLoadingBookings => _isLoadingBookings;
  bool get isLoadingBookingDetail => _isLoadingBookingDetail;
  bool get hasLoadedBookings => _hasLoadedBookings;
  String? get bookingsError => _bookingsError;

  List<AdminPaymentItem> get payments => _payments;
  int get paymentPage => _paymentPage;
  int get paymentTotalPage => _paymentTotalPage;
  int get paymentTotalItem => _paymentTotalItem;
  String get paymentStatusFilter => _paymentStatusFilter;
  bool get isLoadingPayments => _isLoadingPayments;
  bool get hasLoadedPayments => _hasLoadedPayments;
  String? get paymentsError => _paymentsError;

  bool get isSubmitting => _isSubmitting;

  @override
  void resetAdminState() {
    _bookings = const [];
    _bookingPage = 1;
    _bookingTotalPage = 1;
    _bookingTotalItem = 0;
    _bookingSearch = '';
    _bookingStatusFilter = 'all';
    _selectedBooking = null;
    _isLoadingBookings = false;
    _bookingsRequestId++;
    _isLoadingBookingDetail = false;
    _hasLoadedBookings = false;
    _bookingsError = null;

    _payments = const [];
    _paymentPage = 1;
    _paymentTotalPage = 1;
    _paymentTotalItem = 0;
    _paymentSearch = '';
    _paymentStatusFilter = 'all';
    _isLoadingPayments = false;
    _paymentsRequestId++;
    _hasLoadedPayments = false;
    _paymentsError = null;
    _isSubmitting = false;
  }

  Future<void> loadBookings({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _bookingPage + 1 ? page : 1;
    if (_isLoadingBookings && !forceRefresh) return;
    final requestId = ++_bookingsRequestId;

    _isLoadingBookings = true;
    _bookingsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final result = await _bookingService.getAdminBookings(
        page: targetPage,
        pageSize: _pageSize,
        search: _bookingSearch,
        status: _bookingStatusFilter == 'all' ? null : _bookingStatusFilter,
      );
      if (requestId != _bookingsRequestId) return;
      _bookings = targetPage > 1
          ? [..._bookings, ...result.items]
          : result.items;
      _bookingPage = result.page;
      _bookingTotalPage = result.totalPage;
      _bookingTotalItem = result.totalItem;
      _hasLoadedBookings = true;
    } catch (error) {
      if (requestId != _bookingsRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách đơn đặt phòng.',
      );
      _bookingsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _bookingsRequestId) {
        _isLoadingBookings = false;
        notifyListeners();
      }
    }
  }

  Future<void> setBookingSearch(String query) async {
    final normalized = query.trim();
    if (_bookingSearch == normalized) return;
    _bookingSearch = normalized;
    await loadBookings(page: 1, forceRefresh: true);
  }

  Future<void> setBookingStatusFilter(String status) async {
    if (_bookingStatusFilter == status) return;
    _bookingStatusFilter = status;
    await loadBookings(page: 1, forceRefresh: true);
  }

  Future<void> loadBookingDetail(int bookingId) async {
    _isLoadingBookingDetail = true;
    _bookingsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      _selectedBooking = await _bookingService.getAdminBookingDetail(bookingId);
    } catch (error) {
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải chi tiết đơn đặt phòng.',
      );
      _bookingsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      _isLoadingBookingDetail = false;
      notifyListeners();
    }
  }

  Future<({bool ok, String message})> confirmBooking(int bookingId) =>
      _mutateBooking(
        action: () => _bookingService.confirmAdminBooking(bookingId),
        successMessage: 'Đã xác nhận đơn đặt phòng.',
        fallbackError: 'Không thể xác nhận đơn đặt phòng.',
      );

  Future<({bool ok, String message})> cancelBooking(
    int bookingId, {
    String? reason,
  }) => _mutateBooking(
    action: () => _bookingService.cancelAdminBooking(bookingId, reason: reason),
    successMessage: 'Đã hủy đơn đặt phòng.',
    fallbackError: 'Không thể hủy đơn đặt phòng.',
  );

  Future<({bool ok, String message})> checkInBooking(int bookingId) =>
      _mutateBooking(
        action: () => _bookingService.checkInAdminBooking(bookingId),
        successMessage: 'Đã xác nhận khách nhận phòng.',
        fallbackError: 'Không thể xác nhận nhận phòng.',
      );

  Future<({bool ok, String message})> checkOutBooking(int bookingId) =>
      _mutateBooking(
        action: () => _bookingService.checkOutAdminBooking(bookingId),
        successMessage: 'Đã xác nhận khách trả phòng.',
        fallbackError: 'Không thể xác nhận trả phòng.',
      );

  Future<({bool ok, String message})> markNoShowBooking(int bookingId) =>
      _mutateBooking(
        action: () => _bookingService.markNoShowAdminBooking(bookingId),
        successMessage: 'Đã ghi nhận khách không đến.',
        fallbackError: 'Không thể ghi nhận khách không đến.',
      );

  Future<({bool ok, String message})> _mutateBooking({
    required Future<HostBookingModel> Function() action,
    required String successMessage,
    required String fallbackError,
  }) async {
    if (_isSubmitting) {
      return (ok: false, message: 'Đang xử lý yêu cầu trước đó.');
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final updated = await action();
      _selectedBooking = updated;
      await Future.wait([
        loadBookings(page: _bookingPage, forceRefresh: true),
        if (_hasLoadedPayments)
          loadPayments(page: _paymentPage, forceRefresh: true),
      ]);
      onDataChanged?.call();
      return (ok: true, message: successMessage);
    } catch (error) {
      final parsed = parseAdminProviderError(error, fallback: fallbackError);
      setUnauthorized(parsed.unauthorized);
      return (ok: false, message: parsed.message);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> loadPayments({int? page, bool forceRefresh = false}) async {
    final targetPage = page != null && page == _paymentPage + 1 ? page : 1;
    if (_isLoadingPayments && !forceRefresh) return;
    final requestId = ++_paymentsRequestId;

    _isLoadingPayments = true;
    _paymentsError = null;
    setUnauthorized(false);
    notifyListeners();

    try {
      final result = await _paymentService.getAdminPayments(
        page: targetPage,
        pageSize: _pageSize,
        status: _paymentStatusFilter == 'all' ? null : _paymentStatusFilter,
        search: _paymentSearch,
      );
      if (requestId != _paymentsRequestId) return;
      _payments = targetPage > 1
          ? [..._payments, ...result.items]
          : result.items;
      _paymentPage = result.page;
      _paymentTotalPage = result.totalPage;
      _paymentTotalItem = result.totalItem;
      _hasLoadedPayments = true;
    } catch (error) {
      if (requestId != _paymentsRequestId) return;
      final parsed = parseAdminProviderError(
        error,
        fallback: 'Không thể tải danh sách giao dịch thanh toán.',
      );
      _paymentsError = parsed.message;
      setUnauthorized(parsed.unauthorized);
    } finally {
      if (requestId == _paymentsRequestId) {
        _isLoadingPayments = false;
        notifyListeners();
      }
    }
  }

  Future<void> setPaymentSearch(String query) async {
    final normalized = query.trim();
    if (_paymentSearch == normalized) return;
    _paymentSearch = normalized;
    await loadPayments(page: 1, forceRefresh: true);
  }

  Future<void> setPaymentStatusFilter(String status) async {
    if (_paymentStatusFilter == status) return;
    _paymentStatusFilter = status;
    await loadPayments(page: 1, forceRefresh: true);
  }
}
