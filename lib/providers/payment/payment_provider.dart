import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/services/payment_service.dart';
import 'package:flutter/foundation.dart';

class PaymentProvider extends ChangeNotifier {
  PaymentProvider({PaymentService? paymentService})
    : _paymentService = paymentService ?? PaymentService();

  final PaymentService _paymentService;

  PaymentSessionResult? _currentSession;
  String _selectedMethod = 'MOCK_WALLET';
  bool _isCheckingOut = false;
  bool _isLoadingPayment = false;
  bool _isProcessingAction = false;
  String? _activeAction;
  String? _errorMessage;
  int? _lastErrorStatusCode;
  String? _successMessage;

  PaymentSessionResult? get currentSession => _currentSession;
  String get selectedMethod => _selectedMethod;
  bool get isCheckingOut => _isCheckingOut;
  bool get isLoadingPayment => _isLoadingPayment;
  bool get isProcessingAction => _isProcessingAction;
  bool get isBusy => _isCheckingOut || _isLoadingPayment || _isProcessingAction;
  String? get activeAction => _activeAction;
  String? get errorMessage => _errorMessage;
  int? get lastErrorStatusCode => _lastErrorStatusCode;

  String get activeMethod {
    final payment = _currentSession?.payment;
    if (payment != null && payment.phuongThuc != null) {
      return payment.normalizedMethod;
    }
    return _selectedMethod;
  }

  void setPaymentMethod(String method) {
    final normalized = normalizeMockPaymentMethod(method);
    if (_selectedMethod == normalized &&
        _errorMessage == null &&
        _lastErrorStatusCode == null) {
      return;
    }
    _selectedMethod = normalized;
    _errorMessage = null;
    _lastErrorStatusCode = null;
    notifyListeners();
  }

  void seedSession(PaymentSessionResult session) {
    _currentSession = session;
    _syncMethodFromSession(session);
    _errorMessage = null;
    _lastErrorStatusCode = null;
    _successMessage = session.isPaid
        ? (session.message ?? 'Thanh toán thành công!')
        : null;
    notifyListeners();
  }

  int? _activeUserId;

  void syncAuthSession({required bool isAuthenticated, int? userId}) {
    if (!isAuthenticated || userId == null) {
      if (_activeUserId != null ||
          _currentSession != null ||
          _errorMessage != null ||
          _successMessage != null) {
        _activeUserId = null;
        reset();
      }
      return;
    }
    if (_activeUserId != userId) {
      _activeUserId = userId;
      if (_currentSession != null || _errorMessage != null) {
        reset();
      }
    }
  }

  void clearError() {
    if (_errorMessage == null && _lastErrorStatusCode == null) return;
    _errorMessage = null;
    _lastErrorStatusCode = null;
    notifyListeners();
  }

  /// Tăng khi [reset] (đăng xuất): response của request cũ về muộn bị bỏ qua.
  int _generation = 0;

