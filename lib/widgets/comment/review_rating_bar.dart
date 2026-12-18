import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

class ReviewRatingDisplay extends StatelessWidget {
  const ReviewRatingDisplay({
    super.key,
    required this.rating,
    this.size = 14,
    this.showNumericLabel = false,
  });

  final int rating;
  final double size;
  final bool showNumericLabel;

  static const Color activeStarColor = AppColors.warning;
  static const Color inactiveStarColor = AppColors.border;

  @override
  Widget build(BuildContext context) {
    final clamped = rating.clamp(1, 5);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (index) {
          final isFilled = index < clamped;
          return Icon(
            isFilled ? Icons.star_rounded : Icons.star_border_rounded,
            size: size,
            color: isFilled ? activeStarColor : inactiveStarColor,
          );
        }),
        if (showNumericLabel) ...[
          const SizedBox(width: 5),
          Text(
            '$clamped.0',
            style: AppTypography.caption.copyWith(
              fontSize: size - 1.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}

class ReviewRatingSelector extends StatelessWidget {
  const ReviewRatingSelector({
    super.key,
    required this.rating,
    required this.onRatingChanged,
    this.enabled = true,
    this.starSize = 36,
    this.compact = false,
  });

  final int rating;
  final ValueChanged<int> onRatingChanged;
  final bool enabled;
  final double starSize;
  final bool compact;

  static const Color activeStarColor = AppColors.warning;
  static const Color inactiveStarColor = AppColors.border;

  static String ratingDescription(int stars) {
    switch (stars.clamp(1, 5)) {
      case 1:
        return 'Không hài lòng';
      case 2:
        return 'Cần cải thiện';
      case 3:
        return 'Bình thường';
      case 4:
        return 'Hài lòng';
      case 5:
      default:
        return 'Tuyệt vời';
    }
  }

  @override
  Widget build(BuildContext context) {
    final clamped = rating.clamp(1, 5);

    if (compact) {
      return Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              final starValue = index + 1;
              final isSelected = starValue <= clamped;
              return Semantics(
                button: true,
                label: 'Chọn $starValue sao',
                child: InkWell(
                  borderRadius: AppRadius.pillAll,
                  onTap: enabled ? () => onRatingChanged(starValue) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      isSelected
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: isSelected ? activeStarColor : inactiveStarColor,
                      size: starSize,
                    ),
                  ),
                ),
              );
            }),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.warningTint,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              '$clamped / 5 · ${ratingDescription(clamped)}',
              style: AppTypography.caption.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(5, (index) {
                final starValue = index + 1;
                final isSelected = starValue <= clamped;
                return Semantics(
                  button: true,
                  label: 'Chọn $starValue sao',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? () => onRatingChanged(starValue) : null,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        right: 6,
                        top: 4,
                        bottom: 4,
                      ),
                      child: AnimatedScale(
                        scale: starValue == clamped ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        child: Icon(
                          isSelected
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: isSelected
                              ? activeStarColor
                              : inactiveStarColor,
                          size: starSize,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warningTint,
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: activeStarColor.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: activeStarColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$clamped.0 / 5',
                    style: AppTypography.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Mức đánh giá hiện tại: $clamped sao — ${ratingDescription(clamped)}',
          style: AppTypography.caption.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
