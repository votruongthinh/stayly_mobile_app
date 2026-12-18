import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/admin/admin_rooms_provider.dart';
import 'package:app_stayly/providers/auth/auth_provider.dart';
import 'package:app_stayly/screens/admin/admin_reviews_screen.dart';
import 'package:app_stayly/widgets/admin/admin_common_widgets.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_buttons.dart';
import 'package:app_stayly/widgets/common/stayly_confirm_dialog.dart';
import 'package:app_stayly/widgets/common/stayly_data_card.dart';
import 'package:app_stayly/widgets/common/stayly_filter_chip.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_pagination.dart';
import 'package:app_stayly/widgets/common/stayly_search_bar.dart';
import 'package:app_stayly/widgets/common/stayly_segmented_tabs.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/common/stayly_status_badge.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class AdminRoomsScreen extends StatefulWidget {
  const AdminRoomsScreen({super.key, this.initialStatus, this.initialTab});

  final String? initialStatus;
  final String? initialTab;

  @override
  State<AdminRoomsScreen> createState() => _AdminRoomsScreenState();
}

class _AdminRoomsScreenState extends State<AdminRoomsScreen> {
  final TextEditingController _roomSearchController = TextEditingController();
  final TextEditingController _locationSearchController =
      TextEditingController();
  late int _segmentIndex;

