import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/booking/booking_model.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:app_stayly/models/voucher/voucher_model.dart';
import 'package:app_stayly/providers/payment/payment_provider.dart';
import 'package:app_stayly/providers/voucher/voucher_provider.dart';
import 'package:app_stayly/widgets/booking/booking_info_step.dart';
import 'package:app_stayly/widgets/booking/cancellation_policy_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tổng tiền ưu tiên báo giá của server (`POST /vouchers/preview` qua [VoucherProvider.preview]); khi chưa có
/// báo giá thì hiện ước tính từ [BookingDraft] kèm nhãn "Tạm tính". Số tiền thanh toán thật do
/// `POST /payments/checkout` trả về. Thao tác voucher dùng state của màn hình chứa nên nhận qua callback.
class BookingPricePaymentStep extends StatelessWidget {
  const BookingPricePaymentStep({
    super.key,
    required this.draft,
    required this.voucherCodeController,
    required this.onApplyVoucher,
    required this.onClearVoucher,
    required this.onOpenWallet,
    required this.onBackToRoom,
  });

  final BookingDraft draft;
  final TextEditingController voucherCodeController;
  final VoidCallback onApplyVoucher;
  final VoidCallback onClearVoucher;
  final VoidCallback onOpenWallet;
  final VoidCallback onBackToRoom;

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<PaymentProvider>();
    final voucherProvider = Provider.of<VoucherProvider?>(context);
    final preview = voucherProvider?.preview;
    final isSubmitting = paymentProvider.isCheckingOut;
    final errorMessage = paymentProvider.errorMessage;
    final errorKind = errorMessage == null
        ? null
        : classifyBookingPaymentError(
            errorMessage,
            statusCode: paymentProvider.lastErrorStatusCode,
          );
    final canPickOtherDates =
        errorKind == BookingPaymentErrorKind.roomUnavailable ||
        errorKind == BookingPaymentErrorKind.expiredHold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PriceSummaryCard(draft: draft, preview: preview),
        if (voucherProvider != null) ...[
          const SizedBox(height: AppSpacing.md),
          _VoucherCard(
            voucherProvider: voucherProvider,
            voucherCodeController: voucherCodeController,
            isSubmitting: isSubmitting,
            onApplyVoucher: onApplyVoucher,
            onClearVoucher: onClearVoucher,
            onOpenWallet: onOpenWallet,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        const BookingSectionCard(
          padding: EdgeInsets.all(AppSpacing.md),
          child: CancellationPolicyCard(),
        ),
        const SizedBox(height: AppSpacing.md),
        BookingSectionCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Phương thức thanh toán', style: AppTypography.heading3),
              const SizedBox(height: AppSpacing.sm),
              _PaymentMethodOptionTile(
                title: 'Ví điện tử',
                subtitle: 'Thanh toán nhanh qua ví điện tử',
                badgeText: 'Demo',
                icon: Icons.account_balance_wallet_outlined,
                accentColor: AppColors.primary,
                isSelected: paymentProvider.selectedMethod == 'MOCK_WALLET',
                onTap: isSubmitting
                    ? null
                    : () => paymentProvider.setPaymentMethod('MOCK_WALLET'),
              ),
              const SizedBox(height: AppSpacing.sm),
              _PaymentMethodOptionTile(
                title: 'Chuyển khoản ngân hàng',
                subtitle: 'Chuyển khoản ngân hàng nội địa',
                badgeText: 'Demo',
                icon: Icons.account_balance_outlined,
                accentColor: AppColors.primary,
                isSelected: paymentProvider.selectedMethod == 'MOCK_BANK',
                onTap: isSubmitting
                    ? null
                    : () => paymentProvider.setPaymentMethod('MOCK_BANK'),
              ),
            ],
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          _PaymentErrorBanner(
            errorMessage: errorMessage,
            canPickOtherDates: canPickOtherDates,
            isSubmitting: isSubmitting,
            onBackToRoom: onBackToRoom,
          ),
        ],
      ],
    );
  }
}

