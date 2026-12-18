import 'dart:async';

import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/vietnamese_search.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/screens/search/search_date_picker_screen.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/search/guest_picker_sheet.dart';
import 'package:app_stayly/widgets/search/search_criteria_card.dart';
import 'package:app_stayly/widgets/search/search_voucher_strip.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class LocationSearchResult {
  const LocationSearchResult({
    this.location,
    required this.query,
    this.checkIn,
    this.checkOut,
    this.guests = defaultGuestSelection,
    this.rooms = 1,
    this.childrenAges = const [],
  });

  final LocationModel? location;
  final String query;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final GuestSelection guests;
  final int rooms;
  final List<int> childrenAges;

  factory LocationSearchResult.fromQuery(
    RoomSearchQuery q, {
    LocationModel? location,
  }) {
    return LocationSearchResult(
      location: location,
      query: location?.tenHienThi ?? q.locationLabel ?? q.tenPhong ?? '',
      checkIn: q.checkIn,
      checkOut: q.checkOut,
      rooms: q.roomCount,
      childrenAges: q.childrenAges,
      guests: (
        adults: q.adults,
        children: q.children,
        pets: q.minPets ?? (q.petsOnly ? 1 : 0),
      ),
    );
  }

  RoomSearchQuery mergeInto(RoomSearchQuery base) {
    final totalGuests = guests.adults + guests.children;
    final pets = guests.pets;
    final hasDates = checkIn != null && checkOut != null;
    final keyword = location == null && query.trim().isNotEmpty
        ? query.trim()
        : null;
    return base.copyWith(
      tenPhong: keyword,
      clearTenPhong: keyword == null,
      viTriId: location?.id,
      clearViTriId: location == null,
      locationLabel: location?.tenHienThi,
      clearLocationLabel: location == null,
      checkIn: checkIn,
      checkOut: checkOut,
      clearDateRange: !hasDates,
      minGuests: totalGuests > 1 ? totalGuests : null,
      clearMinGuests: totalGuests <= 1,
      petsOnly: pets > 0,
      minPets: pets > 0 ? pets : null,
      clearMinPets: pets == 0,
      roomCount: rooms,
      adults: guests.adults,
      children: guests.children,
      childrenAges: childrenAges,
    );
  }
}

class LocationSearchScreen extends StatefulWidget {
  const LocationSearchScreen({super.key, this.initialQuery = '', this.initial});

  final String initialQuery;

  final LocationSearchResult? initial;

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  late final TextEditingController _controller;
  late String _query;
  LocationModel? _selectedLocation;
  DateTime? _checkIn;
  DateTime? _checkOut;
  GuestSelection _guests = defaultGuestSelection;
  int _rooms = 1;
  List<int> _childrenAges = const [];

