import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/payment/payment_model.dart';
import 'package:flutter/material.dart';

class PaymentStatusBanner extends StatelessWidget {
  const PaymentStatusBanner({
    super.key,
    required this.booking,
    required this.payment,
    this.fallbackMethod = 'MOCK_WALLET',
  });

  final PaymentBookingSummary booking;
  final PaymentModel? payment;
  final String fallbackMethod;

  @override
  Widget build(BuildContext context) {
    final isExpiredPending =
        payment?.isPending == true && payment!.isExpiredClient;
    final isPending = payment?.isPending == true && !isExpiredPending;
    final isFailed = payment?.isFailed == true;
    final isCancelled = payment?.isCancelled == true || isExpiredPending;
    final methodName = payment != null
        ? payment!.methodLabel
        : mockPaymentMethodLabel(fallbackMethod);

    final Color bgColor;
    final Color borderColor;
    final Color iconColor;
    final IconData icon;
    final String statusText;

    if (isPending) {
      bgColor = AppColors.primaryTint;
      borderColor = AppColors.primary.withValues(alpha: 0.28);
      iconColor = AppColors.primary;
      icon = Icons.verified_user_outlined;
      statusText = 'Đơn đặt phòng đang chờ thanh toán ($methodName)';
    } else if (isFailed) {
      bgColor = AppColors.errorTint;
      borderColor = AppColors.error.withValues(alpha: 0.35);
      iconColor = AppColors.error;
      icon = Icons.error_outline_rounded;
      statusText =
          payment?.ghiChu ??
          'Thanh toán không thành công. Bạn có thể tạo phiên mới để thử lại.';
    } else if (isCancelled) {
      bgColor = AppColors.warningTint;
      borderColor = AppColors.warning.withValues(alpha: 0.35);
      iconColor = AppColors.warning;
      icon = Icons.cancel_outlined;
      statusText = isExpiredPending
          ? 'Phiên thanh toán đã hết hạn giữ chỗ. Hãy tạo phiên mới để tiếp tục.'
          : (payment?.ghiChu ??
                'Phiên thanh toán đã bị hủy hoặc hết hạn. Hãy tạo phiên mới để tiếp tục.');
    } else if (booking.isHoldExpired) {
      bgColor = AppColors.warningTint;
      borderColor = AppColors.warning.withValues(alpha: 0.35);
      iconColor = AppColors.warning;
      icon = Icons.timer_off_outlined;
      statusText =
          'Đơn đặt phòng đã hết hạn giữ chỗ. Tạo phiên thanh toán mới để kiểm tra lại lịch trống.';
    } else {
      bgColor = AppColors.warningTint;
      borderColor = AppColors.warning.withValues(alpha: 0.35);
      iconColor = AppColors.warning;
      icon = Icons.info_outline_rounded;
      statusText =
          'Đơn đặt phòng đang chờ thanh toán. Vui lòng tạo phiên thanh toán để tiếp tục.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 2,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              statusText,
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentErrorBox extends StatelessWidget {
  const PaymentErrorBox({super.key, required this.message});

  final String message;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body.copyWith(
                color: AppColors.error,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentInfoRow extends StatelessWidget {
  const PaymentInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.body.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
