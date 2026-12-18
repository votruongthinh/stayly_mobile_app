import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_sticky_action_bar.dart';
import 'package:app_stayly/widgets/search/search_filter_sheets.dart';
import 'package:flutter/material.dart';

Future<RoomSearchQuery?> openSearchFilterScreen(
  BuildContext context, {
  required RoomSearchQuery initialQuery,
  required List<BusinessTypeModel> businessTypes,
}) {
  return showModalBottomSheet<RoomSearchQuery>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => SearchFilterScreen(
        initialQuery: initialQuery,
        businessTypes: businessTypes,
        scrollController: scrollController,
      ),
    ),
  );
}

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({
    super.key,
    required this.initialQuery,
    required this.businessTypes,
    this.scrollController,
  });

  final RoomSearchQuery initialQuery;
  final List<BusinessTypeModel> businessTypes;
  final ScrollController? scrollController;

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  late RoomSearchQuery _draft;
  late bool _showAllAmenities;

  static const _bedroomChoices = <(String, int?)>[
    ('Bất kỳ', null),
    ('1+ phòng ngủ', 1),
    ('2+ phòng ngủ', 2),
    ('3+ phòng ngủ', 3),
  ];

  static const _countChoices = <int?>[null, 1, 2, 3];

  @override
  void initState() {
    super.initState();
    _draft = widget.initialQuery;
    final q = _draft;
    _showAllAmenities =
        q.fridgeOnly ||
        q.cookwareOnly ||
        q.bbqOnly ||
        q.kidsPlayOnly ||
        q.babyGearOnly;
  }

  void _update(RoomSearchQuery next) => setState(() => _draft = next);

  void _clearAll() => _update(_draft.clearAdvancedFilters());

  void _apply() => Navigator.of(context).pop(_draft);

  @override
  Widget build(BuildContext context) {
    final sliderMin = (_draft.minPrice ?? kSearchBudgetMin).clamp(
      kSearchBudgetMin,
      kSearchBudgetMax,
    );
    final sliderMax = (_draft.maxPrice ?? kSearchBudgetMax).clamp(
      sliderMin,
      kSearchBudgetMax,
    );
    final count = _draft.activeFilterCount;

    return Column(
      children: [
        _SheetHeader(
          title: count > 0 ? 'Bộ lọc ($count)' : 'Bộ lọc',
          onClose: () => Navigator.of(context).pop(),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            children: [
              _FilterSection(
                title: 'Khoảng giá mỗi đêm',
                subtitle: formatBudgetRangeLabel(sliderMin, sliderMax),
                child: SearchBudgetRangeSlider(
                  minPrice: sliderMin,
                  maxPrice: sliderMax,
                  onChanged: (values) {
                    final nextMin = values.start > kSearchBudgetMin
                        ? values.start
                        : null;
                    final nextMax = values.end < kSearchBudgetMax
                        ? values.end
                        : null;
                    _update(
                      _draft.copyWith(
                        minPrice: nextMin,
                        clearMinPrice: nextMin == null,
                        maxPrice: nextMax,
                        clearMaxPrice: nextMax == null,
                      ),
                    );
                  },
                ),
              ),
              if (widget.businessTypes.isNotEmpty)
                _BusinessTypeSection(
                  businessTypes: widget.businessTypes,
                  draft: _draft,
                  onChanged: _update,
                ),
              _FilterSection(
                title: 'Phòng ngủ',
                child: _ChipWrap(
                  children: [
                    for (final choice in _bedroomChoices)
                      StaylyFilterChip(
                        label: choice.$1,
                        selected: _draft.phongNgu == choice.$2,
                        onSelected: () => _update(
                          _draft.copyWith(
                            phongNgu: choice.$2,
                            clearPhongNgu: choice.$2 == null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _BedBathSection(draft: _draft, onChanged: _update),
              _FilterSection(
                title: 'Tiện ích chỗ nghỉ',
                child: Column(
                  children: [
                    _FilterCheckboxTile(
                      title: 'Bãi đỗ xe',
                      value: _draft.parkingOnly,
                      onChanged: (v) =>
                          _update(_draft.copyWith(parkingOnly: v)),
                    ),
                    _FilterCheckboxTile(
                      title: 'Hồ bơi',
                      value: _draft.poolOnly,
                      onChanged: (v) => _update(_draft.copyWith(poolOnly: v)),
                    ),
                  ],
                ),
              ),
              _AmenitiesSection(
                draft: _draft,
                showAll: _showAllAmenities,
                onChanged: _update,
                onShowAll: () => setState(() => _showAllAmenities = true),
              ),
            ],
          ),
        ),
        StaylyStickyActionBar(
          child: Row(
            children: [
              TextButton(
                onPressed: count > 0 ? _clearAll : null,
                child: const Text('Xóa tất cả'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('filter_apply_btn'),
                  onPressed: _apply,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  ),
                  child: Text(count > 0 ? 'Áp dụng ($count)' : 'Áp dụng'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.border,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          Row(
            children: [
              Expanded(child: Text(title, style: AppTypography.heading3)),
              IconButton(
                tooltip: 'Đóng bộ lọc',
                onPressed: onClose,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: children,
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({
    required this.title,
    this.subtitle,
    required this.child,
    this.showBottomDivider = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.cardTitle.copyWith(fontWeight: FontWeight.w700),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: AppTypography.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        child,
        if (showBottomDivider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, color: AppColors.border),
          ),
      ],
    );
  }
}

class _FilterCheckboxTile extends StatelessWidget {
  const _FilterCheckboxTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      activeColor: AppColors.primary,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.trailing,
      dense: true,
      visualDensity: VisualDensity.compact,
      title: Text(
        title,
        style: AppTypography.body.copyWith(
          fontWeight: value ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _BusinessTypeSection extends StatelessWidget {
  const _BusinessTypeSection({
    required this.businessTypes,
    required this.draft,
    required this.onChanged,
  });

  final List<BusinessTypeModel> businessTypes;
  final RoomSearchQuery draft;
  final ValueChanged<RoomSearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    return _FilterSection(
      title: 'Loại chỗ nghỉ',
      child: _ChipWrap(
        children: [
          for (final type in businessTypes)
            StaylyFilterChip(
              label: formatAccommodationTypeLabel(
                rawName: type.tenLoai,
                categoryId: type.id,
              ),
              selected: draft.loaiHinhId == type.id,
              onSelected: () => onChanged(
                draft.copyWith(
                  loaiHinhId: type.id,
                  clearLoaiHinhId: draft.loaiHinhId == type.id,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BedBathSection extends StatelessWidget {
  const _BedBathSection({required this.draft, required this.onChanged});

  final RoomSearchQuery draft;
  final ValueChanged<RoomSearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    return _FilterSection(
      title: 'Giường & phòng tắm tối thiểu',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Số giường', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xxs),
          _ChipWrap(
            children: [
              for (final n in _SearchFilterScreenState._countChoices)
                StaylyFilterChip(
                  label: n == null ? 'Bất kỳ' : '$n+ giường',
                  selected: draft.giuong == n,
                  onSelected: () => onChanged(
                    draft.copyWith(giuong: n, clearGiuong: n == null),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Phòng tắm', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xxs),
          _ChipWrap(
            children: [
              for (final n in _SearchFilterScreenState._countChoices)
                StaylyFilterChip(
                  label: n == null ? 'Bất kỳ' : '$n+ phòng tắm',
                  selected: draft.phongTam == n,
                  onSelected: () => onChanged(
                    draft.copyWith(phongTam: n, clearPhongTam: n == null),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AmenitiesSection extends StatelessWidget {
  const _AmenitiesSection({
    required this.draft,
    required this.showAll,
    required this.onChanged,
    required this.onShowAll,
  });

  final RoomSearchQuery draft;
  final bool showAll;
  final ValueChanged<RoomSearchQuery> onChanged;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final amenities = <(String, bool, RoomSearchQuery Function(bool))>[
      ('Wi-Fi', draft.wifiOnly, (v) => draft.copyWith(wifiOnly: v)),
      ('Điều hòa', draft.acOnly, (v) => draft.copyWith(acOnly: v)),
      ('Bếp nấu ăn', draft.kitchenOnly, (v) => draft.copyWith(kitchenOnly: v)),
      ('TV', draft.tvOnly, (v) => draft.copyWith(tvOnly: v)),
      ('Máy giặt', draft.washerOnly, (v) => draft.copyWith(washerOnly: v)),
      ('Tiện nghi là/ủi', draft.ironOnly, (v) => draft.copyWith(ironOnly: v)),
    ];
    final moreAmenities = <(String, bool, RoomSearchQuery Function(bool))>[
      ('Tủ lạnh', draft.fridgeOnly, (v) => draft.copyWith(fridgeOnly: v)),
      (
        'Dụng cụ nấu ăn',
        draft.cookwareOnly,
        (v) => draft.copyWith(cookwareOnly: v),
      ),
      ('Khu nướng BBQ', draft.bbqOnly, (v) => draft.copyWith(bbqOnly: v)),
      (
        'Khu vui chơi trẻ em',
        draft.kidsPlayOnly,
        (v) => draft.copyWith(kidsPlayOnly: v),
      ),
      (
        'Nôi, ghế ăn trẻ em',
        draft.babyGearOnly,
        (v) => draft.copyWith(babyGearOnly: v),
      ),
    ];

    Widget checkbox((String, bool, RoomSearchQuery Function(bool)) item) =>
        _FilterCheckboxTile(
          title: item.$1,
          value: item.$2,
          onChanged: (v) => onChanged(item.$3(v)),
        );
    return _FilterSection(
      title: 'Tiện nghi trong phòng',
      showBottomDivider: false,
      child: Column(
        children: [
          ...amenities.map(checkbox),
          if (showAll)
            ...moreAmenities.map(checkbox)
          else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onShowAll,
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('Xem thêm tiện ích'),
              ),
            ),
        ],
      ),
    );
  }
}
