import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/widgets/search/guest_picker_sheet.dart';
import 'package:flutter/material.dart';

String formatSearchDate(DateTime date) {
  final weekday = date.weekday == DateTime.sunday
      ? 'CN'
      : 'T${date.weekday + 1}';
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$weekday, $day/$month';
}

class SearchCriteriaCard extends StatelessWidget {
  const SearchCriteriaCard({
    super.key,
    required this.controller,
    required this.hasSelectedLocation,
    required this.autofocus,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.checkIn,
    required this.checkOut,
    required this.onPickDates,
    required this.onClearDates,
    required this.guests,
    required this.onPickGuests,
    required this.onOpenMap,
    required this.onSearch,
    this.roomCount = 1,
    this.childrenAges = const [],
    this.locationSuggestions,
  });

  final TextEditingController controller;
  final bool hasSelectedLocation;
  final bool autofocus;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final VoidCallback onPickDates;
  final VoidCallback onClearDates;
  final GuestSelection guests;
  final VoidCallback onPickGuests;
  final VoidCallback onOpenMap;
  final VoidCallback onSearch;
  final int roomCount;
  final List<int> childrenAges;

  final Widget? locationSuggestions;

  int get _nightsCount {
    if (checkIn == null || checkOut == null) return 0;
    final start = DateTime(checkIn!.year, checkIn!.month, checkIn!.day);
    final end = DateTime(checkOut!.year, checkOut!.month, checkOut!.day);
    final diff = end.difference(start).inDays;
    return diff > 0 ? diff : 0;
  }

  @override
  Widget build(BuildContext context) {
    final hasDates = checkIn != null && checkOut != null;
    final nights = _nightsCount;
    final occupancy = SearchOccupancySelection.fromGuestSelection(
      guests,
      rooms: roomCount,
      childrenAges: childrenAges,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            autofocus: autofocus,
            textInputAction: TextInputAction.search,
            onChanged: onQueryChanged,
            onSubmitted: (_) => onSearch(),
            style: hasSelectedLocation
                ? AppTypography.body.copyWith(fontWeight: FontWeight.w600)
                : null,
            decoration: InputDecoration(
              hintText: 'Điểm đến hoặc tên chỗ ở',
              filled: true,
              fillColor: AppColors.surfaceSubtle,
              prefixIcon: Icon(
                hasSelectedLocation
                    ? Icons.location_on_rounded
                    : Icons.search_rounded,
                color: AppColors.primary,
              ),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      tooltip: hasSelectedLocation
                          ? 'Bỏ chọn điểm đến'
                          : 'Xóa từ khóa',
                      onPressed: onClearQuery,
                      icon: const Icon(
                        Icons.cancel_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    )
                  : null,
            ),
          ),
          if (locationSuggestions != null) ...[
            const SizedBox(height: AppSpacing.xs),
            locationSuggestions!,
          ],
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _CriteriaTile(
                  icon: Icons.login_rounded,
                  label: 'Nhận phòng',
                  value: checkIn != null
                      ? formatSearchDate(checkIn!)
                      : 'Chọn ngày',
                  isHighlighted: checkIn != null,
                  onTap: onPickDates,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _CriteriaTile(
                  icon: Icons.logout_rounded,
                  label: nights > 0 ? 'Trả phòng ($nights đêm)' : 'Trả phòng',
                  value: checkOut != null
                      ? formatSearchDate(checkOut!)
                      : 'Chọn ngày',
                  isHighlighted: checkOut != null,
                  onTap: onPickDates,
                ),
              ),
              if (hasDates)
                IconButton(
                  tooltip: 'Bỏ chọn ngày',
                  visualDensity: VisualDensity.compact,
                  onPressed: onClearDates,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _CriteriaTile(
            icon: Icons.meeting_room_outlined,
            label: 'Phòng & khách',
            value: formatOccupancySummary(occupancy),
            isHighlighted:
                roomCount > 1 ||
                guests.adults > 1 ||
                guests.children > 0 ||
                guests.pets > 0,
            onTap: onPickGuests,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Xem trên bản đồ',
                onPressed: onOpenMap,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppSizes.buttonHeight),
                  side: const BorderSide(color: AppColors.border),
                ),
                icon: const Icon(Icons.map_outlined, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onSearch,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  ),
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Tìm kiếm'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CriteriaTile extends StatelessWidget {
  const _CriteriaTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Material(
        color: isHighlighted ? AppColors.primaryTint : AppColors.surfaceSubtle,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.inputHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: isHighlighted ? AppColors.primarySoft : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 19, color: AppColors.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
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
