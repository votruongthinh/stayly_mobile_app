import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

class CommentRatingSummary extends StatelessWidget {
  const CommentRatingSummary({
    super.key,
    required this.averageRating,
    required this.totalComments,
  });

  final double averageRating;
  final int totalComments;

  @override
  Widget build(BuildContext context) {
    final hasReviews = totalComments > 0;
    final displayScore = hasReviews ? averageRating.toStringAsFixed(1) : '0.0';
    final roundedStars = hasReviews ? averageRating.round().clamp(1, 5) : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: AppRadius.mdAll,
            ),
            alignment: Alignment.center,
            child: Text(
              displayScore,
              style: AppTypography.heading1.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: List.generate(5, (index) {
                    final filled = index < roundedStars;
                    return Icon(
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
                      color: filled ? AppColors.warning : AppColors.border,
                      size: 20,
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  hasReviews
                      ? '$totalComments lượt đánh giá từ khách lưu trú'
                      : 'Chưa có lượt đánh giá nào',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
