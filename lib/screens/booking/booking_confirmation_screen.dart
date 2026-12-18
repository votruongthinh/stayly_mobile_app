import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/providers/booking/booking_provider.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/profile/profile_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/widgets/booking/booking_customer_step.dart';
import 'package:app_stayly/widgets/booking/booking_info_step.dart';
import 'package:app_stayly/widgets/booking/booking_price_payment_step.dart';
import 'package:app_stayly/widgets/booking/booking_stay_step.dart';
import 'package:app_stayly/widgets/booking/booking_step_indicator.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _guestNameController;
  late final TextEditingController _guestPhoneController;
  late final TextEditingController _guestEmailController;
  late final TextEditingController _specialRequestController;
  late final TextEditingController _voucherCodeController;
  int? _selectedUserVoucherId;
  String? _appliedVoucherCode;

  int _currentStep = 0;
  static const int _paymentStep = 2;

  Timer? _availabilityTimer;
  static const Duration _availabilityRefreshInterval = Duration(seconds: 15);

  void _refreshAvailability() {
    if (!mounted || widget.draft.roomId <= 0) return;
    if (context.read<PaymentProvider>().isCheckingOut) return;
    Provider.of<BookingProvider?>(
      context,
      listen: false,
    )?.fetchRoomAvailability(widget.draft.roomId, forceRefresh: true);
  }

  @override
  void initState() {
    super.initState();
    _guestNameController = TextEditingController(
      text: widget.draft.guestName ?? '',
    );
    _guestPhoneController = TextEditingController(
      text: widget.draft.guestPhone ?? '',
    );
    _guestEmailController = TextEditingController(
      text: widget.draft.guestEmail ?? '',
    );
    _specialRequestController = TextEditingController(
      text: widget.draft.specialRequest ?? '',
    );
    _voucherCodeController = TextEditingController(
      text: widget.draft.voucherCode ?? '',
    );
    _selectedUserVoucherId = widget.draft.voucherKhachHangId;
    _appliedVoucherCode = widget.draft.voucherCode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PaymentProvider>().clearError();
      _populateContactFromProfile();
      if (Provider.of<BookingProvider?>(context, listen: false) != null) {
        _refreshAvailability();
        _availabilityTimer = Timer.periodic(
          _availabilityRefreshInterval,
          (_) => _refreshAvailability(),
        );
      }

      final auth = Provider.of<AuthProvider?>(context, listen: false);
      final profileProvider = Provider.of<ProfileProvider?>(
        context,
        listen: false,
      );
      if (auth?.isAuthenticated == true &&
          profileProvider != null &&
          profileProvider.profile == null &&
          !profileProvider.isLoading &&
          _guestPhoneController.text.trim().isEmpty) {
        profileProvider.fetchProfile().then((_) {
          // Chỉ tự điền khi khách còn ở Bước 1: sau đó dữ liệu đã được kiểm tra, không ghi đè ngầm.
          if (mounted && _currentStep == 0) {
            _populateContactFromProfile();
          }
        });
      }

      final voucherProvider = Provider.of<VoucherProvider?>(
        context,
        listen: false,
      );
      // Báo giá trong provider dùng chung có thể là của đơn trước: xóa trước khi lấy báo giá cho đơn này.
      voucherProvider?.clearPreview();
      if (voucherProvider != null &&
          hasAtLeastOneCalendarNight(
            widget.draft.checkIn,
            widget.draft.checkOut,
          )) {
        voucherProvider.loadGuestVouchers();
        voucherProvider.fetchDiscountPreview(
          widget.draft,
          voucherCode: _appliedVoucherCode,
          voucherKhachHangId: _selectedUserVoucherId,
        );
      }
    });
  }

  void _populateContactFromProfile() {
    final user = Provider.of<AuthProvider?>(context, listen: false)?.user;
    final profile = Provider.of<ProfileProvider?>(
      context,
      listen: false,
    )?.profile;
    final resolvedName = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : (user?.name.trim() ?? '');
    final resolvedPhone = profile?.phone?.trim() ?? '';
    final resolvedEmail = (profile?.email.trim().isNotEmpty ?? false)
        ? profile!.email.trim()
        : (user?.email.trim() ?? '');

    if (_guestNameController.text.trim().isEmpty && resolvedName.isNotEmpty) {
      _guestNameController.text = resolvedName;
    }
    if (_guestPhoneController.text.trim().isEmpty && resolvedPhone.isNotEmpty) {
      _guestPhoneController.text = resolvedPhone;
    }
    if (_guestEmailController.text.trim().isEmpty && resolvedEmail.isNotEmpty) {
      _guestEmailController.text = resolvedEmail;
    }
  }

  @override
  void dispose() {
    _availabilityTimer?.cancel();
    _guestNameController.dispose();
    _guestPhoneController.dispose();
    _guestEmailController.dispose();
    _specialRequestController.dispose();
    _voucherCodeController.dispose();
    super.dispose();
  }

  Future<void> _applyVoucher({String? code, int? userVoucherId}) async {
    final voucherProvider = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    );
    if (voucherProvider == null) return;
    FocusScope.of(context).unfocus();
    final normalizedCode = (code ?? _voucherCodeController.text)
        .trim()
        .toUpperCase();
    setState(() {
      _selectedUserVoucherId = userVoucherId;
      _appliedVoucherCode = normalizedCode.isEmpty ? null : normalizedCode;
      if (normalizedCode.isNotEmpty) {
        _voucherCodeController.text = normalizedCode;
      }
    });
    await voucherProvider.fetchDiscountPreview(
      widget.draft,
      voucherCode: userVoucherId == null ? _appliedVoucherCode : null,
      voucherKhachHangId: userVoucherId,
    );
  }

  Future<void> _clearVoucher() async {
    final voucherProvider = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    );
    setState(() {
      _selectedUserVoucherId = null;
      _appliedVoucherCode = null;
      _voucherCodeController.clear();
    });
    if (voucherProvider != null) {
      await voucherProvider.fetchDiscountPreview(widget.draft);
    }
  }

  Future<void> _openWalletPickerSheet(VoucherProvider voucherProvider) async {
    if (voucherProvider.myWallet.isEmpty) {
      await voucherProvider.loadGuestVouchers(forceRefresh: true);
    }
    if (!mounted) return;
    final available = voucherProvider.availableWalletVouchers;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Chọn Voucher từ ví của bạn', style: AppTypography.heading3),
              const SizedBox(height: AppSpacing.sm),
              if (available.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: Text(
                      'Bạn chưa có voucher khả dụng trong ví.',
                      style: AppTypography.caption,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: available.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (_, idx) {
                      final uv = available[idx];
                      final v = uv.voucher;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${v?.maVoucher ?? 'Voucher'} • ${v?.discountHeadline ?? ''}',
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        subtitle: Text(
                          '${v?.tenVoucher ?? ''} • Đơn tối thiểu ${formatVnd(v?.donToiThieu ?? 0)}',
                          style: AppTypography.caption,
                        ),
                        trailing: FilledButton(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _applyVoucher(
                              code: v?.maVoucher,
                              userVoucherId: uv.id,
                            );
                          },
                          child: const Text('Chọn'),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateBackToRoomDetail(BuildContext context) {
    final paymentProvider = context.read<PaymentProvider>();
    paymentProvider.clearError();
    try {
      context.read<BookingProvider>().clearBookingSelection();
    } on ProviderNotFoundException catch (_) {
      // Cho phép test màn xác nhận đặt phòng độc lập không cần BookingProvider.
    }
    final roomId = widget.draft.roomId;
    final targetRoute = roomId > 0 ? '/home/room/$roomId' : '/home';
    if (GoRouter.maybeOf(context) != null) {
      context.go(targetRoute);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showRoomUnavailableDialog(
    BuildContext context,
    String errorMsg,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Phòng không còn khả dụng'),
          content: Text(
            '$errorMsg\nVui lòng quay lại trang phòng để chọn lại ngày khác.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                _navigateBackToRoomDetail(this.context);
              },
              child: const Text('Về trang phòng'),
            ),
          ],
        );
      },
    );
  }

  void _showMinimumNightError(BuildContext context) {
    ScaffoldMessenger.of(context).showStaylySnackBar(
      'Ngày trả phòng phải sau ngày nhận phòng ít nhất 1 đêm.',
      type: StaylySnackBarType.error,
    );
  }

  void _goToPreviousStep() {
    if (_currentStep == 0) return;
    setState(() => _currentStep--);
  }

  void _goToNextStep(BuildContext context) {
    if (_currentStep == 0 && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_currentStep == 1 &&
        !hasAtLeastOneCalendarNight(
          widget.draft.checkIn,
          widget.draft.checkOut,
        )) {
      _showMinimumNightError(context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _currentStep = (_currentStep + 1).clamp(0, _paymentStep));
  }

  Future<void> _handleConfirmBooking(BuildContext context) async {
    final paymentProvider = context.read<PaymentProvider>();
    if (paymentProvider.isCheckingOut || paymentProvider.isProcessingAction) {
      return;
    }

    if (!hasAtLeastOneCalendarNight(
      widget.draft.checkIn,
      widget.draft.checkOut,
    )) {
      _showMinimumNightError(context);
      return;
    }

    // Form Bước 1 không còn trên cây ở bước này: kiểm tra trực tiếp giá trị controller, sai thì quay về Bước 1.
    if (validateBookingPhone(_guestPhoneController.text) != null ||
        validateBookingEmail(_guestEmailController.text) != null) {
      setState(() => _currentStep = 0);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _formKey.currentState?.validate(),
      );
      return;
    }

    final voucherPreview = Provider.of<VoucherProvider?>(
      context,
      listen: false,
    )?.preview;
    final useAppliedVoucher = voucherPreview?.voucherApplied == true;

    final effectiveDraft = widget.draft.copyWithContact(
      guestName: _guestNameController.text.trim(),
      guestPhone: normalizeVietnamPhone(_guestPhoneController.text),
      guestEmail: _guestEmailController.text.trim(),
      specialRequest: _specialRequestController.text.trim(),
      voucherCode: useAppliedVoucher
          ? (voucherPreview?.maVoucherSnapshot ?? _appliedVoucherCode)
          : null,
      voucherKhachHangId: useAppliedVoucher
          ? (voucherPreview?.voucherKhachHangId ?? _selectedUserVoucherId)
          : null,
      clearVoucher: !useAppliedVoucher,
    );

    final session = await paymentProvider.checkoutBooking(
      effectiveDraft,
      paymentMethod: paymentProvider.selectedMethod,
    );
    if (!context.mounted) return;

    if (session == null) {
      final errorMsg =
          paymentProvider.errorMessage ??
          'Không thể khởi tạo giao dịch thanh toán. Vui lòng thử lại.';
      final kind = classifyBookingPaymentError(
        errorMsg,
        statusCode: paymentProvider.lastErrorStatusCode,
      );
      ScaffoldMessenger.of(
        context,
      ).showStaylySnackBar(errorMsg, type: StaylySnackBarType.error);
      if (kind == BookingPaymentErrorKind.roomUnavailable ||
          kind == BookingPaymentErrorKind.expiredHold) {
        await _showRoomUnavailableDialog(context, errorMsg);
      }
      return;
    }

    try {
      context.read<BookingProvider>().markDatesAsBooked(
        widget.draft.checkIn,
        widget.draft.checkOut,
        clearSelection: true,
        blockType: BookingAvailabilityBlockType.holding,
        holdExpiresAt:
            session.booking.holdExpiresAt ?? session.payment?.expiredAt,
      );
    } on ProviderNotFoundException catch (_) {
      // Cho phép test màn xác nhận đặt phòng độc lập không cần BookingProvider.
    }

    context.pushReplacement(
      '/home/bookings/${session.booking.id}/payment',
      extra: PaymentRouteArgs(session: session, draft: effectiveDraft),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final paymentProvider = context.watch<PaymentProvider>();
    final isSubmitting = paymentProvider.isCheckingOut;

    final isPaymentStep = _currentStep == _paymentStep;

    final bookingProvider = Provider.of<BookingProvider?>(context);
    final availability = bookingProvider?.draftAvailability(draft);
    // Đêm đã chọn đang bị giữ/đặt thì không cho đi tiếp. Riêng Bước 3, "đang giữ chỗ" có thể là
    // đơn của chính khách vừa tạo khi mạng chậm: để Backend quyết định (trả lại đơn đó – M3).
    final isDateBlocked =
        availability != null &&
        (availability.status == StayNightStatus.booked ||
            (availability.status == StayNightStatus.holding && !isPaymentStep));
    final canGoForward = !isSubmitting && !isDateBlocked;
    // M4: chờ báo giá voucher mới nhất về rồi mới cho thanh toán, tránh gửi giá/voucher cũ.
    final isPreviewLoading =
        Provider.of<VoucherProvider?>(context)?.isLoadingPreview ?? false;

    // Chỉ dùng hạng phòng của Provider khi đúng phòng + hạng của draft (tránh hiện nhầm hạng khác).
    final selectedRoomType = bookingProvider?.selectedRoomType;
    final draftRoomType =
        selectedRoomType != null &&
            bookingProvider?.currentRoomId == draft.roomId &&
            selectedRoomType.id == draft.roomTypeId
        ? selectedRoomType
        : null;
    final roomStayStep = <Widget>[
      BookingInfoStep(draft: draft, roomType: draftRoomType),
      const SizedBox(height: AppSpacing.md),
      BookingStayStep(
        draft: draft,
        specialRequestController: _specialRequestController,
        enabled: !isSubmitting,
        onEdit: () => context.pop(),
      ),
    ];

    final showAvailableChip =
        availability != null &&
        availability.status == StayNightStatus.available &&
        bookingProvider?.availabilityErrorMessage == null;

    final pricePaymentStep = <Widget>[
      BookingPricePaymentStep(
        draft: draft,
        voucherCodeController: _voucherCodeController,
        onApplyVoucher: () => _applyVoucher(),
        onClearVoucher: _clearVoucher,
        onOpenWallet: () {
          final voucherProvider = Provider.of<VoucherProvider?>(
            context,
            listen: false,
          );
          if (voucherProvider != null) _openWalletPickerSheet(voucherProvider);
        },
        onBackToRoom: () => _navigateBackToRoomDetail(context),
      ),
    ];

    return PopScope(
      canPop: !isSubmitting && _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isSubmitting) return;
        _goToPreviousStep();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: StaylyAppBar(
          title: 'Xác nhận đặt phòng',
          leading: IconButton(
            tooltip: _currentStep == 0
                ? 'Quay lại chỉnh sửa'
                : 'Quay lại bước trước',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: isSubmitting
                ? null
                : () => _currentStep == 0 ? context.pop() : _goToPreviousStep(),
          ),
        ),
        body: Column(
          children: [
            BookingStepIndicator(
              currentStep: _currentStep + 1,
              trailing: showAvailableChip
                  ? _AvailableChip(
                      isChecking: bookingProvider!.isLoadingAvailability,
                    )
                  : null,
            ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey('booking_step_$_currentStep'),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (availability != null && !showAvailableChip) ...[
                      _StayAvailabilityCard(
                        availability: availability,
                        isChecking: bookingProvider!.isLoadingAvailability,
                        errorMessage: bookingProvider.availabilityErrorMessage,
                        onChooseOtherDates: isSubmitting
                            ? null
                            : () => context.pop(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    ...switch (_currentStep) {
                      0 => [
                        BookingCustomerStep(
                          formKey: _formKey,
                          nameController: _guestNameController,
                          phoneController: _guestPhoneController,
                          emailController: _guestEmailController,
                          enabled: !isSubmitting,
                        ),
                      ],
                      1 => roomStayStep,
                      _ => pricePaymentStep,
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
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
              child: Row(
                children: [
                  OutlinedButton(
                    onPressed: isSubmitting
                        ? null
                        : () => _currentStep == 0
                              ? context.pop()
                              : _goToPreviousStep(),
                    child: const Text('Quay lại'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: isPaymentStep
                        ? FilledButton.icon(
                            onPressed: canGoForward && !isPreviewLoading
                                ? () => _handleConfirmBooking(context)
                                : null,
                            icon: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.payments_outlined),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isSubmitting
                                    ? 'Đang tạo giao dịch...'
                                    : 'Tiếp tục thanh toán',
                              ),
                            ),
                          )
                        : FilledButton.icon(
                            onPressed: canGoForward
                                ? () => _goToNextStep(context)
                                : null,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: const Text('Tiếp tục'),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvailableChip extends StatelessWidget {
  const _AvailableChip({required this.isChecking});

  final bool isChecking;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ngày bạn chọn còn trống',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: AppColors.successTint,
          borderRadius: AppRadius.pillAll,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isChecking)
              const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppColors.success,
                ),
              )
            else
              const Icon(
                Icons.check_circle_rounded,
                size: 12,
                color: AppColors.success,
              ),
            const SizedBox(width: 4),
            Text(
              'Còn trống',
              style: AppTypography.caption.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StayAvailabilityCard extends StatelessWidget {
  const _StayAvailabilityCard({
    required this.availability,
    required this.isChecking,
    required this.errorMessage,
    required this.onChooseOtherDates,
  });

  final ({
    StayNightStatus status,
    DateTime? holdUntil,
    List<({DateTime night, StayNightStatus status})> nights,
  })
  availability;
  final bool isChecking;
  final String? errorMessage;
  final VoidCallback? onChooseOtherDates;

  static const Color _holdingText = Color(0xFF9A5B00);

  static (Color background, Color foreground, String label) _style(
    StayNightStatus status,
  ) => switch (status) {
    StayNightStatus.available => (
      AppColors.successTint,
      AppColors.success,
      'Còn trống',
    ),
    StayNightStatus.holding => (
      AppColors.warningTint,
      _holdingText,
      'Đang giữ chỗ',
    ),
    StayNightStatus.booked => (
      AppColors.primaryTint,
      AppColors.primary,
      'Đã đặt',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final status = availability.status;
    final (background, foreground, _) = _style(status);
    if (status == StayNightStatus.available) {
      return _compactAvailable(background, foreground);
    }
    final holdUntil = availability.holdUntil;
    final (IconData icon, String title, String detail) = switch (status) {
      StayNightStatus.available => (
        Icons.event_available_rounded,
        'Ngày bạn chọn đang trống',
        'Lịch được kiểm tra lại liên tục cho tới khi bạn thanh toán.',
      ),
      StayNightStatus.holding => (
        Icons.hourglass_top_rounded,
        'Có khách khác đang giữ chỗ',
        'Các đêm màu vàng đang chờ người khác thanh toán'
            '${holdUntil != null ? ' (tới ${formatViTime(holdUntil.toLocal())})' : ''}. '
            'Nếu họ không thanh toán, lịch sẽ tự mở lại; hoặc bạn chọn ngày khác.',
      ),
      StayNightStatus.booked => (
        Icons.event_busy_rounded,
        'Ngày bạn chọn đã có khách đặt',
        'Vui lòng chọn ngày khác hoặc hạng phòng khác.',
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.cardTitle.copyWith(color: foreground),
                ),
              ),
              if (isChecking)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                    semanticsLabel: 'Đang kiểm tra lịch',
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(detail, style: AppTypography.caption),
          if (availability.nights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              children: [
                for (final night in availability.nights)
                  _nightChip(night.night, night.status),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            children: [for (final s in StayNightStatus.values) _legendItem(s)],
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Chưa kiểm tra lại được lịch: $errorMessage',
              style: AppTypography.caption.copyWith(color: AppColors.error),
            ),
          ],
          if (status != StayNightStatus.available)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onChooseOtherDates,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('Chọn ngày khác'),
              ),
            ),
        ],
      ),
    );
  }

  static String _ddMM(DateTime day) =>
      '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';

  Widget _compactAvailable(Color background, Color foreground) {
    final nights = availability.nights;
    final summary = nights.isEmpty
        ? 'Ngày bạn chọn còn trống'
        : () {
            final last = nights.last.night;
            final checkOutDay = DateTime(last.year, last.month, last.day + 1);
            return 'Còn trống · ${_ddMM(nights.first.night)} – '
                '${_ddMM(checkOutDay)} · ${nights.length} đêm';
          }();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_available_rounded, size: 18, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  summary,
                  style: AppTypography.body.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isChecking)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                    semanticsLabel: 'Đang kiểm tra lịch',
                  ),
                ),
            ],
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Chưa kiểm tra lại được lịch: $errorMessage',
              style: AppTypography.caption.copyWith(color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _nightChip(DateTime night, StayNightStatus status) {
    final (background, foreground, label) = _style(status);
    final dayLabel = _ddMM(night);
    return Semantics(
      label: 'Đêm $dayLabel: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: status == StayNightStatus.available
              ? AppColors.surface
              : background,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: foreground.withValues(alpha: 0.5)),
        ),
        child: Text(
          dayLabel,
          style: AppTypography.caption.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _legendItem(StayNightStatus status) {
    final (_, foreground, label) = _style(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: foreground, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