  Timer? _roomSuggestionDebounce;
  static const Duration _roomSuggestionDelay = Duration(milliseconds: 300);
  static const int _roomSuggestionMinChars = 2;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _selectedLocation = initial?.location;
    _checkIn = initial?.checkIn;
    _checkOut = initial?.checkOut;
    _guests = initial?.guests ?? defaultGuestSelection;
    _rooms = (initial?.rooms ?? 1).clamp(1, 10);
    _childrenAges = List<int>.unmodifiable(initial?.childrenAges ?? const []);
    _query =
        _selectedLocation?.tenHienThi ?? initial?.query ?? widget.initialQuery;
    _controller = TextEditingController(text: _query);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final locationProvider = Provider.of<LocationProvider?>(
        context,
        listen: false,
      );
      if (locationProvider != null) {
        locationProvider.fetchLocations(
          forceRefresh:
              locationProvider.locations.isEmpty && locationProvider.hasError,
        );
      }
      Provider.of<RoomProvider?>(context, listen: false)?.loadRecentSearches();
    });
  }

  @override
  void dispose() {
    _roomSuggestionDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      if (_selectedLocation != null && value != _selectedLocation!.tenHienThi) {
        _selectedLocation = null;
      }
    });
    final locationProvider = Provider.of<LocationProvider?>(
      context,
      listen: false,
    );
    if (locationProvider != null &&
        value.trim().isNotEmpty &&
        locationProvider.locations.isEmpty &&
        !locationProvider.isLoading) {
      locationProvider.fetchLocations(forceRefresh: true);
    }

    _roomSuggestionDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length >= _roomSuggestionMinChars &&
        _selectedLocation == null) {
      _roomSuggestionDebounce = Timer(_roomSuggestionDelay, () {
        if (!mounted) return;
        Provider.of<RoomProvider?>(
          context,
          listen: false,
        )?.searchRoomSuggestions(trimmed);
      });
    }
  }

  void _clearQuery() {
    _controller.clear();
    _onQueryChanged('');
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _selectLocation(LocationModel location) {
    FocusScope.of(context).unfocus();
    _roomSuggestionDebounce?.cancel();
    setState(() {
      _selectedLocation = location;
      _query = location.tenHienThi;
      _controller.text = location.tenHienThi;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  void _applyRecentSearch(
    RecentSearchEntry entry,
    List<LocationModel> allLocations,
  ) {
    FocusScope.of(context).unfocus();
    LocationModel? matchedLocation;
    if (entry.viTriId != null) {
      for (final item in allLocations) {
        if (item.id == entry.viTriId) {
          matchedLocation = item;
          break;
        }
      }
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final validDates =
        entry.checkIn != null &&
        entry.checkOut != null &&
        !entry.checkIn!.isBefore(today) &&
        entry.checkOut!.isAfter(entry.checkIn!);

    setState(() {
      _selectedLocation = matchedLocation;
      _query = matchedLocation?.tenHienThi ?? entry.query;
      _controller.text = _query;
      _checkIn = validDates ? entry.checkIn : null;
      _checkOut = validDates ? entry.checkOut : null;
      _rooms = entry.rooms.clamp(1, 10);
      _guests = (
        adults: entry.adults,
        children: entry.children,
        pets: entry.pets,
      );
      _childrenAges = List<int>.unmodifiable(entry.childrenAges);
    });
  }

  Future<void> _pickDates() async {
    final picked = await openSearchDatePicker(
      context,
      initialCheckIn: _checkIn,
      initialCheckOut: _checkOut,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _checkIn = picked.start;
      _checkOut = picked.end;
    });
  }

  Future<void> _pickGuests() async {
    final picked = await openSearchOccupancyPicker(
      context,
      initial: SearchOccupancySelection.fromGuestSelection(
        _guests,
        rooms: _rooms,
        childrenAges: _childrenAges,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _rooms = picked.rooms;
        _guests = picked.toGuestSelection();
        _childrenAges = List<int>.unmodifiable(picked.childrenAges);
      });
    }
  }

  LocationModel? _exactLocationMatch(
    String text,
    List<LocationModel> locations,
  ) {
    final normalized = normalizeVietnameseSearchText(text);
    if (normalized.isEmpty) return null;
    for (final item in locations) {
      if (normalizeVietnameseSearchText(item.tenHienThi) == normalized ||
          normalizeVietnameseSearchText(item.tenViTri) == normalized ||
          normalizeVietnameseSearchText(item.tinhThanh) == normalized) {
        return item;
      }
    }
    return null;
  }

  LocationSearchResult _buildResult() {
    final text = _query.trim();
    final location =
        _selectedLocation ??
        (text.isEmpty
            ? null
            : _exactLocationMatch(
                text,
                Provider.of<LocationProvider?>(
                      context,
                      listen: false,
                    )?.filterLocations(text) ??
                    const <LocationModel>[],
              ));
    return LocationSearchResult(
      location: location,
      query: location?.tenHienThi ?? text,
      checkIn: _checkIn,
      checkOut: _checkOut,
      guests: _guests,
      rooms: _rooms,
      childrenAges: _childrenAges,
    );
  }

  void _submitSearch() {
    final result = _buildResult();
    final label = result.query.trim();
    if (label.isNotEmpty) {
      unawaited(
        Provider.of<RoomProvider?>(context, listen: false)?.addRecentSearch(
          RecentSearchEntry(
            id: 'loc:${result.location?.id ?? ''}|q:${label.toLowerCase()}',
            query: label,
            viTriId: result.location?.id,
            checkIn: result.checkIn,
            checkOut: result.checkOut,
            rooms: result.rooms,
            adults: result.guests.adults,
            children: result.guests.children,
            childrenAges: result.childrenAges,
            pets: result.guests.pets,
            savedAt: DateTime.now(),
          ),
        ),
      );
    }
    if (context.canPop()) {
      context.pop(result);
    } else {
      context.go('/home');
    }
  }

  void _openMap() {
    final result = _buildResult();
    final totalGuests = _guests.adults + _guests.children;
    context.push(
      '/home/map',
      extra: RoomSearchQuery(
        tenPhong: result.location == null && result.query.isNotEmpty
            ? result.query
            : null,
        viTriId: result.location?.id,
        locationLabel: result.location?.tenHienThi,
        checkIn: _checkIn,
        checkOut: _checkOut,
        minGuests: totalGuests > 1 ? totalGuests : null,
        petsOnly: _guests.pets > 0,
        minPets: _guests.pets > 0 ? _guests.pets : null,
        roomCount: _rooms,
        adults: _guests.adults,
        children: _guests.children,
        childrenAges: _childrenAges,
      ),
    );
  }

  void _openRoom(RoomModel room) {
    FocusScope.of(context).unfocus();
    context.push('/home/room/${room.id}', extra: room);
  }

  Widget _buildSuggestionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        2,
        AppSpacing.xs,
        AppSpacing.xxs,
      ),
      child: Text(
        title,
        style: AppTypography.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildInlineLocationSuggestions({
    required bool isLoading,
    required String? errorMessage,
    required List<LocationModel> allLocations,
    required List<LocationModel> filteredLocations,
    required List<RoomModel> roomSuggestions,
    required VoidCallback onRetry,
  }) {
    final trimmed = _query.trim();
    final displayedLocations = filteredLocations
        .take(6)
        .toList(growable: false);

    return Container(
      key: const ValueKey('location_autocomplete_panel'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading && allLocations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Đang tải gợi ý địa điểm...',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            )
          else if (errorMessage != null && allLocations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Không thể tải gợi ý địa điểm',
                      style: AppTypography.caption,
                    ),
                  ),
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          else if (displayedLocations.isNotEmpty) ...[
            _buildSuggestionHeader('Địa điểm gợi ý'),
            ...displayedLocations.map(
              (item) => _LocationSuggestionTile(
                key: ValueKey('search_loc_${item.id}'),
                location: item,
                isSelected: item.id == _selectedLocation?.id,
                onTap: () => _selectLocation(item),
              ),
            ),
          ],
          if (roomSuggestions.isNotEmpty) ...[
            _buildSuggestionHeader('Chỗ ở gợi ý'),
            ...roomSuggestions.map(
              (room) => _RoomSuggestionTile(
                key: ValueKey('search_room_${room.id}'),
                room: room,
                onTap: () => _openRoom(room),
              ),
            ),
          ],
          InkWell(
            key: const ValueKey('search_free_text_action'),
            borderRadius: AppRadius.smAll,
            onTap: _submitSearch,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tìm kiếm theo "$trimmed"',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Nhấn để tìm theo tên chỗ nghỉ hoặc từ khóa này',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider?>(context);
    final roomProvider = Provider.of<RoomProvider?>(context);

    final isLoading = locationProvider?.isLoading ?? false;
    final errorMessage = locationProvider?.errorMessage;
    final allLocations = locationProvider?.locations ?? const <LocationModel>[];
    final recentSearches =
        roomProvider?.recentSearches ?? const <RecentSearchEntry>[];

    final isTypingDestination =
        _query.trim().isNotEmpty && _selectedLocation == null;
    final filteredLocations = isTypingDestination
        ? (locationProvider?.filterLocations(_query) ?? const <LocationModel>[])
        : const <LocationModel>[];
    final trimmedQuery = _query.trim();
    // Chỉ hiện kết quả đúng với từ khóa đang gõ để không lộ gợi ý của từ khóa cũ.
    final roomSuggestions =
        isTypingDestination &&
            trimmedQuery.length >= _roomSuggestionMinChars &&
            roomProvider?.searchSuggestionsKeyword == trimmedQuery
        ? roomProvider!.searchSuggestions.take(5).toList()
        : const <RoomModel>[];

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: StaylyAppBar(
        title: 'Tìm điểm đến & chỗ ở',
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            SearchCriteriaCard(
              controller: _controller,
              hasSelectedLocation: _selectedLocation != null,
              autofocus: _selectedLocation == null && _query.isEmpty,
              onQueryChanged: _onQueryChanged,
              onClearQuery: _clearQuery,
              locationSuggestions: isTypingDestination
                  ? _buildInlineLocationSuggestions(
                      isLoading: isLoading,
                      errorMessage: errorMessage,
                      allLocations: allLocations,
                      filteredLocations: filteredLocations,
                      roomSuggestions: roomSuggestions,
                      onRetry: () =>
                          locationProvider?.fetchLocations(forceRefresh: true),
                    )
                  : null,
              checkIn: _checkIn,
              checkOut: _checkOut,
              onPickDates: _pickDates,
              onClearDates: () => setState(() {
                _checkIn = null;
                _checkOut = null;
              }),
              guests: _guests,
              roomCount: _rooms,
              childrenAges: _childrenAges,
              onPickGuests: _pickGuests,
              onOpenMap: _openMap,
              onSearch: _submitSearch,
            ),
            if (recentSearches.isNotEmpty && _query.trim().isEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _RecentSearchesSection(
                entries: recentSearches,
                onTapEntry: (entry) => _applyRecentSearch(entry, allLocations),
                onRemoveEntry: (id) => roomProvider?.removeRecentSearch(id),
                onClearAll: () => roomProvider?.clearRecentSearches(),
              ),
            ],
            if (!isTypingDestination) ...[
              const SizedBox(height: AppSpacing.lg),
              SearchVoucherStrip(selectedViTriId: _selectedLocation?.id),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentSearchesSection extends StatelessWidget {
  const _RecentSearchesSection({
    required this.entries,
    required this.onTapEntry,
    required this.onRemoveEntry,
    required this.onClearAll,
  });

  final List<RecentSearchEntry> entries;
  final ValueChanged<RecentSearchEntry> onTapEntry;
  final ValueChanged<String> onRemoveEntry;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Tìm kiếm gần đây',
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: onClearAll,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
              child: const Text('Xóa lịch sử'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        ...entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: InkWell(
              key: ValueKey('recent_search_${entry.id}'),
              borderRadius: AppRadius.mdAll,
              onTap: () => onTapEntry(entry),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.smAll,
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        size: 19,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.query,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (entry.subtitle.isNotEmpty)
                            Text(
                              entry.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Xóa mục tìm kiếm',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onRemoveEntry(entry.id),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomSuggestionTile extends StatelessWidget {
  const _RoomSuggestionTile({
    super.key,
    required this.room,
    required this.onTap,
  });

  final RoomModel room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = room.diaDiemHienThi.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        borderRadius: AppRadius.smAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.hotel_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.tenPhong,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationSuggestionTile extends StatelessWidget {
  const _LocationSuggestionTile({
    super.key,
    required this.location,
    required this.onTap,
    this.isSelected = false,
  });

  final LocationModel location;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (location.quocGia.trim().isNotEmpty) location.quocGia.trim(),
      if (location.soLuongPhong > 0) '${location.soLuongPhong} chỗ ở',
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        borderRadius: AppRadius.smAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryTint : null,
            borderRadius: AppRadius.smAll,
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      location.tenHienThi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty)
                      Text(
                        subtitleParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.north_west_rounded,
                semanticLabel: isSelected ? 'Đang chọn' : null,
                size: isSelected ? 19 : 16,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
