import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

class RoomBookingBar extends StatelessWidget {
  const RoomBookingBar({
    super.key,
    required this.formattedPrice,
    required this.onBookPressed,
    this.totalNights = 0,
    this.formattedTotalPrice,
    this.dateRangeSubtitle,
    this.hasScheduleError = false,
    this.isDisabled = false,
    this.disabledLabel,
  });

  final String formattedPrice;
  final VoidCallback onBookPressed;
  final int totalNights;
  final String? formattedTotalPrice;
  final String? dateRangeSubtitle;
  final bool hasScheduleError;
  final bool isDisabled;
  final String? disabledLabel;

  @override
  Widget build(BuildContext context) {
    final hasDates = totalNights > 0 && formattedTotalPrice != null;
    final showValidSummary = hasDates && !hasScheduleError;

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
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasScheduleError
                          ? 'Lịch đã chọn bị trùng hoặc không hợp lệ'
                          : (hasDates
                                ? (dateRangeSubtitle ??
                                      'Tổng cho $totalNights đêm')
                                : 'Giá mỗi đêm'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: hasScheduleError
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        style: AppTypography.body,
                        children: [
                          TextSpan(
                            text: showValidSummary
                                ? formattedTotalPrice!
                                : formattedPrice,
                            style: AppTypography.heading3.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(
                            text: showValidSummary
                                ? ' / $totalNights đêm'
                                : ' / đêm',
                            style: AppTypography.caption.copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              FilledButton.icon(
                onPressed: isDisabled ? null : onBookPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.buttonHeight),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg + 2,
                    vertical: AppSpacing.sm,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll,
                  ),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: Text(
                  isDisabled
                      ? (disabledLabel ?? 'Chưa mở bán')
                      : (hasScheduleError
                            ? 'Chọn lại ngày'
                            : (hasDates ? 'Tiếp tục đặt' : 'Đặt phòng')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