  int _resolveSegment(String? tab) {
    final normalized = (tab ?? '').trim().toLowerCase();
    if (normalized == 'locations' || normalized == 'location') return 1;
    if (normalized == 'reviews' || normalized == 'review') return 2;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _segmentIndex = _resolveSegment(widget.initialTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<AdminRoomsProvider?>(context, listen: false);
      if (provider == null) return;
      if (widget.initialStatus != null && widget.initialStatus!.isNotEmpty) {
        if (_segmentIndex != 0) setState(() => _segmentIndex = 0);
        provider.setRoomStatusFilter(widget.initialStatus!);
      } else if (_segmentIndex == 1) {
        if (!provider.hasLoadedLocations) provider.loadLocations();
      } else if (!provider.hasLoadedRooms) {
        provider.loadRooms();
      }
    });
  }

  @override
  void didUpdateWidget(covariant AdminRoomsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null &&
        widget.initialTab!.isNotEmpty) {
      final next = _resolveSegment(widget.initialTab);
      if (next != _segmentIndex) {
        setState(() => _segmentIndex = next);
        _ensureSegmentLoaded(next);
      }
    }
    if (widget.initialStatus != oldWidget.initialStatus &&
        widget.initialStatus != null &&
        widget.initialStatus!.isNotEmpty) {
      if (_segmentIndex != 0) setState(() => _segmentIndex = 0);
      Provider.of<AdminRoomsProvider?>(
        context,
        listen: false,
      )?.setRoomStatusFilter(widget.initialStatus!);
    }
  }

  @override
  void dispose() {
    _roomSearchController.dispose();
    _locationSearchController.dispose();
    super.dispose();
  }

  void _ensureSegmentLoaded(int index) {
    final provider = Provider.of<AdminRoomsProvider?>(context, listen: false);
    if (provider == null) return;
    if (index == 0 && !provider.hasLoadedRooms) {
      provider.loadRooms();
    } else if (index == 1 && !provider.hasLoadedLocations) {
      provider.loadLocations();
    }
  }

  Future<void> _openLocationSheet(
    AdminRoomsProvider provider, {
    LocationModel? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) =>
          _AdminLocationFormSheet(provider: provider, existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AdminRoomsProvider?>(context);

    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      appBar: StaylyAppBar(
        title: 'Phòng & Đánh giá',
        automaticallyImplyLeading: false,
        actions: [
          if (provider != null && _segmentIndex == 1)
            TextButton.icon(
              onPressed: provider.isSubmitting
                  ? null
                  : () => _openLocationSheet(provider),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Thêm'),
            ),
        ],
      ),
      body: provider == null && _segmentIndex != 2
          ? const StaylyLoadingView(message: 'Đang khởi tạo dữ liệu phòng...')
          : provider != null && provider.isUnauthorized && _segmentIndex != 2
          ? StaylyUnauthorizedView(
              onAction: () => context.read<AuthProvider>().logout(),
            )
          : AdminResponsiveContainer(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: StaylySegmentedTabs(
                      labels: const ['Phòng', 'Địa điểm', 'Đánh giá'],
                      selectedIndex: _segmentIndex,
                      onChanged: (next) {
                        if (_segmentIndex == next) return;
                        setState(() => _segmentIndex = next);
                        _ensureSegmentLoaded(next);
                      },
                    ),
                  ),
                  Expanded(
                    child: _segmentIndex == 0
                        ? _RoomsListTab(
                            provider: provider!,
                            searchController: _roomSearchController,
                          )
                        : _segmentIndex == 1
                        ? _LocationsListTab(
                            provider: provider!,
                            searchController: _locationSearchController,
                            onEditLocation: (loc) =>
                                _openLocationSheet(provider, existing: loc),
                          )
                        : const AdminReviewsScreen(embedded: true),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RoomsListTab extends StatelessWidget {
  const _RoomsListTab({required this.provider, required this.searchController});

  final AdminRoomsProvider provider;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaylySearchBar(
                controller: searchController,
                hintText: 'Tìm theo tên phòng...',
                onSubmitted: provider.setRoomSearch,
                onClear: () => provider.setRoomSearch(''),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    StaylyFilterChip(
                      label: 'Tất cả',
                      selected: provider.roomStatusFilter == 'all',
                      onSelected: () => provider.setRoomStatusFilter('all'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Chờ duyệt',
                      selected: provider.roomStatusFilter == 'pending',
                      onSelected: () => provider.setRoomStatusFilter('pending'),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StaylyFilterChip(
                      label: 'Đã duyệt',
                      selected: provider.roomStatusFilter == 'approved',
                      onSelected: () =>
                          provider.setRoomStatusFilter('approved'),
                    ),
                    // Không có chip "Từ chối": Backend chưa có thao tác từ chối phòng nên nhóm này luôn rỗng.
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !provider.hasLoadedRooms && provider.isLoadingRooms
              ? const StaylyLoadingView(message: 'Đang tải danh sách phòng...')
              : provider.roomsError != null && !provider.hasLoadedRooms
              ? StaylyErrorView(
                  message: provider.roomsError!,
                  onRetry: () => provider.loadRooms(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadRooms(forceRefresh: true),
                  child: provider.rooms.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.home_work_outlined,
                              title: 'Không có phòng lưu trú phù hợp',
                              description:
                                  'Thử xóa bộ lọc trạng thái hoặc nhập tên phòng khác.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadRooms(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.rooms.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.rooms.length) {
                              return StaylyPagination(
                                page: provider.roomPage,
                                totalPage: provider.roomTotalPage,
                                isLoading: provider.isLoadingRooms,
                                onPageChanged: (page) => provider.loadRooms(
                                  page: page,
                                  forceRefresh: true,
                                ),
                              );
                            }
                            final room = provider.rooms[index];
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: _AdminRoomGalleryCard(
                                room: room,
                                onTap: () =>
                                    context.go('/admin/rooms/${room.id}'),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _AdminRoomGalleryCard extends StatelessWidget {
  const _AdminRoomGalleryCard({required this.room, required this.onTap});

  final RoomModel room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final images = room.danhSachHinhAnhTrinhBay;
    final priceText = (room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ ${formatVnd(room.giaTien)}'
        : formatVnd(room.giaTien);

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: StaylyHorizontalPhotoStrip(
                  images: images,
                  roomTitle: room.tenPhong,
                  height: 152,
                  horizontalPadding: 10,
                  outerRadius: 12,
                  tileRadius: 10,
                  enableBentoMosaic: true,
                  enableHorizontalScroll: true,
                  showPhotoCountBadge: true,
                  topLeftOverlay: StaylyStatusBadge.fromRoomStatus(
                    room.trangThai,
                  ),
                  bottomRightOverlay: StaylyFloatingPricePill(
                    priceText: priceText,
                    unitLabel: '/ đêm',
                    compact: true,
                  ),
                  onPhotoTap: (_) => onTap(),
                  onOpenGallery: (idx) => showRoomImageViewer(
                    context,
                    images: images,
                    title: room.tenPhong,
                    initialIndex: idx,
                    onViewDetail: onTap,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.tenPhong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            room.diaDiemHienThi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Phòng #${room.id} • ${formatVnd(room.giaTien)}/đêm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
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
}

class _LocationsListTab extends StatelessWidget {
  const _LocationsListTab({
    required this.provider,
    required this.searchController,
    required this.onEditLocation,
  });

  final AdminRoomsProvider provider;
  final TextEditingController searchController;
  final ValueChanged<LocationModel> onEditLocation;

  Future<void> _confirmDelete(BuildContext context, LocationModel loc) async {
    final confirm = await StaylyConfirmDialog.show(
      context,
      title: 'Xóa địa điểm "${loc.tenViTri}"',
      message:
          'Địa điểm này sẽ bị xóa mềm nếu không còn phòng hoạt động liên kết.',
      confirmLabel: 'Xóa địa điểm',
      isDestructive: true,
    );
    if (confirm?.confirmed != true || !context.mounted) return;
    final res = await provider.deleteLocation(loc.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: StaylySearchBar(
            controller: searchController,
            hintText: 'Tìm theo tên vị trí...',
            onSubmitted: provider.setLocationSearch,
            onClear: () => provider.setLocationSearch(''),
          ),
        ),
        Expanded(
          child: !provider.hasLoadedLocations && provider.isLoadingLocations
              ? const StaylyLoadingView(
                  message: 'Đang tải danh sách địa điểm...',
                )
              : provider.locationsError != null && !provider.hasLoadedLocations
              ? StaylyErrorView(
                  message: provider.locationsError!,
                  onRetry: () => provider.loadLocations(forceRefresh: true),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadLocations(forceRefresh: true),
                  child: provider.locations.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            StaylyEmptyView(
                              icon: Icons.location_off_outlined,
                              title: 'Chưa có địa điểm',
                              description:
                                  'Nhấn Thêm ở góc trên để tạo địa điểm mới.',
                              actionLabel: 'Tải lại',
                              onAction: () =>
                                  provider.loadLocations(forceRefresh: true),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.lg,
                          ),
                          itemCount: provider.locations.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.locations.length) {
                              return StaylyPagination(
                                page: provider.locationPage,
                                totalPage: provider.locationTotalPage,
                                isLoading: provider.isLoadingLocations,
                                onPageChanged: (page) => provider.loadLocations(
                                  page: page,
                                  forceRefresh: true,
                                ),
                              );
                            }
                            final loc = provider.locations[index];
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: StaylyDataCard(
                                leading: StaylyNetworkImage(
                                  imageUrl: loc.hinhAnh,
                                  width: 56,
                                  height: 56,
                                  borderRadius: AppRadius.mdAll,
                                  fallbackIcon: Icons.location_on_outlined,
                                ),
                                title: loc.tenHienThi,
                                subtitle: loc.diaChiDayDu,
                                caption:
                                    'ID #${loc.id} • ${loc.soLuongPhong} phòng đang hoạt động\n${loc.hasCoordinates ? 'Tọa độ: ${loc.viDoTrungTam!.toStringAsFixed(4)}, ${loc.kinhDoTrungTam!.toStringAsFixed(4)}' : 'Chưa có tọa độ'}',
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Chỉnh sửa địa điểm',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => onEditLocation(loc),
                                    ),
                                    IconButton(
                                      tooltip: 'Xóa địa điểm',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                      ),
                                      onPressed: () =>
                                          _confirmDelete(context, loc),
                                    ),
                                  ],
                                ),
                                onTap: () => onEditLocation(loc),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    );
  }
}

class _AdminLocationFormSheet extends StatefulWidget {
  const _AdminLocationFormSheet({required this.provider, this.existing});

  final AdminRoomsProvider provider;
  final LocationModel? existing;

  @override
  State<_AdminLocationFormSheet> createState() =>
      _AdminLocationFormSheetState();
}

class _AdminLocationFormSheetState extends State<_AdminLocationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _provinceCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _latCtrl;
  late final TextEditingController _lngCtrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.tenViTri ?? '');
    _provinceCtrl = TextEditingController(text: existing?.tinhThanh ?? '');
    _countryCtrl = TextEditingController(text: existing?.quocGia ?? 'Việt Nam');
    final hasCoords = existing?.hasCoordinates ?? false;
    _latCtrl = TextEditingController(
      text: hasCoords ? existing!.viDoTrungTam.toString() : '',
    );
    _lngCtrl = TextEditingController(
      text: hasCoords ? existing!.kinhDoTrungTam.toString() : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _provinceCtrl.dispose();
    _countryCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  /// Bàn phím số tiếng Việt có thể gõ dấu phẩy thập phân.
  static double? _parseCoord(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  String? _validateCoord(String? value, {required double limit}) {
    final raw = (value ?? '').trim();
    final isLatitude = limit == 90;
    final other = (isLatitude ? _lngCtrl : _latCtrl).text.trim();
    final label = isLatitude ? 'Vĩ độ' : 'Kinh độ';
    if (raw.isEmpty) {
      // Bản đồ cần đủ cả 2 giá trị: nhập một thì bắt buộc nhập cái còn lại.
      return other.isEmpty ? null : 'Vui lòng nhập $label';
    }
    final parsed = _parseCoord(raw);
    if (parsed == null) return '$label phải là số';
    if (parsed < -limit || parsed > limit) {
      return '$label phải từ -${limit.toInt()} đến ${limit.toInt()}';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final viDo = _parseCoord(_latCtrl.text);
    final kinhDo = _parseCoord(_lngCtrl.text);
    final res = widget.existing == null
        ? await widget.provider.createLocation(
            tenViTri: _nameCtrl.text.trim(),
            tinhThanh: _provinceCtrl.text.trim(),
            quocGia: _countryCtrl.text.trim(),
            viDo: viDo,
            kinhDo: kinhDo,
          )
        : await widget.provider.updateLocation(
            widget.existing!.id,
            tenViTri: _nameCtrl.text.trim(),
            tinhThanh: _provinceCtrl.text.trim(),
            quocGia: _countryCtrl.text.trim(),
            viDo: viDo,
            kinhDo: kinhDo,
          );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showStaylySnackBar(
      res.message,
      type: res.ok ? StaylySnackBarType.success : StaylySnackBarType.error,
    );
    if (res.ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEdit ? 'Chỉnh sửa địa điểm' : 'Thêm địa điểm mới',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên khu vực / quận',
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Vui lòng nhập tên vị trí' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _provinceCtrl,
              decoration: const InputDecoration(labelText: 'Tỉnh / Thành phố'),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? 'Vui lòng nhập tỉnh/thành phố'
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _countryCtrl,
              decoration: const InputDecoration(labelText: 'Quốc gia'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Vui lòng nhập quốc gia' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Vĩ độ (latitude)',
                      hintText: 'VD: 16.0544',
                    ),
                    validator: (v) => _validateCoord(v, limit: 90),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kinh độ (longitude)',
                      hintText: 'VD: 108.2022',
                    ),
                    validator: (v) => _validateCoord(v, limit: 180),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Tọa độ trung tâm giúp bản đồ mở đúng khu vực. Có thể lấy từ Google Maps.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            StaylyPrimaryButton(
              label: isEdit ? 'Lưu thay đổi' : 'Tạo địa điểm',
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
