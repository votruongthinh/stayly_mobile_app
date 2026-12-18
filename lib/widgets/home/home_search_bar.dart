import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    super.key,
    this.controller,
    this.hasText = false,
    this.activeLocationLabel,
    required this.onTap,
    this.onClear,
    this.activeSubtitle,
  });

  final TextEditingController? controller;
  final bool hasText;
  final String? activeLocationLabel;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? activeSubtitle;

  @override
  Widget build(BuildContext context) {
    final trimmedController = controller?.text.trim() ?? '';
    final titleText =
        (activeLocationLabel != null && activeLocationLabel!.trim().isNotEmpty)
        ? activeLocationLabel!.trim()
        : (trimmedController.isNotEmpty
              ? trimmedController
              : 'Bạn muốn đi đâu?');
    final hasDestination =
        hasText ||
        (activeLocationLabel != null && activeLocationLabel!.trim().isNotEmpty);
    final subtitleText =
        (activeSubtitle != null && activeSubtitle!.trim().isNotEmpty)
        ? activeSubtitle!.trim()
        : 'Chọn ngày · Thêm phòng & khách';

    return Semantics(
      button: true,
      label: 'Tìm kiếm địa điểm hoặc chỗ ở',
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        child: InkWell(
          borderRadius: AppRadius.xlAll,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              10,
              AppSpacing.xs,
              10,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.xlAll,
              border: Border.all(
                color: hasDestination
                    ? AppColors.primarySoft
                    : AppColors.border,
              ),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w700,
                          color: hasDestination
                              ? AppColors.textPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasText && onClear != null)
                  IconButton(
                    tooltip: 'Xóa bộ lọc tìm kiếm',
                    visualDensity: VisualDensity.compact,
                    onPressed: onClear,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.only(right: AppSpacing.xs),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
