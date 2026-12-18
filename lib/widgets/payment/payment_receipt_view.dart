import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/widgets/booking/booking_stay_step.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/payment/payment_status_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PaymentSuccessReceiptView extends StatelessWidget {
  const PaymentSuccessReceiptView({
    super.key,
    required this.session,
    this.draft,
  });

  final PaymentSessionResult session;
  final BookingDraft? draft;

  @override
  Widget build(BuildContext context) {
    final booking = session.booking;
    final payment = session.payment;
    final paidAtText = payment?.paidAt != null
        ? formatViDateTime(payment!.paidAt!)
        : 'Vừa hoàn tất';
    final methodLabel = payment?.methodLabel ?? 'Thanh toán trực tuyến';
    final guestSummary = draft?.guestSummaryText ?? booking.guestSummaryText;
    final roomTypeText =
        booking.roomTypeSummaryText ?? draft?.roomTypeSummaryText;
    const rowGap = SizedBox(height: AppSpacing.xs + 2);
    final contactRows = <(String, String)>[
      if (booking.tenNguoiDat != null) ('Họ và tên', booking.tenNguoiDat!),
      if (booking.sdtNguoiDat != null) ('Số điện thoại', booking.sdtNguoiDat!),
      if (booking.emailNguoiDat != null) ('Email', booking.emailNguoiDat!),
      if (booking.yeuCauDacBiet != null)
        ('Yêu cầu đặc biệt', booking.yeuCauDacBiet!),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReceiptSuccessHeader(booking: booking),
          const SizedBox(height: AppSpacing.md),
          _ReceiptCard(
            title: 'Thông tin lưu trú',
            children: [
              PaymentInfoRow(label: 'Chỗ nghỉ', value: booking.tenPhong),
              if (roomTypeText != null) ...[
                rowGap,
                PaymentInfoRow(label: 'Hạng phòng', value: roomTypeText),
              ],
              const SizedBox(height: AppSpacing.sm),
              // IntrinsicHeight: 2 ô cao bằng nhau khi một ô xuống dòng (chữ lớn / màn hẹp).
              _StayDateTiles(booking: booking),
              const SizedBox(height: AppSpacing.sm),
              PaymentInfoRow(label: 'Số đêm', value: '${booking.soDem} đêm'),
              rowGap,
              PaymentInfoRow(label: 'Khách', value: guestSummary),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ReceiptCard(
            title: 'Thông tin thanh toán',
            children: [
              PaymentInfoRow(label: 'Phương thức', value: methodLabel),
              if (payment?.transId != null) ...[
                rowGap,
                PaymentInfoRow(label: 'Mã giao dịch', value: payment!.transId!),
              ],
              rowGap,
              PaymentInfoRow(label: 'Thời gian thanh toán', value: paidAtText),
              const SizedBox(height: AppSpacing.md - 2),
              _ReceiptTotalBox(amount: session.displayAmount),
            ],
          ),
          if (contactRows.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _ReceiptCard(
              title: 'Thông tin khách hàng',
              children: [
                for (var i = 0; i < contactRows.length; i++) ...[
                  if (i > 0) rowGap,
                  PaymentInfoRow(
                    label: contactRows[i].$1,
                    value: contactRows[i].$2,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.heading3),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }
}

class _ReceiptSuccessHeader extends StatelessWidget {
  const _ReceiptSuccessHeader({required this.booking});

  final PaymentBookingSummary booking;

  @override
  Widget build(BuildContext context) {
    // Trạng thái đơn lấy từ backend (không ghi cứng "Đã xác nhận").
    final status = (booking.trangThai ?? '').trim().toLowerCase();
    final isConfirmedLike =
        status.isEmpty ||
        const {'confirmed', 'checked_in', 'completed'}.contains(status);
    final statusLabel = status.isEmpty
        ? 'Đã xác nhận'
        : bookingStatusLabel(status);
    final statusBadge = isConfirmedLike
        ? StaylyStatusBadge.success(statusLabel)
        : status == 'cancelled'
        ? StaylyStatusBadge.error(statusLabel)
        : StaylyStatusBadge.neutral(statusLabel);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: AppColors.successTint,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          const SizedBox(height: AppSpacing.md - 2),
          Text(
            isConfirmedLike
                ? 'Đặt phòng thành công'
                : 'Đã thanh toán đơn đặt phòng',
            textAlign: TextAlign.center,
            style: AppTypography.heading2.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isConfirmedLike
                ? 'Đơn đặt phòng tại "${booking.tenPhong}" đã được xác nhận.'
                : 'Đơn đặt phòng tại "${booking.tenPhong}" · Trạng thái: $statusLabel.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              left: AppSpacing.md,
              top: AppSpacing.xs,
              bottom: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mã đơn đặt phòng',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#${booking.id}',
                        style: AppTypography.heading3.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                statusBadge,
                IconButton(
                  tooltip: 'Sao chép mã đơn',
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  color: AppColors.textSecondary,
                  onPressed: () => _copyBookingId(context, booking.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyBookingId(BuildContext context, int bookingId) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: '$bookingId'));
    messenger?.showStaylySnackBar(
      'Đã sao chép mã đơn đặt phòng',
      duration: const Duration(seconds: 2),
    );
  }
}

class _StayDateTiles extends StatelessWidget {
  const _StayDateTiles({required this.booking});

  final PaymentBookingSummary booking;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: BookingDateTile(
              icon: Icons.login_rounded,
              label: 'Nhận phòng',
              date: booking.ngayDen,
              timePrefix: 'Từ',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: BookingDateTile(
              icon: Icons.logout_rounded,
              label: 'Trả phòng',
              date: booking.ngayDi,
              timePrefix: 'Trước',
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptTotalBox extends StatelessWidget {
  const _ReceiptTotalBox({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: AppRadius.mdAll,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Tổng tiền đã thanh toán',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.56,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatVnd(amount),
                    style: AppTypography.heading2.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
