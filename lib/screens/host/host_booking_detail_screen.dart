import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/host/host_booking_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:app_stayly/widgets/host/host_guest_avatar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:app_stayly/widgets/host/host_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class HostBookingDetailScreen extends StatefulWidget {
  const HostBookingDetailScreen({
    super.key,
    required this.bookingId,
    this.nowOverride,
  });

  final int bookingId;

  /// "Bây giờ" để tính nút nhận/trả/hủy; null = ngày thật (test truyền ngày cố định).
  final DateTime? nowOverride;

  @override
  State<HostBookingDetailScreen> createState() =>
      _HostBookingDetailScreenState();
}

class _HostBookingDetailScreenState extends State<HostBookingDetailScreen> {
  String? _activeAction;

  @override
  void initState() {
    super.initState();
    _scheduleFetchDetail();
  }

  @override
  void didUpdateWidget(covariant HostBookingDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookingId != widget.bookingId) {
      _scheduleFetchDetail();
    }
  }

  void _scheduleFetchDetail() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<HostBookingProvider?>(
        context,
        listen: false,
      )?.fetchBookingDetail(widget.bookingId);
    });
  }

  String _paymentStatusLabel(String status) {
    switch (status.trim().toUpperCase()) {
      case 'PAID':
        return 'Đã thanh toán';
      case 'PENDING':
        return 'Đang chờ thanh toán';
      case 'FAILED':
        return 'Thất bại';
      case 'CANCELLED':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  Future<void> _confirmLifecycleAction({
    required HostBookingModel booking,
    required String actionType,
  }) async {
    late final String title;
    late final String message;
    late final String confirmLabel;
    late final Color buttonColor;
    late final String successMessage;

    switch (actionType) {
      case 'check_in':
        title = 'Xác nhận nhận phòng';
        message = 'Xác nhận khách đã đến nhận phòng cho đơn #${booking.id}?';
        confirmLabel = 'Đã nhận phòng';
        buttonColor = HostColors.success;
        successMessage = 'Đã xác nhận khách nhận phòng thành công.';
        break;
      case 'check_out':
        title = 'Xác nhận trả phòng';
        message =
            'Xác nhận khách đã trả phòng và hoàn thành đơn #${booking.id}?';
        confirmLabel = 'Hoàn thành đơn';
        buttonColor = HostColors.success;
        successMessage = 'Đã xác nhận khách trả phòng thành công.';
        break;
      case 'complete_overdue':
        title = 'Xác nhận hoàn thành đơn';
        message =
            'Đơn #${booking.id} đã quá giờ trả phòng và chưa ghi nhận nhận phòng. Xác nhận khách đã lưu trú bình thường để chuyển đơn sang Hoàn thành và mở quyền đánh giá?';
        confirmLabel = 'Xác nhận hoàn thành';
        buttonColor = HostColors.success;
        successMessage = 'Đã xác nhận hoàn thành đơn đặt phòng.';
        break;
      case 'no_show':
      default:
        title = 'Ghi nhận khách không đến';
        message =
            'Xác nhận đánh dấu khách không đến nhận phòng cho đơn #${booking.id}?';
        confirmLabel = 'Khách không đến';
        buttonColor = HostColors.danger;
        successMessage = 'Đã ghi nhận khách không đến nhận phòng.';
        break;
    }

    final result = await StaylyConfirmDialog.show(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      confirmColor: buttonColor,
    );

    if (result?.confirmed != true || !mounted) return;

    final provider = context.read<HostBookingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _activeAction = actionType);
    bool success = false;
    try {
      if (actionType == 'check_in') {
        success = await provider.checkInBooking(booking.id);
      } else if (actionType == 'check_out' ||
          actionType == 'complete_overdue') {
        success = await provider.checkOutBooking(booking.id);
      } else {
        success = await provider.markNoShowBooking(booking.id);
      }
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }

    if (!mounted) return;
    messenger.showStaylySnackBar(
      success
          ? successMessage
          : (provider.actionErrorMessage ?? 'Không thể xử lý yêu cầu.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _confirmAction({
    required HostBookingModel booking,
    required bool isConfirmAction,
  }) async {
    final guestLabel = booking.guest?.name.trim() ?? '';
    String? reason;
    final bool ok;
    if (isConfirmAction) {
      final message = guestLabel.isNotEmpty
          ? 'Xác nhận đơn đặt phòng cho khách $guestLabel?'
          : 'Xác nhận đơn đặt phòng này?';
      final result = await StaylyConfirmDialog.show(
        context,
        title: 'Xác nhận đơn đặt',
        message: message,
        confirmColor: HostColors.success,
      );
      ok = result?.confirmed == true;
    } else {
      final result = await StaylyConfirmDialog.show(
        context,
        title: 'Hủy đơn đặt',
        message: booking.hasPaidPayment
            ? 'Khách đã thanh toán. Hủy đơn sẽ hoàn 100% số tiền cho khách.'
            : 'Bạn có chắc muốn hủy đơn đặt phòng này?',
        confirmLabel: 'Hủy đơn đặt',
        isDestructive: true,
        showReasonField: true,
        requireReason: booking.hasPaidPayment,
        reasonLabel: 'Lý do hủy',
      );
      ok = result?.confirmed == true;
      reason = result?.reason;
    }

    if (!ok || !mounted) return;

    final provider = context.read<HostBookingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _activeAction = isConfirmAction ? 'confirm' : 'cancel');
    bool success = false;
    try {
      success = isConfirmAction
          ? await provider.confirmBooking(booking.id)
          : await provider.cancelBooking(booking.id, reason: reason);
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }

    if (!mounted) return;

    messenger.showStaylySnackBar(
      success
          ? (isConfirmAction
                ? 'Đã xác nhận đơn đặt phòng thành công.'
                : 'Đã hủy đơn đặt phòng thành công.')
          : (provider.actionErrorMessage ?? 'Không thể xử lý yêu cầu.'),
      type: success ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<HostBookingProvider?>(context);
    final booking = provider?.selectedBooking?.id == widget.bookingId
        ? provider?.selectedBooking
        : _findInLoadedLists(provider);

    return Scaffold(
      backgroundColor: HostColors.canvas,
      appBar: const StaylyAppBar(title: 'Chi tiết đặt phòng'),
      body: provider == null
          ? const SizedBox.shrink()
          : _buildBody(provider, booking),
      bottomNavigationBar: provider == null || booking == null
          ? null
          : _buildActionBar(provider, booking),
    );
  }

  HostBookingModel? _findInLoadedLists(HostBookingProvider? provider) {
    if (provider == null) return null;
    for (final item in provider.bookings) {
      if (item.id == widget.bookingId) return item;
    }
    for (final item in provider.calendarBookings) {
      if (item.id == widget.bookingId) return item;
    }
    return null;
  }

  Widget _buildBody(HostBookingProvider provider, HostBookingModel? booking) {
    if (provider.isLoadingDetail && booking == null) {
      return const Center(
        child: CircularProgressIndicator(color: HostColors.brand),
      );
    }

    if (provider.detailErrorMessage != null && booking == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 42,
                color: HostColors.danger,
              ),
              const SizedBox(height: 10),
              Text(
                provider.detailErrorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => provider.fetchBookingDetail(widget.bookingId),
                style: FilledButton.styleFrom(
                  backgroundColor: HostColors.brand,
                ),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (booking == null) return const SizedBox.shrink();

    final now = widget.nowOverride ?? DateTime.now();
    final awaitingPayment = booking.isPending && !booking.hasPaidPayment;
    final isPastCheckOut = booking.isPastCheckOut(now);
    final isBeforeCheckInDate = booking.isBeforeCheckInDate(now);
    final guestName = booking.bookerName?.trim().isNotEmpty == true
        ? booking.bookerName!
        : (booking.guest?.name.trim().isNotEmpty == true
              ? booking.guest!.name
              : 'Khách đặt phòng');

    return RefreshIndicator(
      color: HostColors.brand,
      onRefresh: () => provider.fetchBookingDetail(widget.bookingId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _card(
            title: 'Trạng thái & Thời gian',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HostStatusChip.booking(booking),
                  HostStatusChip.payment(isPaid: booking.hasPaidPayment),
                ],
              ),
              const SizedBox(height: 12),
              _infoRow('Phòng', booking.room?.tenPhong ?? 'Phòng lưu trú'),
              if (booking.roomTypeSummaryText != null)
                _infoRow('Hạng phòng', booking.roomTypeSummaryText!),
              if (booking.createdAt != null)
                _infoRow(
                  'Ngày giờ đặt đơn',
                  formatViDateTime(booking.createdAt!),
                ),
              _infoRow('Nhận phòng', formatViDateTime(booking.checkIn)),
              _infoRow('Trả phòng', formatViDateTime(booking.checkOut)),
              if (booking.actualCheckIn != null)
                _infoRow(
                  'Nhận phòng thực tế',
                  formatViDateTime(booking.actualCheckIn!),
                ),
              if (booking.actualCheckOut != null)
                _infoRow(
                  'Trả phòng thực tế',
                  formatViDateTime(booking.actualCheckOut!),
                ),
              _infoRow('Số đêm tính giá', '${booking.nights} đêm'),
              _infoRow('Thành phần khách', booking.guestSummaryText),
              if (booking.specialRequest != null)
                _infoRow('Yêu cầu đặc biệt', booking.specialRequest!),
              if (booking.cancelledAt != null)
                _infoRow(
                  'Thời gian hủy',
                  formatViDateTime(booking.cancelledAt!),
                ),
              if (booking.cancelReason != null)
                _infoRow('Lý do hủy', booking.cancelReason!),
            ],
          ),
          const SizedBox(height: 14),
          _card(
            title: 'Thông tin khách đặt',
            children: [
              Row(
                children: [
                  HostGuestAvatar(
                    name: guestName,
                    avatarUrl: booking.guest?.avatar,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guestName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: HostColors.inkPrimary,
                          ),
                        ),
                        if (booking.guest?.email.isNotEmpty == true)
                          Text(
                            booking.guest!.email,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: HostColors.inkSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if ((booking.bookerPhone ?? booking.guest?.phone)?.isNotEmpty ==
                  true) ...[
                const SizedBox(height: 10),
                _phoneRow(booking.bookerPhone ?? booking.guest!.phone!),
              ],
              if ((booking.bookerEmail ?? '').isNotEmpty &&
                  booking.bookerEmail != booking.guest?.email) ...[
                const SizedBox(height: 4),
                _infoRow('Email liên hệ', booking.bookerEmail!),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _card(
            title: 'Thông tin thanh toán (${booking.payments.length})',
            children: [
              if (booking.roomSubtotal != null && booking.roomSubtotal! > 0)
                _infoRow('Tiền phòng', formatVnd(booking.roomSubtotal!)),
              if (booking.childSurcharge > 0)
                _infoRow('Phụ thu trẻ em', formatVnd(booking.childSurcharge)),
              if (booking.petSurcharge > 0)
                _infoRow('Phụ thu thú cưng', formatVnd(booking.petSurcharge)),
              if (booking.displayAmount > 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tổng tiền (${booking.amountLabel})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          color: HostColors.inkSecondary,
                        ),
                      ),
                    ),
                    Text(
                      formatVnd(booking.displayAmount),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: booking.hasPaidPayment
                            ? HostColors.success
                            : HostColors.inkPrimary,
                      ),
                    ),
                  ],
                ),
                if (booking.payments.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: HostColors.border),
                  const SizedBox(height: 8),
                ] else
                  const SizedBox(height: 8),
              ],
              if (booking.payments.isEmpty)
                Text(
                  booking.status.toLowerCase().trim() == 'confirmed'
                      ? 'Đã xác nhận (đơn dữ liệu lịch sử).'
                      : 'Chưa có giao dịch thanh toán nào.',
                  style: const TextStyle(
                    color: HostColors.inkSecondary,
                    fontSize: 13.5,
                  ),
                )
              else
                for (var i = 0; i < booking.payments.length; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${booking.payments[i].methodLabel} • ${_paymentStatusLabel(booking.payments[i].trangThai)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      Text(
                        formatVnd(booking.payments[i].soTien),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: HostColors.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (i < booking.payments.length - 1) ...[
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: HostColors.border),
                    const SizedBox(height: 8),
                  ],
                ],
            ],
          ),
          if (awaitingPayment) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: HostColors.brandTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.hourglass_top_rounded,
                    size: 18,
                    color: HostColors.brand,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đơn đang chờ khách hoàn tất thanh toán — hệ thống sẽ tự động xác nhận ngay khi giao dịch thành công.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HostColors.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (booking.refund != null) ...[
            const SizedBox(height: 14),
            _card(
              title: 'Thông tin hoàn tiền',
              children: [
                _infoRow('Trạng thái', booking.refund!.statusLabel),
                _infoRow('Tỷ lệ hoàn', '${booking.refund!.tyLeHoan}%'),
                _infoRow('Số tiền gốc', formatVnd(booking.refund!.soTienGoc)),
                _infoRow('Số tiền hoàn', formatVnd(booking.refund!.soTienHoan)),
                if (booking.refund!.lyDo != null)
                  _infoRow('Lý do', booking.refund!.lyDo!),
                if (booking.refund!.processedAt != null)
                  _infoRow(
                    'Thời gian xử lý',
                    formatViDateTime(booking.refund!.processedAt!),
                  ),
              ],
            ),
          ],
          if (booking.isConfirmed && isBeforeCheckInDate) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: HostColors.brandTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    size: 18,
                    color: HostColors.brand,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chưa đến ngày nhận phòng — nút Nhận phòng sẽ mở kể từ ngày nhận phòng và nút Không đến sẽ mở sau giờ nhận phòng.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HostColors.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (booking.isConfirmed && isPastCheckOut) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: HostColors.warningTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: HostColors.warning,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đơn đã quá giờ trả phòng nhưng chưa xác nhận nhận phòng. Nếu khách đã lưu trú bình thường, hãy bấm Xác nhận hoàn thành để mở quyền đánh giá; nếu khách không tới, hãy chọn Không đến (hệ thống sẽ tự động hoàn thành sau 24 giờ kể từ giờ trả phòng).',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HostColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (booking.isCheckedIn && isPastCheckOut) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: HostColors.warningTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: HostColors.warning,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đơn đã quá giờ trả phòng dự kiến. Vui lòng bấm Trả phòng để hoàn tất đơn (hệ thống sẽ tự động hoàn thành sau 24 giờ).',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HostColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _buildActionBar(
    HostBookingProvider provider,
    HostBookingModel booking,
  ) {
    final now = widget.nowOverride ?? DateTime.now();
    final isMutating =
        provider.mutatingBookingId == booking.id || _activeAction != null;
    final canConfirm =
        booking.isPending &&
        booking.hasPaidPayment &&
        booking.checkOut.isAfter(now);
    // Khớp Backend: hủy được đơn pending/confirmed chưa kết thúc; đơn đã thanh toán được hoàn 100%.
    final canCancel =
        (booking.isPending || booking.isConfirmed) &&
        booking.checkOut.isAfter(now);
    final isPastCheckOut = booking.isPastCheckOut(now);
    final showCheckInButton = booking.isConfirmed && !isPastCheckOut;
    final canTapCheckIn = booking.canCheckInNow(now);
    final showCompleteOverdueButton = booking.canCompleteOverdueConfirmed(now);
    final canCheckOut = booking.isCheckedIn;
    final showNoShowButton =
        booking.isConfirmed &&
        (!isPastCheckOut || booking.canMarkNoShowNow(now));
    final canTapNoShow = booking.canMarkNoShowNow(now);
    final hasLifecycle =
        showCheckInButton ||
        showCompleteOverdueButton ||
        canCheckOut ||
        showNoShowButton;
    if (!hasLifecycle && !canConfirm && !canCancel) return null;

    return StaylyStickyActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showCheckInButton ||
              showCompleteOverdueButton ||
              canCheckOut ||
              showNoShowButton) ...[
            Row(
              children: [
                if (showNoShowButton)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: (isMutating || !canTapNoShow)
                          ? null
                          : () => _confirmLifecycleAction(
                              booking: booking,
                              actionType: 'no_show',
                            ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HostColors.danger,
                        side: BorderSide(
                          color: (isMutating || !canTapNoShow)
                              ? HostColors.border
                              : HostColors.danger,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'no_show'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: HostColors.danger,
                              ),
                            )
                          : const Icon(Icons.person_off_outlined, size: 18),
                      label: const Text(
                        'Không đến',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (showNoShowButton &&
                    (showCheckInButton || showCompleteOverdueButton))
                  const SizedBox(width: 10),
                if (showCheckInButton)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: (isMutating || !canTapCheckIn)
                          ? null
                          : () => _confirmLifecycleAction(
                              booking: booking,
                              actionType: 'check_in',
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: HostColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'check_in'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login_rounded, size: 18),
                      label: const Text(
                        'Nhận phòng',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (showCompleteOverdueButton)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isMutating
                          ? null
                          : () => _confirmLifecycleAction(
                              booking: booking,
                              actionType: 'complete_overdue',
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: HostColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'complete_overdue'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Xác nhận hoàn thành',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                if (canCheckOut)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isMutating
                          ? null
                          : () => _confirmLifecycleAction(
                              booking: booking,
                              actionType: 'check_out',
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: HostColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'check_out'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.logout_rounded, size: 18),
                      label: const Text(
                        'Trả phòng',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (canConfirm || canCancel) ...[
            if (hasLifecycle) const SizedBox(height: 10),
            Row(
              children: [
                if (canCancel)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isMutating
                          ? null
                          : () => _confirmAction(
                              booking: booking,
                              isConfirmAction: false,
                            ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HostColors.danger,
                        side: const BorderSide(color: HostColors.danger),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'cancel'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: HostColors.danger,
                              ),
                            )
                          : const Icon(Icons.close_rounded, size: 18),
                      label: const Text(
                        'Hủy đơn đặt',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (canCancel && canConfirm) const SizedBox(width: 10),
                if (canConfirm)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: isMutating
                          ? null
                          : () => _confirmAction(
                              booking: booking,
                              isConfirmAction: true,
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: HostColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isMutating && _activeAction == 'confirm'
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text(
                        'Xác nhận',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _card({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HostColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HostColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: HostColors.inkPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _phoneRow(String phone) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 112,
            child: Text(
              'Số điện thoại',
              style: TextStyle(fontSize: 13, color: HostColors.inkSecondary),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Gọi khách $phone',
              child: InkWell(
                onTap: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                child: Row(
                  children: [
                    const Icon(
                      Icons.call_rounded,
                      size: 16,
                      color: HostColors.brand,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        phone,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: HostColors.brand,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: HostColors.inkSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: HostColors.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
