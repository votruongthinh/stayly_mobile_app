import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/location/location_search_screen.dart';
import 'package:app_stayly/screens/map/room_map_screen.dart';
import 'package:app_stayly/screens/search/search_filter_screen.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/home/home_loading_skeleton.dart';
import 'package:app_stayly/widgets/home/home_room_card.dart';
import 'package:app_stayly/widgets/search/search_filter_sheets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({
    super.key,
    this.initialQuery = const RoomSearchQuery(),
  });

  final RoomSearchQuery initialQuery;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late RoomSearchQuery _query;
  bool _isMapMode = false;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
      roomProvider?.fetchBusinessTypes();
      roomProvider?.fetchSearchResults(query: _query, forceRefresh: true);
      Provider.of<LocationProvider?>(context, listen: false)?.fetchLocations();
    });
  }

  void _applyQuery(
    RoomSearchQuery next, {
    bool forceRefresh = false,
    String? feedbackMessage,
  }) {
    setState(() => _query = next);
    final roomProvider = Provider.of<RoomProvider?>(context, listen: false);
    roomProvider?.fetchSearchResults(query: next, forceRefresh: forceRefresh);
    if (_isMapMode) {
      roomProvider?.fetchMapRooms(next, forceRefresh: forceRefresh);
    }
    if (feedbackMessage != null && mounted) {
      ScaffoldMessenger.of(context).showStaylySnackBar(
        feedbackMessage,
        duration: const Duration(seconds: 2),
      );
    }
  }

  void _toggleMapMode() {
    final nextMapMode = !_isMapMode;
    setState(() => _isMapMode = nextMapMode);
    if (nextMapMode) {
      Provider.of<RoomProvider?>(context, listen: false)?.fetchMapRooms(_query);
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop(_query);
    } else {
      context.go('/home');
    }
  }

  Future<void> _editSearchCriteria() async {
    final locations =
        Provider.of<LocationProvider?>(context, listen: false)?.locations ??
        const <LocationModel>[];
    final currentLocation = _query.viTriId != null
        ? locations.where((l) => l.id == _query.viTriId).firstOrNull
        : null;
    final result = await context.push<LocationSearchResult>(
      '/home/location-search',
      extra: LocationSearchResult.fromQuery(_query, location: currentLocation),
    );
    if (result == null || !mounted) return;
    _applyQuery(result.mergeInto(_query));
  }

  Future<void> _openAdvancedFilters() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final businessTypes =
        Provider.of<RoomProvider?>(context, listen: false)?.businessTypes ??
        const <BusinessTypeModel>[];

    final updated = await openSearchFilterScreen(
      context,
      initialQuery: _query,
      businessTypes: businessTypes,
    );
    if (updated == null || !mounted) return;
    _applyQuery(
      updated,
      feedbackMessage: updated.activeFilterCount > 0
          ? 'Đã áp dụng ${updated.activeFilterCount} bộ lọc'
          : 'Đã cập nhật danh sách phòng',
    );
  }

  Future<void> _openBudgetSheet() async {
    final result = await showBudgetFilterSheet(
      context,
      initialMinPrice: _query.minPrice,
      initialMaxPrice: _query.maxPrice,
    );
    if (result == null || !mounted) return;
    _applyQuery(
      _query.copyWith(
        minPrice: result.minPrice,
        clearMinPrice: result.minPrice == null,
        maxPrice: result.maxPrice,
        clearMaxPrice: result.maxPrice == null,
      ),
      feedbackMessage: result.isCleared
          ? 'Đã xóa lọc ngân sách'
          : 'Đã áp dụng mức giá ${formatBudgetRangeLabel(result.minPrice, result.maxPrice)}',
    );
  }

  Future<void> _openSortSheet() async {
    final current = SearchSortOption.fromApiValue(_query.sort);
    final selected = await showSortRoomsSheet(context, selected: current);
    if (selected == null || !mounted) return;
    _applyQuery(
      _query.copyWith(
        sort: selected.apiValue,
        clearSort: selected.apiValue == null,
      ),
      feedbackMessage: 'Đã sắp xếp theo: ${selected.label}',
    );
  }

  Future<void> _openBusinessTypeSheet() async {
    final types =
        Provider.of<RoomProvider?>(context, listen: false)?.businessTypes ??
        const <BusinessTypeModel>[];
    final pickedId = await showBusinessTypeFilterSheet(
      context,
      businessTypes: types,
      selectedBusinessTypeId: _query.loaiHinhId,
    );
    if (pickedId == null || !mounted) return;
    if (pickedId == 0) {
      _applyQuery(
        _query.copyWith(clearLoaiHinhId: true),
        feedbackMessage: 'Đã bỏ lọc loại chỗ nghỉ',
      );
      return;
    }
    final type = types.where((t) => t.id == pickedId).firstOrNull;
    final label = type != null
        ? formatAccommodationTypeLabel(
            rawName: type.tenLoai,
            categoryId: type.id,
          )
        : null;
    _applyQuery(
      _query.copyWith(loaiHinhId: pickedId),
      feedbackMessage: label != null ? 'Loại chỗ nghỉ: $label' : null,
    );
  }

  void _clearAllFilters() {
    _applyQuery(
      _query.clearAdvancedFilters().copyWith(clearSort: true),
      feedbackMessage: 'Đã xóa toàn bộ bộ lọc',
    );
  }

  String _resolveDestinationTitle(List<LocationModel> locations) {
    if (_query.locationLabel != null &&
        _query.locationLabel!.trim().isNotEmpty) {
      return _query.locationLabel!.trim();
    }
    if (_query.viTriId != null) {
      for (final loc in locations) {
        if (loc.id == _query.viTriId) return loc.tenHienThi;
      }
    }
    if (_query.tenPhong != null && _query.tenPhong!.trim().isNotEmpty) {
      return _query.tenPhong!.trim();
    }
    return 'Tất cả điểm đến';
  }

  String _buildCompactSubtitle() {
    final parts = <String>[];
    if (_query.hasDateRange) {
      String shortDate(DateTime d) =>
          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
      final nights = _query.nightsCount;
      parts.add(
        '${shortDate(_query.checkIn!)}–${shortDate(_query.checkOut!)}${nights > 0 ? ' ($nights đêm)' : ''}',
      );
    } else {
      parts.add('Bất kỳ ngày');
    }
    final guests = _query.totalGuestsSelected;
    if (_query.roomCount > 1) {
      parts.add('${_query.roomCount} phòng');
    }
    parts.add('$guests khách');
    return parts.join(' · ');
  }

  String _categoryLabelForRoom(RoomModel room) {
    return formatAccommodationTypeLabel(
      rawName: room.tenLoaiHinh,
      categoryId: room.loaiHinhId,
    );
  }

  void _openRoomDetail(RoomModel room) {
    context.push('/home/room/${room.id}', extra: room);
  }

  @override
  Widget build(BuildContext context) {
    final roomProvider = Provider.of<RoomProvider?>(context);
    final locationProvider = Provider.of<LocationProvider?>(context);

    final locations = locationProvider?.locations ?? const <LocationModel>[];
    final businessTypes =
        roomProvider?.businessTypes ?? const <BusinessTypeModel>[];

    final rooms = (roomProvider?.searchResults ?? const <RoomModel>[])
        .where((r) => !r.isDeleted)
        .toList(growable: false);
    final isLoading = roomProvider?.isLoadingSearchResults ?? false;
    final errorMessage = roomProvider?.searchResultsError;
    final totalMatched =
        (roomProvider != null && roomProvider.searchResultsTotalItem > 0)
        ? roomProvider.searchResultsTotalItem
        : rooms.length;

    final currentSort = SearchSortOption.fromApiValue(_query.sort);
    final selectedBusinessTypeName = _query.loaiHinhId != null
        ? formatAccommodationTypeLabel(
            rawName: businessTypes
                .where((t) => t.id == _query.loaiHinhId)
                .firstOrNull
                ?.tenLoai,
            categoryId: _query.loaiHinhId,
          )
        : null;

    final totalFilterBadge = _query.activeFilterCount;
    final hasAnyClearableFilter =
        totalFilterBadge > 0 || currentSort != SearchSortOption.bestMatch;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _CompactSearchHeader(
              title: _resolveDestinationTitle(locations),
              subtitle: _buildCompactSubtitle(),
              onBack: _handleBack,
              onEditSearch: _editSearchCriteria,
            ),
            _QuickFilterChipsBar(
              filterCount: totalFilterBadge,
              hasPriceFilter: _query.hasPriceFilter,
              priceLabel: _query.hasPriceFilter
                  ? '${formatCompactVnd(_query.minPrice ?? 0)}–${_query.maxPrice != null ? formatCompactVnd(_query.maxPrice!) : '10M+'}'
                  : 'Giá',
              sortOption: currentSort,
              businessTypeName: selectedBusinessTypeName,
              onOpenFilters: _openAdvancedFilters,
              onOpenPrice: _openBudgetSheet,
              onClearPrice: () => _applyQuery(
                _query.copyWith(clearMinPrice: true, clearMaxPrice: true),
              ),
              onOpenSort: _openSortSheet,
              onOpenBusinessType: _openBusinessTypeSheet,
              onClearBusinessType: () =>
                  _applyQuery(_query.copyWith(clearLoaiHinhId: true)),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: Stack(
                children: [
                  if (_isMapMode)
                    StaylyRoomMapView(
                      key: const ValueKey('search_results_map_view'),
                      rooms: roomProvider?.mapRooms ?? rooms,
                      isLoading: roomProvider?.isLoadingMap ?? false,
                      hasLoaded: roomProvider?.hasLoadedMap ?? false,
                      errorMessage: roomProvider?.mapErrorMessage,
                      selectedLocationId: _query.viTriId,
                      onRetry: () => roomProvider?.fetchMapRooms(
                        _query,
                        forceRefresh: true,
                      ),
                      onOpenRoom: _openRoomDetail,
                      bottomCardOffset: 78,
                    )
                  else
                    RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async {
                        await roomProvider?.fetchSearchResults(
                          query: _query,
                          forceRefresh: true,
                        );
                      },
                      child: CustomScrollView(
                        key: const ValueKey('search_results_list_view'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.sm,
                                AppSpacing.md,
                                AppSpacing.xs,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      isLoading && rooms.isEmpty
                                          ? 'Đang tìm chỗ nghỉ phù hợp...'
                                          : 'Tìm thấy $totalMatched chỗ nghỉ',
                                      style: AppTypography.body.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (hasAnyClearableFilter)
                                    TextButton(
                                      onPressed: _clearAllFilters,
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.xs,
                                        ),
                                      ),
                                      child: const Text('Xóa lọc'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          _buildResultsSliver(
                            isLoading: isLoading,
                            errorMessage: errorMessage,
                            rooms: rooms,
                            hasFilters: hasAnyClearableFilter,
                          ),
                          if (roomProvider != null &&
                              roomProvider.hasMoreSearchResults)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  0,
                                ),
                                child: OutlinedButton(
                                  onPressed:
                                      roomProvider.isLoadingMoreSearchResults
                                      ? null
                                      : roomProvider.loadMoreSearchResults,
                                  child: roomProvider.isLoadingMoreSearchResults
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          'Xem thêm chỗ nghỉ (${rooms.length}/${roomProvider.searchResultsTotalItem})',
                                        ),
                                ),
                              ),
                            ),
                          const SliverToBoxAdapter(child: SizedBox(height: 92)),
                        ],
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: AppSpacing.md,
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: _MapListTogglePill(
                          isMapMode: _isMapMode,
                          onTap: _toggleMapMode,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSliver({
    required bool isLoading,
    required String? errorMessage,
    required List<RoomModel> rooms,
    required bool hasFilters,
  }) {
    if (isLoading && rooms.isEmpty) {
      return const HomeRoomsSkeletonSliver();
    }

    if (errorMessage != null && rooms.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: StaylyErrorView(
            title: 'Không thể tải kết quả tìm kiếm',
            message: errorMessage,
            onRetry: () => _applyQuery(_query, forceRefresh: true),
          ),
        ),
      );
    }

    if (rooms.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: StaylyEmptyView(
            icon: Icons.search_off_rounded,
            svgAssetPath: 'assets/svg/states/empty_search.svg',
            title: 'Không tìm thấy chỗ nghỉ phù hợp',
            description:
                'Thử thay đổi khoảng giá, ngày lưu trú hoặc bớt một vài điều kiện lọc.',
            actionLabel: hasFilters ? 'Xóa toàn bộ bộ lọc' : 'Đổi tìm kiếm',
            onAction: hasFilters ? _clearAllFilters : _editSearchCriteria,
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = AppBreakpoints.listGridColumns(
            constraints.crossAxisExtent,
          );
          if (columns <= 1) {
            return SliverList.separated(
              itemCount: rooms.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final room = rooms[index];
                return HomeRoomCard(
                  key: ValueKey('search_result_room_${room.id}'),
                  room: room,
                  categoryLabel: _categoryLabelForRoom(room),
                  nightsCount: _query.nightsCount,
                  showAmenities: true,
                  showDetailButton: true,
                  onTap: () => _openRoomDetail(room),
                );
              },
            );
          }

          final textScale = MediaQuery.textScalerOf(
            context,
          ).scale(1.0).clamp(1.0, 1.35);

          return SliverGrid.builder(
            itemCount: rooms.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              mainAxisExtent: 234 + 210 * textScale,
            ),
            itemBuilder: (context, index) {
              final room = rooms[index];
              return HomeRoomCard(
                key: ValueKey('search_result_room_${room.id}'),
                room: room,
                categoryLabel: _categoryLabelForRoom(room),
                nightsCount: _query.nightsCount,
                showAmenities: true,
                showDetailButton: true,
                onTap: () => _openRoomDetail(room),
              );
            },
          );
        },
      ),
    );
  }
}

