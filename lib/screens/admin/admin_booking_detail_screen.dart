import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/host/host_booking_model.dart';
import 'package:app_stayly/providers/admin/admin_transactions_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_detail_section.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:app_stayly/widgets/host/host_status_chip.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminBookingDetailScreen extends StatefulWidget {
  const AdminBookingDetailScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  State<AdminBookingDetailScreen> createState() =>
      _AdminBookingDetailScreenState();
}

class _AdminBookingDetailScreenState extends State<AdminBookingDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<AdminTransactionsProvider?>(
        context,
        listen: false,
      )?.loadBookingDetail(widget.bookingId);
    });
  }

  Future<void> _confirmBooking(
    AdminTransactionsProvider provider,
    HostBookingModel booking,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Xác nhận đơn #${booking.id}',
      message: 'Đơn đặt phòng sẽ được chuyển sang trạng thái Đã xác nhận.',
      confirmLabel: 'Xác nhận đơn',
    );
    if (confirm?.confirmed != true || !mounted) return;

    final res = await provider.confirmBooking(booking.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  Future<void> _cancelBooking(
    AdminTransactionsProvider provider,
    HostBookingModel booking,
  ) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Hủy đơn đặt #${booking.id}',
      message: booking.hasPaidPayment
          ? 'Khách đã thanh toán. Hủy đơn sẽ hoàn 100% số tiền cho khách và mở lại lịch phòng.'
          : 'Thao tác này hủy đơn đặt phòng và hoàn trả khoảng trống lịch đặt phòng. Tiếp tục?',
      confirmLabel: 'Hủy đơn',
      isDestructive: true,
      showReasonField: true,
      requireReason: booking.hasPaidPayment,
      reasonLabel: 'Lý do hủy',
    );
    if (confirm?.confirmed != true || !mounted) return;

    final res = await provider.cancelBooking(
      booking.id,
      reason: confirm!.reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminTransactionsProvider?>(context);
    final booking = provider?.selectedBooking;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(title: 'Đơn đặt phòng #${widget.bookingId}'),
      bottomNavigationBar: _buildActionBar(),
      body: provider == null
          ? const StaylyLoadingView(message: 'Đang tải thông tin đơn đặt...')
          : provider.isUnauthorized
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : provider.isLoadingBookingDetail
          ? const StaylyLoadingView(message: 'Đang tải chi tiết đơn...')
          : booking == null || booking.id != widget.bookingId
          ? StaylyErrorView(
              message:
                  provider.bookingsError ?? 'Không thể tải chi tiết đơn đặt.',
              onRetry: () => provider.loadBookingDetail(widget.bookingId),
            )
          : AdminResponsiveContainer(
              maxWidth: AppBreakpoints.maxFormWidth + 180,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _BookingInfoSection(booking: booking),
                  const SizedBox(height: AppSpacing.md),
                  _GuestStaySection(booking: booking),
                  if (booking.refund != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _RefundSection(booking: booking),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _PaymentsSection(booking: booking),
                ],
              ),
            ),
    );
  }

  Widget? _buildActionBar() {
    final provider = Provider.of<AdminTransactionsProvider?>(context);
    final booking = provider?.selectedBooking;
    if (provider == null ||
        provider.isUnauthorized ||
        provider.isLoadingBookingDetail ||
        booking == null ||
        booking.id != widget.bookingId) {
      return null;
    }
    final canCancel =
        (booking.isPending || booking.isConfirmed) &&
        booking.checkOut.isAfter(DateTime.now());
    if (!canCancel) return null;
    return StaylyStickyActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (booking.isPending &&
              booking.hasPaidPayment &&
              booking.checkOut.isAfter(DateTime.now())) ...[
            StaylyPrimaryButton(
              label: 'Xác nhận đơn đặt',
              icon: Icons.check_circle_outline_rounded,
              isLoading: provider.isSubmitting,
              onPressed: () => _confirmBooking(provider, booking),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if ((booking.isPending || booking.isConfirmed) &&
              booking.checkOut.isAfter(DateTime.now()))
            StaylySecondaryButton(
              label: 'Hủy đơn đặt phòng',
              icon: Icons.cancel_outlined,
              foregroundColor: AppColors.error,
              borderColor: AppColors.error,
              isLoading: provider.isSubmitting,
              onPressed: () => _cancelBooking(provider, booking),
            ),
        ],
      ),
    );
  }
}

class _BookingInfoSection extends StatelessWidget {
  const _BookingInfoSection({required this.booking});

  final HostBookingModel booking;

