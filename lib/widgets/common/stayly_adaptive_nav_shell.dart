import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class StaylyNavItem {
  const StaylyNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final Widget icon;
  final Widget selectedIcon;
  final int badgeCount;
}

class StaylyAdaptiveNavShell extends StatelessWidget {
  const StaylyAdaptiveNavShell({
    super.key,
    required this.body,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    required this.brandLabel,
    this.brandIcon = Icons.travel_explore_rounded,
    this.backgroundColor = AppColors.background,
  });

  final Widget body;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<StaylyNavItem> destinations;
  final String brandLabel;
  final IconData brandIcon;
  final Color backgroundColor;

  Widget _wrapBadge(Widget child, int badgeCount) {
    if (badgeCount <= 0) return child;
    return Badge.count(
      count: badgeCount,
      maxCount: 99,
      backgroundColor: AppColors.primary,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= AppBreakpoints.mediumMax;
    final extendedRail = width >= 1100;
    final textTheme = Theme.of(context).textTheme;

    if (useRail) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: AppColors.surface,
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              extended: extendedRail,
              labelType: extendedRail
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              indicatorColor: AppColors.primaryTint,
              selectedIconTheme: const IconThemeData(
                color: AppColors.primary,
                size: 24,
              ),
              unselectedIconTheme: const IconThemeData(
                color: AppColors.textSecondary,
                size: 22,
              ),
              selectedLabelTextStyle: textTheme.labelSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(
                        brandIcon,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    if (extendedRail) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        brandLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: destinations
                  .map(
                    (item) => NavigationRailDestination(
                      icon: _wrapBadge(item.icon, item.badgeCount),
                      selectedIcon: _wrapBadge(
                        item.selectedIcon,
                        item.badgeCount,
                      ),
                      label: Text(item.label),
                    ),
                  )
                  .toList(growable: false),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.border,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: body,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: DecoratedBox(
          key: const ValueKey('stayly_bottom_nav'),
          decoration: const BoxDecoration(
            borderRadius: AppRadius.pillAll,
            boxShadow: AppShadows.card,
          ),
          child: Material(
            color: AppColors.surface,
            shape: const StadiumBorder(
              side: BorderSide(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var index = 0; index < destinations.length; index++)
                    _PillNavItem(
                      item: destinations[index],
                      isSelected: index == selectedIndex,
                      badgedIcon: _wrapBadge(
                        index == selectedIndex
                            ? destinations[index].selectedIcon
                            : destinations[index].icon,
                        destinations[index].badgeCount,
                      ),
                      onTap: () => onDestinationSelected(index),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillNavItem extends StatelessWidget {
  const _PillNavItem({
    required this.item,
    required this.isSelected,
    required this.badgedIcon,
    required this.onTap,
  });

  static const Duration _iconSpringDuration = Duration(milliseconds: 320);

  final StaylyNavItem item;
  final bool isSelected;
  final Widget badgedIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.normal);
    final semanticLabel = item.badgeCount > 0
        ? '${item.label}, ${item.badgeCount} mục mới'
        : item.label;

    // Flexible luôn có mặt (flex 0 khi không chọn) để giữ nguyên cây element,
    // nhờ vậy AnimatedSize chạy được khi đổi tab.
    return Flexible(
      flex: isSelected ? 1 : 0,
      child: Semantics(
        container: true,
        button: true,
        selected: isSelected,
        label: semanticLabel,
        onTap: onTap,
        excludeSemantics: true,
        child: Tooltip(
          message: item.label,
          excludeFromSemantics: true,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.curve,
              constraints: const BoxConstraints(
                minWidth: AppSizes.minTouchTarget,
                minHeight: AppSizes.minTouchTarget,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? AppSpacing.md : AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryTint : Colors.transparent,
                borderRadius: AppRadius.pillAll,
              ),
              child: AnimatedSize(
                duration: duration,
                curve: AppMotion.curve,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1 : 0.92,
                      duration: AppMotion.of(context, _iconSpringDuration),
                      curve: Curves.easeOutBack,
                      child: IconTheme.merge(
                        data: IconThemeData(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          size: 24,
                        ),
                        child: badgedIcon,
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
