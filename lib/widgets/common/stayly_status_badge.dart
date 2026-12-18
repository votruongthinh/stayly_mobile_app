import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class StaylyStatusBadge extends StatelessWidget {
  const StaylyStatusBadge({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
  });

  factory StaylyStatusBadge.primary(String label, {IconData? icon}) =>
      StaylyStatusBadge(
        label: label,
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.primaryTint,
        icon: icon,
      );

  factory StaylyStatusBadge.success(String label, {IconData? icon}) =>
      StaylyStatusBadge(
        label: label,
        foregroundColor: AppColors.success,
        backgroundColor: AppColors.successTint,
        icon: icon,
      );

  factory StaylyStatusBadge.warning(String label, {IconData? icon}) =>
      StaylyStatusBadge(
        label: label,
        foregroundColor: AppColors.warning,
        backgroundColor: AppColors.warningTint,
        icon: icon,
      );

  factory StaylyStatusBadge.error(String label, {IconData? icon}) =>
      StaylyStatusBadge(
        label: label,
        foregroundColor: AppColors.error,
        backgroundColor: AppColors.errorTint,
        icon: icon,
      );

  factory StaylyStatusBadge.neutral(String label, {IconData? icon}) =>
      StaylyStatusBadge(
        label: label,
        foregroundColor: AppColors.textSecondary,
        backgroundColor: AppColors.surfaceSubtle,
        icon: icon,
      );

  factory StaylyStatusBadge.fromRoomStatus(String? status) {
    switch ((status ?? '').trim().toLowerCase()) {
      case 'approved':
        return StaylyStatusBadge.success(
          'Đã duyệt',
          icon: Icons.verified_outlined,
        );
      case 'rejected':
        return StaylyStatusBadge.error('Từ chối', icon: Icons.block_rounded);
      default:
        return StaylyStatusBadge.warning(
          'Chờ duyệt',
          icon: Icons.hourglass_top_rounded,
        );
    }
  }

  factory StaylyStatusBadge.fromHostRequestStatus(String? status) {
    switch ((status ?? '').trim().toLowerCase()) {
      case 'approved':
        return StaylyStatusBadge.success(
          'Đã duyệt',
          icon: Icons.check_circle_outline_rounded,
        );
      case 'rejected':
        return StaylyStatusBadge.error('Từ chối', icon: Icons.cancel_outlined);
      case 'revoked':
        return StaylyStatusBadge.error(
          'Đã thu hồi',
          icon: Icons.person_off_outlined,
        );
      default:
        return StaylyStatusBadge.warning(
          'Đang chờ duyệt',
          icon: Icons.hourglass_bottom_rounded,
        );
    }
  }

  factory StaylyStatusBadge.fromPaymentStatus(String? status) {
    switch ((status ?? '').trim().toUpperCase()) {
      case 'PAID':
        return StaylyStatusBadge.success(
          'Đã thanh toán',
          icon: Icons.payments_outlined,
        );
      case 'PENDING':
        return StaylyStatusBadge.warning(
          'Đang chờ thanh toán',
          icon: Icons.schedule_rounded,
        );
      case 'FAILED':
        return StaylyStatusBadge.error(
          'Thanh toán thất bại',
          icon: Icons.error_outline_rounded,
        );
      case 'CANCELLED':
        return StaylyStatusBadge.neutral(
          'Đã hủy thanh toán',
          icon: Icons.cancel_outlined,
        );
      default:
        return StaylyStatusBadge.neutral(
          (status ?? '').isEmpty ? 'Chưa thanh toán' : status!,
          icon: Icons.receipt_long_outlined,
        );
    }
  }

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodySmall;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foregroundColor),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (baseStyle ?? const TextStyle()).copyWith(
                fontSize: 12,
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