  @override
  Widget build(BuildContext context) {
    return StaylyDetailSection(
      title: 'Thông tin đặt phòng',
      trailing: HostStatusChip.booking(booking),
      children: [
        StaylyDetailRow(
          label: 'Mã đơn',
          value: '#${booking.id}',
          copyable: true,
        ),
        if (booking.createdAt != null)
          StaylyDetailRow(
            label: 'Thời điểm đặt',
            value: formatViDateTime(booking.createdAt!),
          ),
        StaylyDetailRow(
          label: 'Nhận phòng',
          value: formatViDateTime(booking.checkIn),
        ),
        StaylyDetailRow(
          label: 'Trả phòng',
          value: formatViDateTime(booking.checkOut),
        ),
        if (booking.holdExpiresAt != null &&
            (booking.isPending || booking.isExpired))
          StaylyDetailRow(
            label: 'Hạn giữ chỗ',
            value: formatViDateTime(booking.holdExpiresAt!),
          ),
        if (booking.actualCheckIn != null)
          StaylyDetailRow(
            label: 'Nhận phòng thực tế',
            value: formatViDateTime(booking.actualCheckIn!),
          ),
        if (booking.actualCheckOut != null)
          StaylyDetailRow(
            label: 'Trả phòng thực tế',
            value: formatViDateTime(booking.actualCheckOut!),
          ),
        if (booking.cancelledAt != null)
          StaylyDetailRow(
            label: 'Thời gian hủy',
            value: formatViDateTime(booking.cancelledAt!),
          ),
        if (booking.cancelReason != null)
          StaylyDetailRow(label: 'Lý do hủy', value: booking.cancelReason!),
        StaylyDetailRow(label: 'Thời lượng', value: '${booking.nights} đêm'),
        StaylyDetailRow(
          label: 'Số lượng khách',
          value: booking.guestSummaryText,
        ),
        if (booking.unitPrice != null && booking.unitPrice! > 0)
          StaylyDetailRow(
            label: 'Đơn giá',
            value: '${formatVnd(booking.unitPrice!)}/đêm',
          ),
        if (booking.roomSubtotal != null && booking.roomSubtotal! > 0)
          StaylyDetailRow(
            label: 'Tiền phòng',
            value: formatVnd(booking.roomSubtotal!),
          ),
        if (booking.childSurcharge > 0)
          StaylyDetailRow(
            label: 'Phụ thu trẻ em',
            value: formatVnd(booking.childSurcharge),
          ),
        if (booking.petSurcharge > 0)
          StaylyDetailRow(
            label: 'Phụ thu thú cưng',
            value: formatVnd(booking.petSurcharge),
          ),
        if (booking.totalDiscountAmount > 0 &&
            booking.subtotalBeforeDiscount != null &&
            booking.subtotalBeforeDiscount! > 0)
          StaylyDetailRow(
            label: 'Tạm tính trước giảm',
            value: formatVnd(booking.subtotalBeforeDiscount!),
          ),
        if (booking.vipDiscountAmount > 0)
          StaylyDetailRow(
            label:
                'Ưu đãi VIP (${booking.vipTierName ?? 'VIP'} -${booking.vipDiscountPercent.toStringAsFixed(0)}%)',
            value: '-${formatVnd(booking.vipDiscountAmount)}',
            valueColor: AppColors.success,
          ),
        if (booking.voucherDiscountAmount > 0)
          StaylyDetailRow(
            label: 'Mã giảm giá (${booking.voucherCodeSnapshot ?? 'Voucher'})',
            value: '-${formatVnd(booking.voucherDiscountAmount)}',
            valueColor: AppColors.success,
          ),
        if (booking.specialRequest != null)
          StaylyDetailRow(
            label: 'Yêu cầu đặc biệt',
            value: booking.specialRequest!,
          ),
        StaylyDetailRow(
          label: booking.amountLabel,
          value: formatVnd(booking.displayAmount),
          valueColor: AppColors.primary,
        ),
      ],
    );
  }
}

class _GuestStaySection extends StatelessWidget {
  const _GuestStaySection({required this.booking});

  final HostBookingModel booking;

