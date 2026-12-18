import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/widgets/common/stayly_skeleton.dart';
import 'package:flutter/material.dart';

class HomeLocationsSkeleton extends StatelessWidget {
  const HomeLocationsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 172,
      child: StaylySkeletonPulse(
        builder: (context, baseColor, _) {
          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, _) => Container(
              width: 136,
              decoration: BoxDecoration(
                color: baseColor,
                borderRadius: AppRadius.lgAll,
                border: Border.all(color: AppColors.border),
              ),
              padding: const EdgeInsets.all(AppSpacing.sm),
              alignment: Alignment.bottomLeft,
              child: Container(
                height: 14,
                width: 84,
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.65),
                  borderRadius: AppRadius.smAll,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HomeRoomsSkeletonSliver extends StatelessWidget {
  const HomeRoomsSkeletonSliver({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      sliver: SliverToBoxAdapter(
        child: StaylySkeletonPulse(
          builder: (context, baseColor, subtleColor) {
            return Column(
              children: List.generate(3, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == 2 ? 0 : AppSpacing.md,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.lgAll,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm,
                            AppSpacing.sm,
                            AppSpacing.sm,
                            0,
                          ),
                          child: SizedBox(
                            height: 220,
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 82,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: baseColor,
                                          borderRadius: AppRadius.mdAll,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      flex: 18,
                                      child: Column(
                                        children: [
                                          Expanded(
                                            flex: 44,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: subtleColor,
                                                borderRadius: AppRadius.smAll,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Expanded(
                                            flex: 56,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: baseColor,
                                                borderRadius: AppRadius.smAll,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    width: 112,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: baseColor,
                                        borderRadius: AppRadius.smAll,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Container(
                                    height: 16,
                                    width: 44,
                                    decoration: BoxDecoration(
                                      color: subtleColor,
                                      borderRadius: AppRadius.smAll,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                height: 12,
                                width: 150,
                                decoration: BoxDecoration(
                                  color: subtleColor,
                                  borderRadius: AppRadius.smAll,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                height: 12,
                                width: 190,
                                decoration: BoxDecoration(
                                  color: subtleColor,
                                  borderRadius: AppRadius.smAll,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Container(
                                height: 18,
                                width: 132,
                                decoration: BoxDecoration(
                                  color: baseColor,
                                  borderRadius: AppRadius.smAll,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}
