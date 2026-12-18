import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_svg_icon.dart';
import 'package:flutter/material.dart';

class HomeAccommodationCategory {
  const HomeAccommodationCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.svgAssetPath,
  });

  final int? id;
  final String label;
  final IconData icon;
  final String svgAssetPath;
}

const List<HomeAccommodationCategory> kHomeAccommodationCategories = [
  HomeAccommodationCategory(
    id: null,
    label: 'All',
    icon: Icons.apps_rounded,
    svgAssetPath: 'assets/svg/categories/all.svg',
  ),
  HomeAccommodationCategory(
    id: 4,
    label: 'Hotel',
    icon: Icons.apartment_rounded,
    svgAssetPath: 'assets/svg/categories/hotel.svg',
  ),
  HomeAccommodationCategory(
    id: 1,
    label: 'Apartment',
    icon: Icons.domain_rounded,
    svgAssetPath: 'assets/svg/categories/apartment.svg',
  ),
  HomeAccommodationCategory(
    id: 2,
    label: 'House',
    icon: Icons.home_rounded,
    svgAssetPath: 'assets/svg/categories/house.svg',
  ),
  HomeAccommodationCategory(
    id: 5,
    label: 'Homestay',
    icon: Icons.cottage_rounded,
    svgAssetPath: 'assets/svg/categories/homestay.svg',
  ),
  HomeAccommodationCategory(
    id: 3,
    label: 'Villa',
    icon: Icons.villa_rounded,
    svgAssetPath: 'assets/svg/categories/villa.svg',
  ),
  HomeAccommodationCategory(
    id: 6,
    label: 'Resort',
    icon: Icons.pool_rounded,
    svgAssetPath: 'assets/svg/categories/resort.svg',
  ),
];

class HomeCategoryStrip extends StatelessWidget {
  const HomeCategoryStrip({
    super.key,
    required this.selectedCategoryId,
    this.onSelect,
    this.businessTypes,
    this.showAllOption = true,
  });

  final int? selectedCategoryId;

  final ValueChanged<int?>? onSelect;
  final List<BusinessTypeModel>? businessTypes;

  final bool showAllOption;

  HomeAccommodationCategory? _presetFor(int id) {
    for (final item in kHomeAccommodationCategories) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<HomeAccommodationCategory> get _resolvedCategories {
    if (businessTypes == null || businessTypes!.isEmpty) {
      return showAllOption
          ? kHomeAccommodationCategories
          : kHomeAccommodationCategories
                .where((item) => item.id != null)
                .toList(growable: false);
    }
    return [
      if (showAllOption) kHomeAccommodationCategories.first,
      ...businessTypes!.map((type) {
        final preset = _presetFor(type.id);
        return HomeAccommodationCategory(
          id: type.id,
          label: formatAccommodationTypeLabel(
            rawName: type.tenLoai,
            categoryId: type.id,
          ),
          icon: preset?.icon ?? Icons.home_work_outlined,
          svgAssetPath: preset?.svgAssetPath ?? 'assets/svg/categories/all.svg',
        );
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final categories = _resolvedCategories;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isInteractive = onSelect != null;
    return SizedBox(
      height: 86 * textScale.clamp(1.0, 1.35),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs + 2),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = isInteractive && selectedCategoryId == category.id;
          return _HomeCategoryTile(
            category: category,
            isSelected: isSelected,
            onTap: isInteractive ? () => onSelect!(category.id) : null,
          );
        },
      ),
    );
  }
}

class _HomeCategoryTile extends StatefulWidget {
  const _HomeCategoryTile({
    required this.category,
    required this.isSelected,
    this.onTap,
  });

  final HomeAccommodationCategory category;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  State<_HomeCategoryTile> createState() => _HomeCategoryTileState();
}

class _HomeCategoryTileState extends State<_HomeCategoryTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isInteractive = widget.onTap != null;
    final isSelected = isInteractive && widget.isSelected;
    final foregroundColor = isSelected
        ? AppColors.primary
        : AppColors.textPrimary;

    final cardContent = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 92,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryTint : AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: isSelected ? null : AppShadows.card,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          StaylySvgIcon(
            assetPath: widget.category.svgAssetPath,
            size: 26,
            color: foregroundColor,
            fallbackIcon: widget.category.icon,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.category.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: isSelected ? 20 : 0,
            height: 2.5,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: AppRadius.pillAll,
            ),
          ),
        ],
      ),
    );

    if (!isInteractive) {
      return Semantics(
        button: false,
        label: 'Danh mục ${widget.category.label}',
        child: cardContent,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Danh mục ${widget.category.label}',
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.lgAll,
          child: InkWell(
            borderRadius: AppRadius.lgAll,
            onHighlightChanged: (pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            onTap: widget.onTap,
            child: cardContent,
          ),
        ),
      ),
    );
  }
}