  @override
  Widget build(BuildContext context) {
    return StaylyDetailSection(
      title: 'Khách hàng & Lưu trú',
      children: [
        StaylyDetailRow(
          label: 'Khách đặt',
          value:
              booking.bookerName ??
              booking.guest?.name ??
              'Khách #${booking.guestId}',
        ),
        if ((booking.bookerEmail ?? booking.guest?.email ?? '').isNotEmpty)
          StaylyDetailRow(
            label: 'Email',
            value: (booking.bookerEmail ?? booking.guest!.email),
            copyable: true,
          ),
        if ((booking.bookerPhone ?? booking.guest?.phone ?? '').isNotEmpty)
          StaylyDetailRow(
            label: 'Điện thoại',
            value: (booking.bookerPhone ?? booking.guest!.phone!),
            copyable: true,
          ),
        StaylyDetailRow(
          label: 'Phòng',
          value: booking.room?.tenPhong ?? 'Phòng #${booking.roomId}',
        ),
        if (booking.roomTypeSummaryText != null)
          StaylyDetailRow(
            label: 'Hạng phòng',
            value: booking.roomTypeSummaryText!,
          ),
        if (booking.room != null)
          StaylyDetailRow(
            label: 'Địa điểm',
            value: booking.room!.diaDiemHienThi,
          ),
      ],
    );
  }
}

class _RefundSection extends StatelessWidget {
  const _RefundSection({required this.booking});

  final HostBookingModel booking;

  @override
  Widget build(BuildContext context) {
    return StaylyDetailSection(
      title: 'Thông tin hoàn tiền (chỉ xem)',
      trailing: booking.refund!.isCompleted
          ? StaylyStatusBadge.success(
              booking.refund!.statusLabel,
              icon: Icons.currency_exchange_rounded,
            )
          : (booking.refund!.isRejected
                ? StaylyStatusBadge.error(
                    booking.refund!.statusLabel,
                    icon: Icons.cancel_outlined,
                  )
                : StaylyStatusBadge.warning(
                    booking.refund!.statusLabel,
                    icon: Icons.schedule_rounded,
                  )),
      children: [
        StaylyDetailRow(
          label: 'Tỷ lệ hoàn tiền',
          value: '${booking.refund!.tyLeHoan}%',
        ),
        StaylyDetailRow(
          label: 'Số tiền gốc',
          value: formatVnd(booking.refund!.soTienGoc),
        ),
        StaylyDetailRow(
          label: 'Số tiền đã hoàn',
          value: formatVnd(booking.refund!.soTienHoan),
          valueColor: AppColors.success,
        ),
        if (booking.refund!.lyDo != null)
          StaylyDetailRow(
            label: 'Lý do hoàn tiền',
            value: booking.refund!.lyDo!,
          ),
        if (booking.refund!.processedAt != null)
          StaylyDetailRow(
            label: 'Thời gian xử lý',
            value: formatViDateTime(booking.refund!.processedAt!),
          ),
      ],
    );
  }
}

class _PaymentsSection extends StatelessWidget {
  const _PaymentsSection({required this.booking});

  final HostBookingModel booking;

  @override
  Widget build(BuildContext context) {
    return StaylyDetailSection(
      title: 'Giao dịch thanh toán (${booking.payments.length})',
      children: booking.payments.isEmpty
          ? [
              Text(
                'Chưa phát sinh phiên thanh toán cho đơn này.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ]
          : [
              for (var i = 0; i < booking.payments.length; i++) ...[
                if (i > 0)
                  const Divider(height: AppSpacing.lg, color: AppColors.border),
                StaylyDetailRow(
                  label: 'Trạng thái',
                  value: '',
                  trailingWidget: StaylyStatusBadge.fromPaymentStatus(
                    booking.payments[i].trangThai,
                  ),
                ),
                StaylyDetailRow(
                  label: 'Số tiền',
                  value: formatVnd(booking.payments[i].soTien),
                ),
                StaylyDetailRow(
                  label: 'Phương thức',
                  value: booking.payments[i].methodLabel,
                ),
                if ((booking.payments[i].orderId ?? '').isNotEmpty)
                  StaylyDetailRow(
                    label: 'Mã đơn hàng',
                    value: booking.payments[i].orderId!,
                    copyable: true,
                  ),
                if ((booking.payments[i].transId ?? '').isNotEmpty)
                  StaylyDetailRow(
                    label: 'Mã giao dịch',
                    value: booking.payments[i].transId!,
                    copyable: true,
                  ),
                if (booking.payments[i].paidAt != null)
                  StaylyDetailRow(
                    label: 'Thanh toán lúc',
                    value: formatViDateTime(booking.payments[i].paidAt!),
                  ),
                if (booking.payments[i].hasGhiChu)
                  StaylyDetailRow(
                    label: 'Ghi chú',
                    value: booking.payments[i].ghiChu!,
                  ),
              ],
            ],
    );
  }
}
