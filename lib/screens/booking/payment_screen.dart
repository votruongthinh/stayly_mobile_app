import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/widgets/booking/booking_step_indicator.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/payment/mock_payment_card.dart';
import 'package:app_stayly/widgets/payment/payment_receipt_view.dart';
import 'package:app_stayly/widgets/payment/payment_status_banner.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.bookingId,
    this.initialSession,
    this.draft,
    this.nowProvider,
  });

  final int bookingId;
  final PaymentSessionResult? initialSession;
  final BookingDraft? draft;
  final DateTime Function()? nowProvider;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  Timer? _countdownTimer;
  DateTime? _activeDeadline;
  bool _isHoldLocked = false;
  bool _expiryDialogShown = false;
  bool _isRecheckingHold = false;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  int get _effectiveBookingId => widget.bookingId > 0
      ? widget.bookingId
      : (widget.initialSession?.booking.id ?? 0);

  /// Đồng bộ countdown khi phiên thanh toán thay đổi (thay vì gọi trong `build()`).
  PaymentProvider? _paymentProvider;

  @override
  void initState() {
    super.initState();
    _paymentProvider = context.read<PaymentProvider>()
      ..addListener(_handlePaymentSessionChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncExpiryTimer(_currentResolvedSession());
      _initializePaymentFlow();
    });
  }

  void _handlePaymentSessionChanged() {
    // Đang hỏi lại server: phiên cũ trông như hết hạn, chờ kết quả mới.
    if (!mounted || _isRecheckingHold) return;
    _syncExpiryTimer(_currentResolvedSession());
  }

  @override
  void dispose() {
    _paymentProvider?.removeListener(_handlePaymentSessionChanged);
    _countdownTimer?.cancel();
    _countdownTimer = null;
    super.dispose();
  }

  DateTime? _resolveCountdownDeadline(PaymentSessionResult? session) {
    if (session == null || session.isPaid) return null;
    final payment = session.payment;
    if (payment != null && payment.isPending) {
      return payment.expiredAt ?? session.booking.holdExpiresAt;
    }
    return session.booking.holdExpiresAt;
  }

  bool _isSessionHoldExpired(PaymentSessionResult? session) {
    if (session == null || session.isPaid) return false;
    if (_isHoldLocked) return true;
    final now = _now();
    final payment = session.payment;
    if (payment != null &&
        payment.isPending &&
        payment.expiredAt != null &&
        !payment.expiredAt!.isAfter(now)) {
      return true;
    }
    final normalizedStatus = (session.booking.trangThai ?? '')
        .trim()
        .toLowerCase();
    if (normalizedStatus == 'expired') {
      return true;
    }
    if (session.booking.holdExpiresAt != null) {
      if (normalizedStatus == 'pending' &&
          !session.booking.holdExpiresAt!.isAfter(now)) {
        return true;
      }
    } else if (session.booking.isHoldExpired) {
      return true;
    }
    final deadline = _resolveCountdownDeadline(session);
    return deadline != null && !deadline.isAfter(now);
  }

  /// Đơn đã hủy mà chưa thanh toán: backend không cho thanh toán lại (`retry` chỉ nhận đơn `pending`).
  bool _isBookingCancelledUnpaid(PaymentSessionResult session) =>
      !session.isPaid &&
      (session.booking.trangThai ?? '').trim().toLowerCase() == 'cancelled';

  void _syncExpiryTimer(PaymentSessionResult? session) {
    if (!mounted) return;
    if (session == null ||
        session.isPaid ||
        _isBookingCancelledUnpaid(session)) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      _activeDeadline = null;
      return;
    }

    if (_isSessionHoldExpired(session)) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      _activeDeadline = null;
      if (!_isHoldLocked || !_expiryDialogShown) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _triggerExpiredOrUnavailableFlow(
            session: session,
            kind: BookingPaymentErrorKind.expiredHold,
          );
        });
      }
      return;
    }

    final deadline = _resolveCountdownDeadline(session);
    if (deadline == null) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      _activeDeadline = null;
      return;
    }

    if (_countdownTimer != null &&
        _countdownTimer!.isActive &&
        _activeDeadline == deadline) {
      return;
    }

    _countdownTimer?.cancel();
    _activeDeadline = deadline;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        _countdownTimer = null;
        return;
      }
      final remaining = deadline.difference(_now());
      if (remaining <= Duration.zero) {
        timer.cancel();
        _countdownTimer = null;
        _activeDeadline = null;
        _recheckHoldWithServer();
      } else {
        setState(() {});
      }
    });
  }

  /// Đồng hồ máy báo hết giờ: hỏi lại server trước khi khóa màn, vì tiền có thể
  /// vừa được trả ở giây cuối hoặc đồng hồ máy lệch.
  Future<void> _recheckHoldWithServer() async {
    final provider = context.read<PaymentProvider>();
    // Đang gửi thao tác: listener tự kiểm tra lại khi thao tác xong.
    if (provider.isBusy) return;

    final session = _currentResolvedSession();
    final bookingId = session?.booking.id ?? _effectiveBookingId;
    PaymentSessionResult? fresh;
    if (bookingId > 0) {
      _isRecheckingHold = true;
      try {
        fresh = await provider.loadBookingPayment(
          bookingId,
          forceRefresh: true,
        );
      } finally {
        _isRecheckingHold = false;
      }
    }
    if (!mounted) return;
    if (fresh == null) {
      // Không hỏi được server: giữ hành vi cũ theo hạn đã biết.
      _triggerExpiredOrUnavailableFlow(
        session: _currentResolvedSession(),
        kind: BookingPaymentErrorKind.expiredHold,
      );
      return;
    }
    _syncExpiryTimer(fresh);
  }

  PaymentSessionResult? _currentResolvedSession() {
    if (!mounted) return widget.initialSession;
    final paymentProvider = context.read<PaymentProvider>();
    final providerSession = paymentProvider.currentSession;
    final bookingId = _effectiveBookingId;
    if (providerSession != null &&
        (bookingId <= 0 || providerSession.booking.id == bookingId)) {
      return providerSession;
    }
    return widget.initialSession;
  }

  int _resolveRoomId(PaymentSessionResult? session) {
    final fromBooking = session?.booking.maPhong ?? 0;
    if (fromBooking > 0) return fromBooking;
    final fromDraft = widget.draft?.roomId ?? 0;
    if (fromDraft > 0) return fromDraft;
    try {
      return context.read<BookingProvider>().currentRoomId ?? 0;
    } on ProviderNotFoundException catch (_) {
      return 0;
    }
  }

  void _clearBookingSelectionSafe() {
    try {
      context.read<BookingProvider>().clearBookingSelection();
    } on ProviderNotFoundException catch (_) {
      // Cho phép test PaymentScreen độc lập không cần BookingProvider.
    }
  }

  void _navigateBackToRoom(PaymentSessionResult? session) {
    if (!mounted) return;
    _clearBookingSelectionSafe();
    final roomId = _resolveRoomId(session);
    final targetRoute = roomId > 0 ? '/home/room/$roomId' : '/home';
    if (GoRouter.maybeOf(context) != null) {
      context.go(targetRoute);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _triggerExpiredOrUnavailableFlow({
    required PaymentSessionResult? session,
    required BookingPaymentErrorKind kind,
    String? backendMessage,
  }) async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (!mounted) return;

    if (!_isHoldLocked) {
      setState(() {
        _isHoldLocked = true;
      });
    }

    if (_expiryDialogShown) return;
    _expiryDialogShown = true;

    final isRoomUnavailable = kind == BookingPaymentErrorKind.roomUnavailable;
    final dialogTitle = isRoomUnavailable
        ? 'Phòng không còn khả dụng'
        : 'Đã hết thời gian giữ chỗ';
    final dialogContent =
        isRoomUnavailable &&
            backendMessage != null &&
            backendMessage.trim().isNotEmpty
        ? '${backendMessage.trim()}\nVui lòng chọn lại ngày để tiếp tục đặt phòng.'
        : 'Vui lòng chọn lại ngày để tiếp tục đặt phòng.';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(dialogTitle),
            content: Text(dialogContent),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _navigateBackToRoom(session);
                },
                child: const Text('Về trang phòng'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleBackendActionError({
    required PaymentProvider provider,
    required PaymentSessionResult? session,
  }) {
    final msg = provider.errorMessage;
    if (msg == null || msg.trim().isEmpty) return;

    final kind = classifyBookingPaymentError(
      msg,
      statusCode: provider.lastErrorStatusCode,
    );
    if (kind == BookingPaymentErrorKind.expiredHold ||
        kind == BookingPaymentErrorKind.roomUnavailable) {
      ScaffoldMessenger.of(
        context,
      ).showStaylySnackBar(msg, type: StaylySnackBarType.error);
      _triggerExpiredOrUnavailableFlow(
        session: session,
        kind: kind,
        backendMessage: msg,
      );
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showStaylySnackBar(msg, type: StaylySnackBarType.error);
  }

  Future<void> _initializePaymentFlow() async {
    final paymentProvider = context.read<PaymentProvider>();
    final bookingId = _effectiveBookingId;

    if (widget.initialSession != null) {
      paymentProvider.seedSession(widget.initialSession!);
      return;
    }

    if (bookingId > 0) {
      final loaded = await paymentProvider.loadBookingPayment(
        bookingId,
        forceRefresh: true,
      );
      if (!mounted) return;
      if (loaded == null && paymentProvider.errorMessage != null) {
        _handleBackendActionError(provider: paymentProvider, session: null);
      }
    }
  }

  void _syncMyBookingsInBackground() {
    try {
      final bookingProvider = context.read<BookingProvider>();
      unawaited(bookingProvider.fetchMyBookings(forceRefresh: true));
      final roomId = _resolveRoomId(_currentResolvedSession());
      if (roomId > 0) {
        unawaited(
          bookingProvider.fetchRoomAvailability(roomId, forceRefresh: true),
        );
      }
    } on ProviderNotFoundException catch (_) {
      // Cho phép test PaymentScreen độc lập không cần BookingProvider.
    }
  }

  Future<void> _handleConfirmPayment(
    int bookingId, {
    int? paymentId,
    required String method,
  }) async {
    final provider = context.read<PaymentProvider>();
    if (provider.isBusy) return;

    final currentSession = _currentResolvedSession();
    if (_isSessionHoldExpired(currentSession)) {
      await _triggerExpiredOrUnavailableFlow(
        session: currentSession,
        kind: BookingPaymentErrorKind.expiredHold,
      );
      return;
    }

    final updated = await provider.confirmPayment(
      bookingId,
      paymentId: paymentId,
      paymentMethod: method,
    );
    if (!mounted) return;

    if (updated != null && updated.isPaid) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      _syncMyBookingsInBackground();
      ScaffoldMessenger.of(context).showStaylySnackBar(
        updated.alreadyConfirmed
            ? 'Đơn đặt phòng đã được xác nhận thanh toán trước đó.'
            : 'Thanh toán thành công! Đơn đặt phòng đã được xác nhận.',
        type: StaylySnackBarType.success,
      );
    } else if (provider.errorMessage != null) {
      _handleBackendActionError(provider: provider, session: currentSession);
    }
  }

  Future<void> _handleFailPayment(int bookingId, {int? paymentId}) async {
    final provider = context.read<PaymentProvider>();
    if (provider.isBusy) return;

    final currentSession = _currentResolvedSession();
    if (_isSessionHoldExpired(currentSession)) {
      await _triggerExpiredOrUnavailableFlow(
        session: currentSession,
        kind: BookingPaymentErrorKind.expiredHold,
      );
      return;
    }

    final updated = await provider.failPayment(
      bookingId,
      paymentId: paymentId,
      reason: 'Giao dịch không thành công',
    );
    if (!mounted) return;

    if (updated != null && updated.payment?.isFailed == true) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Đã ghi nhận thanh toán thất bại. Bạn có thể bấm Thử thanh toán lại.',
        type: StaylySnackBarType.error,
      );
    } else if (provider.errorMessage != null) {
      _handleBackendActionError(provider: provider, session: currentSession);
    }
  }

  Future<void> _handleRetryPayment(
    int bookingId, {
    required String method,
  }) async {
    final provider = context.read<PaymentProvider>();
    if (provider.isBusy) return;

    final currentSession = _currentResolvedSession();
    if (_isSessionHoldExpired(currentSession)) {
      await _triggerExpiredOrUnavailableFlow(
        session: currentSession,
        kind: BookingPaymentErrorKind.expiredHold,
      );
      return;
    }

    final updated = await provider.retryPayment(
      bookingId,
      paymentMethod: method,
    );
    if (!mounted) return;

    if (updated != null && updated.payment?.isPending == true) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Đã tạo phiên thanh toán mới.',
        type: StaylySnackBarType.success,
      );
    } else if (provider.errorMessage != null) {
      _handleBackendActionError(provider: provider, session: currentSession);
    }
  }

  /// Đổi cách thanh toán: dùng API retry có sẵn, backend tự thay phiên `PENDING` cũ
  /// bằng phiên mới theo cách đã chọn và giữ nguyên hạn giữ chỗ của đơn.
  Future<void> _handleChangePaymentMethod(
    int bookingId, {
    required String currentMethod,
  }) async {
    final provider = context.read<PaymentProvider>();
    if (provider.isBusy) return;

    final newMethod = await showChangePaymentMethodSheet(
      context,
      currentMethod: currentMethod,
    );
    if (newMethod == null || !mounted) return;

    // Kiểm tra sau khi đóng bảng chọn vì đồng hồ giữ chỗ có thể đã hết trong lúc chọn.
    final currentSession = _currentResolvedSession();
    if (_isSessionHoldExpired(currentSession)) {
      await _triggerExpiredOrUnavailableFlow(
        session: currentSession,
        kind: BookingPaymentErrorKind.expiredHold,
      );
      return;
    }

    final updated = await provider.retryPayment(
      bookingId,
      paymentMethod: newMethod,
    );
    if (!mounted) return;

    if (updated != null && updated.payment?.isPending == true) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Đã chuyển sang ${mockPaymentMethodLabel(newMethod)}.',
        type: StaylySnackBarType.success,
      );
    } else if (provider.errorMessage != null) {
      _handleBackendActionError(provider: provider, session: currentSession);
    }
  }

  Future<void> _handleBack(BuildContext context, bool isPaid) async {
    if (isPaid) {
      _syncMyBookingsInBackground();
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(isPaid ? '/home/trips' : '/home');
    }
  }

  String _statusLabel(String status) {
    switch (status.trim().toUpperCase()) {
      case 'PAID':
        return 'Đã thanh toán';
      case 'PENDING':
        return 'Đang chờ thanh toán';
      case 'FAILED':
        return 'Thanh toán không thành công';
      case 'CANCELLED':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<PaymentProvider>();
    final providerSession = paymentProvider.currentSession;
    final bookingId = _effectiveBookingId;
    final session =
        (providerSession != null &&
            (bookingId <= 0 || providerSession.booking.id == bookingId))
        ? providerSession
        : widget.initialSession;

    final isLoading = paymentProvider.isLoadingPayment && session == null;
    final isBusy =
        paymentProvider.isProcessingAction || paymentProvider.isCheckingOut;
    final isPaid = session?.isPaid == true;
    final body = _buildBody(
      context: context,
      paymentProvider: paymentProvider,
      session: session,
      isLoading: isLoading,
      isBusy: isBusy,
      activeAction: paymentProvider.activeAction,
      errorMessage: paymentProvider.errorMessage,
      activeMethod: paymentProvider.activeMethod,
    );

    return PopScope(
      canPop: !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && isPaid) {
          _syncMyBookingsInBackground();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: StaylyAppBar(
          title: isPaid ? 'Đặt phòng thành công' : 'Chi tiết thanh toán',
          leading: IconButton(
            tooltip: 'Quay lại',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: isBusy ? null : () => _handleBack(context, isPaid),
          ),
        ),
        body: session == null
            ? body
            : Column(
                children: [
                  BookingStepIndicator(currentStep: isPaid ? 4 : 3),
                  Expanded(child: body),
                ],
              ),
        bottomNavigationBar: session != null
            ? _buildBottomBar(
                context: context,
                session: session,
                isBusy: isBusy,
                activeAction: paymentProvider.activeAction,
              )
            : null,
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required PaymentProvider paymentProvider,
    required PaymentSessionResult? session,
    required bool isLoading,
    required bool isBusy,
    required String? activeAction,
    required String? errorMessage,
    required String activeMethod,
  }) {
    if (isLoading) {
      return const StaylyLoadingView(
        message: 'Đang tải thông tin thanh toán...',
      );
    }

    if (session == null) {
      final hasInvalidBookingId = _effectiveBookingId <= 0;
      return StaylyEmptyView(
        icon: Icons.payments_outlined,
        title: hasInvalidBookingId
            ? 'Mã đặt phòng không hợp lệ'
            : 'Chưa thể tải phiên thanh toán',
        description: hasInvalidBookingId
            ? 'Không xác định được đơn đặt phòng cần thanh toán.'
            : (errorMessage ?? 'Không tải được phiên thanh toán.'),
        actionLabel: hasInvalidBookingId ? 'Về trang chủ' : 'Thử lại',
        onAction: (isBusy || paymentProvider.isLoadingPayment)
            ? null
            : (hasInvalidBookingId
                  ? () => context.go('/home')
                  : () => _initializePaymentFlow()),
      );
    }

    if (session.isPaid) {
      return PaymentSuccessReceiptView(session: session, draft: widget.draft);
    }

    final booking = session.booking;
    final payment = session.payment;
    final amount = session.displayAmount;
    final isCancelled = _isBookingCancelledUnpaid(session);
    final isHoldExpired = !isCancelled && _isSessionHoldExpired(session);
    final isPendingActive =
        !isHoldExpired && payment != null && payment.isPending;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PaymentStatusBanner(
            booking: booking,
            payment: payment,
            fallbackMethod: activeMethod,
          ),
          const SizedBox(height: AppSpacing.md),
          if (isCancelled) ...[
            _ExpiredHoldNoticeCard(
              icon: Icons.event_busy_outlined,
              title: 'Đơn đặt phòng đã hủy',
              subtitle: 'Đã hủy',
              message:
                  'Đơn này đã bị hủy nên không thể thanh toán. Bạn có thể đặt lại từ trang phòng.',
              onBackToRoom: () => _navigateBackToRoom(session),
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (isHoldExpired) ...[
            _ExpiredHoldNoticeCard(
              onBackToRoom: () => _navigateBackToRoom(session),
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (isPendingActive) ...[
            MockPaymentCard(
              payment: payment,
              amount: amount,
              isBusy: isBusy,
              isExpired: isHoldExpired,
              activeAction: activeAction,
              onFailPayment: () =>
                  _handleFailPayment(booking.id, paymentId: payment.id),
              onChangeMethod: () => _handleChangePaymentMethod(
                booking.id,
                currentMethod: payment.normalizedMethod,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ] else ...[
            MockPaymentRetryCard(
              payment: payment,
              selectedMethod: paymentProvider.selectedMethod,
              statusLabel: payment == null
                  ? (booking.isHoldExpired ? 'Hết hạn giữ chỗ' : '')
                  : _statusLabel(payment.trangThai),
              errorMessage: errorMessage,
              isBusy: isBusy,
              onSelectMethod: paymentProvider.setPaymentMethod,
              onRetryPayment: () => _handleRetryPayment(
                booking.id,
                method: paymentProvider.selectedMethod,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          PaymentBookingSummaryCard(booking: booking, draft: widget.draft),
          if (errorMessage != null && isPendingActive) ...[
            const SizedBox(height: AppSpacing.md),
            PaymentErrorBox(message: errorMessage),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar({
    required BuildContext context,
    required PaymentSessionResult session,
    required bool isBusy,
    required String? activeAction,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.stickyBar,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: _buildBottomBarAction(
            context: context,
            session: session,
            isBusy: isBusy,
            activeAction: activeAction,
          ),
        ),
      ),
    );
  }

  /// Thanh dưới theo trạng thái phiên: đã trả → hết giữ chỗ/đã hủy → đang chờ xác nhận → tạo lại phiên.
  Widget _buildBottomBarAction({
    required BuildContext context,
    required PaymentSessionResult session,
    required bool isBusy,
    required String? activeAction,
  }) {
    if (session.isPaid) return _buildPaidActions(context);

    final isHoldExpired =
        _isSessionHoldExpired(session) || _isBookingCancelledUnpaid(session);
    if (isHoldExpired) {
      return FilledButton.icon(
        onPressed: () => _navigateBackToRoom(session),
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Về trang phòng'),
      );
    }

    final payment = session.payment;
    if (payment != null && payment.isPending) {
      return _buildConfirmBar(
        session: session,
        payment: payment,
        isBusy: isBusy,
        isSpinning:
            isBusy && (activeAction == null || activeAction == 'confirm'),
      );
    }

    final selectedMethod = context.read<PaymentProvider>().selectedMethod;
    final isRetrySpinning =
        isBusy && (activeAction == null || activeAction == 'retry');
    return FilledButton.icon(
      onPressed: isBusy
          ? null
          : () =>
                _handleRetryPayment(session.booking.id, method: selectedMethod),
      icon: isRetrySpinning
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.refresh_rounded),
      label: Text(
        isRetrySpinning
            ? 'Đang tạo phiên...'
            : (payment == null
                  ? 'Tạo phiên thanh toán mới'
                  : 'Thử thanh toán lại'),
      ),
    );
  }

  Widget _buildPaidActions(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: OutlinedButton(
            onPressed: () => context.go('/home'),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Về trang chủ'),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: FilledButton(
            onPressed: () {
              _syncMyBookingsInBackground();
              context.go('/home/trips');
            },
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Xem chuyến đi'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmBar({
    required PaymentSessionResult session,
    required PaymentModel payment,
    required bool isBusy,
    required bool isSpinning,
  }) {
    return Row(
      children: [
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tổng thanh toán', style: AppTypography.caption),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatVnd(session.displayAmount),
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: FilledButton.icon(
            onPressed: isBusy
                ? null
                : () => _handleConfirmPayment(
                    session.booking.id,
                    paymentId: payment.id,
                    // Xác nhận đúng cách của phiên đang mở; muốn cách khác thì bấm "Đổi cách thanh toán".
                    method: payment.normalizedMethod,
                  ),
            icon: isSpinning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(isSpinning ? 'Đang xử lý...' : 'Xác nhận thanh toán'),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpiredHoldNoticeCard extends StatelessWidget {
  const _ExpiredHoldNoticeCard({
    required this.onBackToRoom,
    this.icon = Icons.timer_off_outlined,
    this.title = 'Đã hết thời gian giữ chỗ',
    this.subtitle = 'Hết hạn giữ chỗ',
    this.message = 'Vui lòng chọn lại ngày để tiếp tục đặt phòng.',
  });

  final VoidCallback onBackToRoom;
  final IconData icon;
  final String title;
  final String subtitle;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.errorTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.error),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.caption.copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onBackToRoom,
              child: const Text('Về trang phòng'),
            ),
          ),
        ],
      ),
    );
  }
}
