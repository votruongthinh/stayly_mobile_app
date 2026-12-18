import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:flutter/material.dart';

class TripInvoiceModal extends StatelessWidget {
  const TripInvoiceModal({super.key, required this.booking});

  final BookingModel booking;

  static void show(BuildContext context, BookingModel booking) {
    showDialog(
      context: context,
      builder: (_) => TripInvoiceModal(booking: booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = booking.phong;
    final payment = booking.successfulPayment;

    final invoiceCode =
        'INV-${booking.id.toString().padLeft(4, '0')}-${payment?.id ?? '01'}';
    final transCode =
        payment?.orderId ?? payment?.transId ?? 'STAYLY-${booking.id}';
    final isPaid = booking.hasPaidPayment;
    final isCancelled = booking.isCancelled;
    final isExpired = booking.isExpired;
    final isNoShow = booking.isNoShow;
    final isLegacyConfirmed =
        !isPaid &&
        !isCancelled &&
        !isExpired &&
        !isNoShow &&
        !booking.isPending &&
        (booking.isUpcoming || booking.isCompleted);

    final paidDate = payment?.paidAt != null
        ? formatViDateTime(payment!.paidAt!)
        : (booking.createdAt != null
              ? formatViDateTime(booking.createdAt!)
              : (isPaid ? 'Đã hoàn tất' : booking.displayStatusText));

    final paymentMethod =
        payment?.methodLabel ??
        (isLegacyConfirmed
            ? 'Chưa ghi nhận giao dịch trực tuyến'
            : 'Thanh toán trực tuyến');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl + 4),
          boxShadow: AppShadows.card,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _InvoiceBrandBar(),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Text(
                  'Hóa đơn thanh toán',
                  style: AppTypography.heading3,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Center(
                child: Text(
                  'Mã hóa đơn: $invoiceCode',
                  style: AppTypography.caption.copyWith(fontSize: 12.5),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.sm),
              _buildMetaRow('Mã giao dịch', transCode),
              const SizedBox(height: 6),
              _buildMetaRow('Phương thức', paymentMethod),
              const SizedBox(height: 6),
              _buildMetaRow('Thời gian', paidDate),
              const SizedBox(height: 6),
              _buildMetaRow(
                'Khách hàng',
                booking.tenNguoiDat ?? 'Khách hàng Stayly',
              ),
              const SizedBox(height: AppSpacing.md - 2),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppSpacing.sm),
              Text(
                room?.tenPhong ?? 'Phòng lưu trú',
                style: AppTypography.body.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (booking.roomTypeSummaryText != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Hạng phòng: ${booking.roomTypeSummaryText!}',
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${formatViDateTime(booking.ngayDen)} – ${formatViDateTime(booking.ngayDi)} (${booking.soDem} đêm • ${booking.guestSummaryText})',
                style: AppTypography.caption.copyWith(fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.md),
              _InvoicePriceBreakdown(booking: booking),
              const SizedBox(height: AppSpacing.lg),
              _InvoiceStatusBanner(
                booking: booking,
                isPaid: isPaid,
                isLegacyConfirmed: isLegacyConfirmed,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Đóng hóa đơn'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption.copyWith(fontSize: 13)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.caption.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _InvoiceBrandBar extends StatelessWidget {
  const _InvoiceBrandBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.home_work_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Stayly',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.heading3.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Đóng',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close_rounded, size: 20),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _InvoicePriceBreakdown extends StatelessWidget {
  const _InvoicePriceBreakdown({required this.booking});

  final BookingModel booking;

  @override
  Widget build(BuildContext context) {
    final room = booking.phong;
    final refund = booking.hoanTien;
    final nightlyPrice = (booking.giaDonVi != null && booking.giaDonVi! > 0)
        ? booking.giaDonVi!
        : (room?.giaTien ??
              (booking.roomSubtotalAmount /
                  ((booking.soDem > 0 ? booking.soDem : 1) *
                      (booking.soLuongPhongDat > 0
                          ? booking.soLuongPhongDat
                          : 1))));
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        children: [
          _buildPriceItem(
            booking.soLuongPhongDat > 1
                ? 'Tiền phòng (${booking.soDem} đêm × ${booking.soLuongPhongDat} phòng × ${formatVnd(nightlyPrice)})'
                : 'Tiền phòng (${booking.soDem} đêm × ${formatVnd(nightlyPrice)})',
            formatVnd(booking.roomSubtotalAmount),
          ),
          if (booking.phuThuTreEm > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildPriceItem(
              'Phụ thu trẻ em (6–11 tuổi)',
              formatVnd(booking.phuThuTreEm),
            ),
          ],
          if (booking.phuThuThuCung > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildPriceItem(
              'Phụ thu thú cưng',
              formatVnd(booking.phuThuThuCung),
            ),
          ],
          if (booking.tienGiamVip > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildPriceItem(
              'Giảm hạng VIP${booking.tenHangVipSnapshot != null ? ' (${booking.tenHangVipSnapshot})' : ''}',
              '-${formatVnd(booking.tienGiamVip)}',
              valueColor: AppColors.success,
            ),
          ],
          if (booking.tienGiamVoucher > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildPriceItem(
              'Voucher${booking.maVoucherSnapshot != null ? ' (${booking.maVoucherSnapshot})' : ''}',
              '-${formatVnd(booking.tienGiamVoucher)}',
              valueColor: AppColors.success,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          _buildPriceItem('Phí dịch vụ Stayly', formatVnd(0)),
          const SizedBox(height: AppSpacing.xs),
          _buildPriceItem('Thuế GTGT (VAT 8%)', 'Đã bao gồm'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Divider(color: AppColors.border, height: 1),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Tổng thanh toán',
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.58,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatVnd(booking.totalPaidOrEstimated),
                        style: AppTypography.heading3.copyWith(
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
          if (refund != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildPriceItem(
              'Hoàn tiền (${refund.tyLeHoan}%)',
              formatVnd(refund.soTienHoan),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceItem(String label, String value, {Color? valueColor}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.caption.copyWith(fontSize: 13),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.55,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InvoiceStatusBanner extends StatelessWidget {
  const _InvoiceStatusBanner({
    required this.booking,
    required this.isPaid,
    required this.isLegacyConfirmed,
  });

  final BookingModel booking;
  final bool isPaid;
  final bool isLegacyConfirmed;

  @override
  Widget build(BuildContext context) {
    final isCancelled = booking.isCancelled;
    final isExpired = booking.isExpired;
    final isNoShow = booking.isNoShow;
    final refund = booking.hoanTien;
    final statusColor = isExpired
        ? AppColors.error
        : (isCancelled
              ? AppColors.error
              : (isNoShow
                    ? const Color(0xFF6A1B9A)
                    : ((isPaid || isLegacyConfirmed)
                          ? AppColors.success
                          : AppColors.warning)));
    final statusIcon = isExpired
        ? Icons.timer_off_outlined
        : (isCancelled
              ? Icons.cancel_outlined
              : (isNoShow
                    ? Icons.person_off_outlined
                    : (isPaid
                          ? Icons.verified_rounded
                          : (isLegacyConfirmed
                                ? Icons.check_circle_outline_rounded
                                : Icons.schedule_rounded))));
    final statusLabel = isExpired
        ? 'Đơn đặt phòng đã hết hạn'
        : (isCancelled
              ? (refund != null
                    ? 'Đã hủy • Hoàn ${refund.tyLeHoan}% (${formatVnd(refund.soTienHoan)})'
                    : 'Đơn đặt phòng đã hủy')
              : (isNoShow
                    ? 'Không đến nhận phòng'
                    : (isPaid
                          ? 'Đã thanh toán thành công'
                          : (isLegacyConfirmed
                                ? 'Đã xác nhận (chưa có dữ liệu thanh toán)'
                                : 'Đang chờ thanh toán'))));
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.12),
          borderRadius: AppRadius.smAll,
          border: Border.all(
            color: statusColor.withValues(alpha: 0.45),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(statusIcon, color: statusColor, size: 18),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                statusLabel,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
