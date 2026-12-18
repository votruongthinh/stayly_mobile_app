import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:flutter/material.dart';

const double kSearchBudgetMin = 0;
const double kSearchBudgetMax = 10000000;
const int kSearchBudgetDivisions = 100; // Bước nhảy 100.000 VNĐ

@immutable
class BudgetRangeResult {
  const BudgetRangeResult({this.minPrice, this.maxPrice});

  final double? minPrice;
  final double? maxPrice;

  bool get isCleared => minPrice == null && maxPrice == null;
}

enum SearchSortOption {
  bestMatch('Phù hợp nhất', 'Ưu tiên phòng mới và phù hợp tìm kiếm', null),
  priceAsc('Giá thấp nhất', 'Sắp xếp từ giá thấp đến cao', 'price_asc'),
  priceDesc('Giá cao nhất', 'Sắp xếp từ giá cao đến thấp', 'price_desc'),
  ratingDesc(
    'Đánh giá cao nhất',
    'Ưu tiên điểm đánh giá trung bình & số lượt cao',
    'rating_desc',
  );

  const SearchSortOption(this.label, this.subtitle, this.apiValue);

  final String label;
  final String subtitle;
  final String? apiValue;

  static SearchSortOption fromApiValue(String? value) {
    final normalized = value?.trim();
    for (final option in SearchSortOption.values) {
      if (option.apiValue == normalized) return option;
    }
    return SearchSortOption.bestMatch;
  }
}

String formatBudgetRangeLabel(double? minPrice, double? maxPrice) {
  final start = (minPrice ?? kSearchBudgetMin).clamp(
    kSearchBudgetMin,
    kSearchBudgetMax,
  );
  final end = (maxPrice ?? kSearchBudgetMax).clamp(start, kSearchBudgetMax);
  final endText = end >= kSearchBudgetMax
      ? '${formatVnd(kSearchBudgetMax)}+'
      : formatVnd(end);
  return '${formatVnd(start)} – $endText';
}

class SearchBudgetRangeSlider extends StatelessWidget {
  const SearchBudgetRangeSlider({
    super.key,
    required this.minPrice,
    required this.maxPrice,
    required this.onChanged,
  });

  final double minPrice;
  final double maxPrice;
  final ValueChanged<RangeValues> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeStart = minPrice.clamp(kSearchBudgetMin, kSearchBudgetMax);
    final safeEnd = maxPrice.clamp(safeStart, kSearchBudgetMax);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _PriceBoundBox(
                label: 'Giá thấp nhất',
                value: formatVnd(safeStart),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                '–',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              child: _PriceBoundBox(
                label: 'Giá cao nhất',
                value: safeEnd >= kSearchBudgetMax
                    ? '${formatVnd(kSearchBudgetMax)}+'
                    : formatVnd(safeEnd),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primaryTint,
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 11,
              elevation: 2,
            ),
          ),
          child: RangeSlider(
            values: RangeValues(safeStart, safeEnd),
            min: kSearchBudgetMin,
            max: kSearchBudgetMax,
            divisions: kSearchBudgetDivisions,
            labels: RangeLabels(
              formatCompactVnd(safeStart),
              safeEnd >= kSearchBudgetMax
                  ? '${formatCompactVnd(kSearchBudgetMax)}+'
                  : formatCompactVnd(safeEnd),
            ),
            onChanged: onChanged,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatVnd(kSearchBudgetMin), style: AppTypography.caption),
            Text(
              '${formatVnd(kSearchBudgetMax)}+',
              style: AppTypography.caption,
            ),
          ],
        ),
      ],
    );
  }
}

class _PriceBoundBox extends StatelessWidget {
  const _PriceBoundBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

Future<BudgetRangeResult?> showBudgetFilterSheet(
  BuildContext context, {
  double? initialMinPrice,
  double? initialMaxPrice,
}) {
  return showModalBottomSheet<BudgetRangeResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _BudgetFilterSheet(
      initialMinPrice: initialMinPrice,
      initialMaxPrice: initialMaxPrice,
    ),
  );
}

class _BudgetFilterSheet extends StatefulWidget {
  const _BudgetFilterSheet({this.initialMinPrice, this.initialMaxPrice});

  final double? initialMinPrice;
  final double? initialMaxPrice;

  @override
  State<_BudgetFilterSheet> createState() => _BudgetFilterSheetState();
}

class _BudgetFilterSheetState extends State<_BudgetFilterSheet> {
  late double _min;
  late double _max;

  @override
  void initState() {
    super.initState();
    _min = (widget.initialMinPrice ?? kSearchBudgetMin).clamp(
      kSearchBudgetMin,
      kSearchBudgetMax,
    );
    _max = (widget.initialMaxPrice ?? kSearchBudgetMax).clamp(
      _min,
      kSearchBudgetMax,
    );
  }

  void _clear() {
    Navigator.of(context).pop(const BudgetRangeResult());
  }

  void _apply() {
    final minVal = _min > kSearchBudgetMin ? _min : null;
    final maxVal = _max < kSearchBudgetMax ? _max : null;
    Navigator.of(
      context,
    ).pop(BudgetRangeResult(minPrice: minVal, maxPrice: maxVal));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Ngân sách', style: AppTypography.heading3),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Khoảng giá mỗi đêm: ${formatBudgetRangeLabel(_min, _max)}',
              style: AppTypography.secondary.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SearchBudgetRangeSlider(
              minPrice: _min,
              maxPrice: _max,
              onChanged: (values) => setState(() {
                _min = values.start;
                _max = values.end;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _clear,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                    ),
                    child: const Text('Xóa'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _apply,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                    ),
                    child: const Text('Chọn lọc'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<SearchSortOption?> showSortRoomsSheet(
  BuildContext context, {
  required SearchSortOption selected,
}) {
  return showModalBottomSheet<SearchSortOption>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Sắp xếp theo', style: AppTypography.heading3),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ...SearchSortOption.values.map((option) {
              final isSelected = option == selected;
              return ListTile(
                key: ValueKey('sort_option_${option.name}'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.mdAll,
                ),
                tileColor: isSelected ? AppColors.primaryTint : null,
                title: Text(
                  option.label,
                  style: AppTypography.body.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(option.subtitle, style: AppTypography.caption),
                trailing: isSelected
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(option),
              );
            }),
          ],
        ),
      ),
    ),
  );
}

Future<int?> showBusinessTypeFilterSheet(
  BuildContext context, {
  required List<BusinessTypeModel> businessTypes,
  int? selectedBusinessTypeId,
}) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Loại chỗ nghỉ', style: AppTypography.heading3),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                    ),
                    tileColor: selectedBusinessTypeId == null
                        ? AppColors.primaryTint
                        : null,
                    title: Text(
                      'Tất cả loại chỗ nghỉ',
                      style: AppTypography.body.copyWith(
                        fontWeight: selectedBusinessTypeId == null
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: selectedBusinessTypeId == null
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(0),
                  ),
                  for (final type in businessTypes)
                    ListTile(
                      key: ValueKey('filter_type_${type.id}'),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
                      ),
                      tileColor: selectedBusinessTypeId == type.id
                          ? AppColors.primaryTint
                          : null,
                      title: Text(
                        formatAccommodationTypeLabel(
                          rawName: type.tenLoai,
                          categoryId: type.id,
                        ),
                        style: AppTypography.body.copyWith(
                          fontWeight: selectedBusinessTypeId == type.id
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: selectedBusinessTypeId == type.id
                          ? const Icon(
                              Icons.check_rounded,
                              color: AppColors.primary,
                            )
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(type.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