  void reset() {
    _generation++;
    _currentSession = null;
    _selectedMethod = 'MOCK_WALLET';
    _isCheckingOut = false;
    _isLoadingPayment = false;
    _isProcessingAction = false;
    _activeAction = null;
    _errorMessage = null;
    _lastErrorStatusCode = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<PaymentSessionResult?> checkoutBooking(
    BookingDraft draft, {
    String? paymentMethod,
  }) async {
    if (_isCheckingOut || _isProcessingAction) return null;

    final method = normalizeMockPaymentMethod(paymentMethod ?? _selectedMethod);
    _selectedMethod = method;
    _isCheckingOut = true;
    _activeAction = 'checkout';
    _errorMessage = null;
    _lastErrorStatusCode = null;
    _successMessage = null;
    notifyListeners();

    final generation = _generation;
    try {
      final session = await _paymentService.checkoutBooking(
        draft,
        paymentMethod: method,
      );
      if (generation != _generation) return null;
      _currentSession = session;
      _syncMethodFromSession(session);
      return session;
    } on PaymentException catch (error) {
      if (generation != _generation) return null;
      _errorMessage = error.message;
      _lastErrorStatusCode = error.statusCode;
      return null;
    } catch (_) {
      if (generation != _generation) return null;
      _errorMessage = 'Không thể khởi tạo đơn đặt phòng và thanh toán.';
      return null;
    } finally {
      if (generation == _generation) {
        _isCheckingOut = false;
        _activeAction = null;
        notifyListeners();
      }
    }
  }

  Future<PaymentSessionResult?> loadBookingPayment(
    int bookingId, {
    bool forceRefresh = false,
  }) async {
    if (bookingId <= 0) {
      _errorMessage = 'Mã đặt phòng không hợp lệ.';
      notifyListeners();
      return null;
    }
    if (_isLoadingPayment || _isCheckingOut || _isProcessingAction) {
      return null;
    }
    if (!forceRefresh &&
        _currentSession?.booking.id == bookingId &&
        _currentSession?.payment != null) {
      return _currentSession;
    }

    if (_currentSession?.booking.id != bookingId) {
      _currentSession = null;
    }
    _isLoadingPayment = true;
    _activeAction = 'load';
    _errorMessage = null;
    _lastErrorStatusCode = null;
    notifyListeners();

    final generation = _generation;
    try {
      final session = await _paymentService.getBookingPayment(bookingId);
      if (generation != _generation) return null;
      _currentSession = session;
      _syncMethodFromSession(session);
      if (session.isPaid) {
        _successMessage = session.message ?? 'Thanh toán thành công!';
      }
      return session;
    } on PaymentException catch (error) {
      if (generation != _generation) return null;
      _errorMessage = error.message;
      _lastErrorStatusCode = error.statusCode;
      return null;
    } catch (_) {
      if (generation != _generation) return null;
      _errorMessage = 'Không thể tải thông tin thanh toán.';
      return null;
    } finally {
      if (generation == _generation) {
        _isLoadingPayment = false;
        _activeAction = null;
        notifyListeners();
      }
    }
  }

  Future<PaymentSessionResult?> confirmPayment(
    int bookingId, {
    int? paymentId,
    String? paymentMethod,
  }) async {
    if (bookingId <= 0 || _isProcessingAction || _isCheckingOut) return null;
    final targetMethod = paymentMethod != null
        ? normalizeMockPaymentMethod(paymentMethod)
        : _selectedMethod;
    return _runSessionAction(
      bookingId: bookingId,
      actionKey: 'confirm',
      fallbackError: 'Không thể xác nhận thanh toán.',
      onSuccess: (session) {
        if (session.isPaid) {
          _successMessage = session.alreadyConfirmed
              ? (session.message ??
                    'Đơn đặt phòng đã được xác nhận thanh toán trước đó.')
              : (session.message ?? 'Xác nhận thanh toán thành công!');
        }
      },
      action: () => _paymentService.confirmMockPayment(
        bookingId,
        paymentId: paymentId,
        paymentMethod: targetMethod,
      ),
    );
  }

  Future<PaymentSessionResult?> failPayment(
    int bookingId, {
    int? paymentId,
    String? reason,
  }) async {
    if (bookingId <= 0 || _isProcessingAction || _isCheckingOut) return null;
    return _runSessionAction(
      bookingId: bookingId,
      actionKey: 'fail',
      fallbackError: 'Không thể ghi nhận thanh toán thất bại.',
      action: () => _paymentService.failMockPayment(
        bookingId,
        paymentId: paymentId,
        reason: reason,
      ),
    );
  }

  Future<PaymentSessionResult?> retryPayment(
    int bookingId, {
    String? paymentMethod,
  }) async {
    if (bookingId <= 0 || _isProcessingAction || _isCheckingOut) return null;
    final targetMethod = normalizeMockPaymentMethod(
      paymentMethod ?? _selectedMethod,
    );
    return _runSessionAction(
      bookingId: bookingId,
      actionKey: 'retry',
      fallbackError: 'Không thể tạo phiên thanh toán mới.',
      action: () => _paymentService.retryMockPayment(
        bookingId,
        paymentMethod: targetMethod,
      ),
    );
  }

  /// Tải ảnh QR VietQR cho thẻ chuyển khoản; không thay đổi state thanh toán.
  Future<({Uint8List bytes, bool isSvg})?> fetchVietQrImage(String url) =>
      _paymentService.fetchVietQrImage(url);

  Future<PaymentSessionResult?> cancelPayment(int bookingId) async {
    if (bookingId <= 0 || _isProcessingAction || _isCheckingOut) return null;
    return _runSessionAction(
      bookingId: bookingId,
      actionKey: 'cancel',
      fallbackError: 'Không thể hủy phiên thanh toán hiện tại.',
      action: () => _paymentService.cancelBookingPayment(bookingId),
    );
  }

  Future<PaymentSessionResult?> _runSessionAction({
    required int bookingId,
    required String actionKey,
    required String fallbackError,
    required Future<PaymentSessionResult> Function() action,
    void Function(PaymentSessionResult session)? onSuccess,
  }) async {
    if (bookingId <= 0 || _isProcessingAction || _isCheckingOut) return null;

    _isProcessingAction = true;
    _activeAction = actionKey;
    _errorMessage = null;
    _lastErrorStatusCode = null;
    _successMessage = null;
    notifyListeners();

    final generation = _generation;
    try {
      final session = await action();
      if (generation != _generation) return null;
      _currentSession = session;
      _syncMethodFromSession(session);
      onSuccess?.call(session);
      return session;
    } on PaymentException catch (error) {
      if (generation != _generation) return null;
      _errorMessage = error.message;
      _lastErrorStatusCode = error.statusCode;
      return null;
    } catch (_) {
      if (generation != _generation) return null;
      _errorMessage = fallbackError;
      return null;
    } finally {
      if (generation == _generation) {
        _isProcessingAction = false;
        _activeAction = null;
        notifyListeners();
      }
    }
  }

  void _syncMethodFromSession(PaymentSessionResult session) {
    final payment = session.payment;
    if (payment == null) return;
    _selectedMethod = payment.normalizedMethod;
  }
}