class _PaymentMethodOptionTile extends StatelessWidget {
  const _PaymentMethodOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
    this.badgeText,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback? onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(AppSpacing.sm + 4),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.06)
              : AppColors.background,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: isSelected ? accentColor : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(icon, size: 20, color: accentColor),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: AppTypography.body.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: AppRadius.pillAll,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            badgeText!,
                            style: AppTypography.caption.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 20,
              color: isSelected ? accentColor : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard({required this.draft, required this.preview});

  final BookingDraft draft;
  final DiscountPreviewModel? preview;

  @override
  Widget build(BuildContext context) {
    final preview = this.preview;
    final hasDiscount = preview != null && preview.tongGiamGia > 0;

    return BookingSectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chi tiết thanh toán tạm tính', style: AppTypography.heading3),
          const Divider(height: 20),
          _buildEstimateRow('Giá phòng mỗi đêm', formatVnd(draft.nightlyPrice)),
          const SizedBox(height: AppSpacing.sm - 2),
          _buildEstimateRow(
            draft.roomQuantity > 1
                ? 'Tiền phòng (${draft.totalNights} đêm × ${draft.roomQuantity} phòng)'
                : 'Tiền phòng (${draft.totalNights} đêm)',
            formatVnd(draft.roomSubtotal),
          ),
          if (draft.childSurchargeTotal > 0) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildEstimateRow(
              'Phụ thu trẻ em 6–11 tuổi (${draft.chargeableChildrenCount} trẻ)',
              formatVnd(draft.childSurchargeTotal),
            ),
          ],
          if (draft.petSurchargeTotal > 0) ...[
            const SizedBox(height: AppSpacing.sm - 2),
            _buildEstimateRow(
              'Phụ thu thú cưng (${draft.petsCount} thú cưng)',
              formatVnd(draft.petSurchargeTotal),
            ),
          ],
          if (draft.childrenCount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Quy định trẻ em: dưới 6 tuổi miễn phí, 6–11 tuổi áp dụng phụ thu, từ 12 tuổi tính như người lớn.',
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md - 2),
            child: Divider(height: 1),
          ),
          if (hasDiscount) ...[
            _buildEstimateRow(
              'Tạm tính trước giảm',
              formatVnd(preview.tamTinh),
            ),
            const SizedBox(height: AppSpacing.sm - 2),
          ],
          if (preview != null && preview.tienGiamVip > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Ưu đãi VIP (${preview.tenHangVipSnapshot ?? 'VIP'} -${preview.tyLeGiamVip.toStringAsFixed(0)}%)',
                    style: AppTypography.body.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '-${formatVnd(preview.tienGiamVip)}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm - 2),
          ],
          if (preview != null && preview.tienGiamVoucher > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Mã giảm giá (${preview.maVoucherSnapshot ?? ''})',
                    style: AppTypography.body.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '-${formatVnd(preview.tienGiamVoucher)}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm - 2),
          ],
          _PayableTotalBox(
            hasDiscount: hasDiscount,
            total: preview != null ? preview.tongTien : draft.estimatedTotal,
            isEstimate: preview == null,
          ),
        ],
      ),
    );
  }

  Widget _buildEstimateRow(String label, String value) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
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
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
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

class _PayableTotalBox extends StatelessWidget {
  const _PayableTotalBox({
    required this.hasDiscount,
    required this.total,
    required this.isEstimate,
  });

  final bool hasDiscount;
  final double total;

  /// Chưa có báo giá server: tổng là ước tính phía app.
  final bool isEstimate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      hasDiscount ? 'Tổng thanh toán' : 'Tổng tiền tạm tính',
                      style: AppTypography.bodyLarge.copyWith(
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
                        formatVnd(total),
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
          // Chưa có báo giá server: số trên là ước tính phía app, không phải số tiền sẽ thanh toán.
          if (isEstimate) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tạm tính – tổng chính xác hiển thị ở bước thanh toán.',
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.voucherProvider,
    required this.voucherCodeController,
    required this.isSubmitting,
    required this.onApplyVoucher,
    required this.onClearVoucher,
    required this.onOpenWallet,
  });

  final VoucherProvider voucherProvider;
  final TextEditingController voucherCodeController;
  final bool isSubmitting;
  final VoidCallback onApplyVoucher;
  final VoidCallback onClearVoucher;
  final VoidCallback onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final preview = voucherProvider.preview;

    return BookingSectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Ưu đãi VIP & Mã giảm giá',
                  style: AppTypography.heading3,
                ),
              ),
              Text(
                'Không bắt buộc',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              TextButton(
                onPressed: isSubmitting ? null : onOpenWallet,
                child: const Text('Chọn từ ví'),
              ),
            ],
          ),
          if (preview?.vipTier != null) ...[
            const SizedBox(height: 4),
            Text(
              preview!.vipTier!.tyLeGiamGia > 0
                  ? 'Hạng ${preview.vipTier!.tenHang}: tự động giảm ${preview.vipTier!.tyLeGiamGia.toStringAsFixed(0)}% cho đơn này.'
                  : 'Hạng hiện tại: ${preview.vipTier!.tenHang} (tích lũy sau chuyến đi hoàn thành để thăng hạng).',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('booking_voucher_code_field'),
                  controller: voucherCodeController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Nhập mã voucher (VD: STAYLY10)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              FilledButton(
                onPressed: isSubmitting || voucherProvider.isLoadingPreview
                    ? null
                    : onApplyVoucher,
                child: voucherProvider.isLoadingPreview
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Áp dụng'),
              ),
            ],
          ),
          if (preview?.voucherApplied == true &&
              preview?.maVoucherSnapshot != null) ...[
            const SizedBox(height: AppSpacing.xs),
            InputChip(
              label: Text(
                'Đã áp dụng ${preview!.maVoucherSnapshot!} (-${formatVnd(preview.tienGiamVoucher)})',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: AppColors.successTint,
              onDeleted: isSubmitting ? null : onClearVoucher,
            ),
          ],
          if (preview?.voucherError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              preview!.voucherError!,
              style: AppTypography.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentErrorBanner extends StatelessWidget {
  const _PaymentErrorBanner({
    required this.errorMessage,
    required this.canPickOtherDates,
    required this.isSubmitting,
    required this.onBackToRoom,
  });

  final String errorMessage;
  final bool canPickOtherDates;
  final bool isSubmitting;
  final VoidCallback onBackToRoom;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: AppColors.errorTint,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: AppSpacing.sm - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  errorMessage,
                  style: AppTypography.body.copyWith(
                    color: AppColors.error,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (canPickOtherDates) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: isSubmitting ? null : onBackToRoom,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: AppColors.primary,
                    ),
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: const Text('Quay lại chọn ngày khác'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
