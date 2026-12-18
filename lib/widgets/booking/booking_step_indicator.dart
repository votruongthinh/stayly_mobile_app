import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

const List<String> kBookingStepLabels = [
  'Thông tin khách hàng',
  'Phòng & lịch lưu trú',
  'Giá & thanh toán',
  'Xác nhận đặt chỗ',
];

class BookingStepIndicator extends StatelessWidget {
  const BookingStepIndicator({
    super.key,
    required this.currentStep,
    this.trailing,
  }) : assert(currentStep >= 1 && currentStep <= 4);

  final int currentStep;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final total = kBookingStepLabels.length;
    final label = kBookingStepLabels[currentStep - 1];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            label: 'Bước $currentStep trên $total: $label',
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var step = 1; step <= total; step++) ...[
                    _StepDot(step: step, currentStep: currentStep),
                    if (step < total)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: step < currentStep
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    'Bước $currentStep/$total · $label',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.xs),
                trailing!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.step, required this.currentStep});

  final int step;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final isDone = step < currentStep;
    final isCurrent = step == currentStep;
    final filled = isDone || isCurrent;

    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? AppColors.primary : AppColors.surface,
        border: Border.all(
          color: filled ? AppColors.primary : AppColors.border,
          width: 1.5,
        ),
      ),
      child: isDone
          ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
          : Text(
              '$step',
              style: AppTypography.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isCurrent ? Colors.white : AppColors.textSecondary,
              ),
            ),
    );
  }
}