class _CompactSearchHeader extends StatelessWidget {
  const _CompactSearchHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.onEditSearch,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback onEditSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Quay lại',
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
            ),
          ),
          Expanded(
            child: Material(
              color: AppColors.surface,
              borderRadius: AppRadius.pillAll,
              child: InkWell(
                key: const ValueKey('compact_search_pill'),
                borderRadius: AppRadius.pillAll,
                onTap: onEditSearch,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickFilterChipsBar extends StatelessWidget {
  const _QuickFilterChipsBar({
    required this.filterCount,
    required this.hasPriceFilter,
    required this.priceLabel,
    required this.sortOption,
    required this.businessTypeName,
    required this.onOpenFilters,
    required this.onOpenPrice,
    required this.onClearPrice,
    required this.onOpenSort,
    required this.onOpenBusinessType,
    required this.onClearBusinessType,
  });

  final int filterCount;
  final bool hasPriceFilter;
  final String priceLabel;
  final SearchSortOption sortOption;
  final String? businessTypeName;
  final VoidCallback onOpenFilters;
  final VoidCallback onOpenPrice;
  final VoidCallback onClearPrice;
  final VoidCallback onOpenSort;
  final VoidCallback onOpenBusinessType;
  final VoidCallback onClearBusinessType;

  @override
  Widget build(BuildContext context) {
    final hasSort = sortOption != SearchSortOption.bestMatch;
    final hasType =
        businessTypeName != null && businessTypeName!.trim().isNotEmpty;

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 6,
        ),
        children: [
          _QuickFilterChip(
            key: const ValueKey('chip_all_filters'),
            icon: Icons.tune_rounded,
            label: filterCount > 0 ? 'Bộ lọc ($filterCount)' : 'Bộ lọc',
            isActive: filterCount > 0,
            emphasizedPrimary: filterCount > 0,
            onTap: onOpenFilters,
          ),
          const SizedBox(width: AppSpacing.xs),
          _QuickFilterChip(
            key: const ValueKey('chip_budget'),
            label: priceLabel,
            isActive: hasPriceFilter,
            onTap: onOpenPrice,
            onClear: hasPriceFilter ? onClearPrice : null,
          ),
          const SizedBox(width: AppSpacing.xs),
          _QuickFilterChip(
            key: const ValueKey('chip_sort'),
            icon: Icons.swap_vert_rounded,
            label: hasSort ? sortOption.label : 'Sắp xếp',
            isActive: hasSort,
            onTap: onOpenSort,
          ),
          const SizedBox(width: AppSpacing.xs),
          _QuickFilterChip(
            key: const ValueKey('chip_business_type'),
            label: hasType ? businessTypeName! : 'Loại chỗ nghỉ',
            isActive: hasType,
            onTap: onOpenBusinessType,
            onClear: hasType ? onClearBusinessType : null,
          ),
        ],
      ),
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    super.key,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.icon,
    this.emphasizedPrimary = false,
    this.onClear,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final IconData? icon;
  final bool emphasizedPrimary;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final bgColor = emphasizedPrimary
        ? AppColors.primary
        : (isActive ? AppColors.primaryTint : AppColors.surface);
    final fgColor = emphasizedPrimary
        ? AppColors.surface
        : (isActive ? AppColors.primary : AppColors.textPrimary);
    final borderColor = isActive ? AppColors.primary : AppColors.border;

    return Material(
      color: bgColor,
      borderRadius: AppRadius.pillAll,
      child: InkWell(
        borderRadius: AppRadius.pillAll,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(12, 0, onClear != null ? 0 : 12, 0),
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fgColor),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: fgColor,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (onClear != null)
                // Vùng chạm phủ hết chiều cao chip thay vì chỉ icon 14px.
                Semantics(
                  button: true,
                  label: 'Bỏ lọc $label',
                  child: InkResponse(
                    onTap: onClear,
                    radius: 18,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: fgColor,
                      ),
                    ),
                  ),
                )
              else if (!emphasizedPrimary) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: fgColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MapListTogglePill extends StatelessWidget {
  const _MapListTogglePill({required this.isMapMode, required this.onTap});

  final bool isMapMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.textPrimary,
      borderRadius: AppRadius.pillAll,
      elevation: 4,
      child: InkWell(
        key: const ValueKey('toggle_map_list_btn'),
        borderRadius: AppRadius.pillAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 11,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isMapMode ? Icons.view_list_rounded : Icons.map_outlined,
                size: 18,
                color: AppColors.surface,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                isMapMode ? 'Danh sách' : 'Bản đồ',
                style: AppTypography.body.copyWith(
                  color: AppColors.surface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
