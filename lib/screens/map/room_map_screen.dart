import 'package:app_stayly/core/config/stayly_map_config.dart';
import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/core/utils/geohash.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/providers/room/room_provider.dart';
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

class StaylyRoomMapView extends StatefulWidget {
  const StaylyRoomMapView({
    super.key,
    required this.rooms,
    required this.isLoading,
    required this.hasLoaded,
    this.errorMessage,
    this.selectedLocationId,
    this.onRetry,
    required this.onOpenRoom,
    this.bottomCardOffset = AppSpacing.lg,
  });

  final List<RoomModel> rooms;
  final bool isLoading;
  final bool hasLoaded;
  final String? errorMessage;
  final int? selectedLocationId;
  final VoidCallback? onRetry;
  final ValueChanged<RoomModel> onOpenRoom;
  final double bottomCardOffset;

  @override
  State<StaylyRoomMapView> createState() => _StaylyRoomMapViewState();
}

class _StaylyRoomMapViewState extends State<StaylyRoomMapView> {
  static const _vietnamCenter = LatLng(16.0, 106.0);
  static const _vietnamZoom = 5.5;
  static const _regionZoom = 12.0;
  static const _detailZoom = 15.0;
  static const _minZoom = 4.0;
  static const _maxZoom = 18.0;
  static const _tileErrorThreshold = 3;

  final MapController _mapController = MapController();
  bool _mapReady = false;
  int _precision = geohashPrecisionForZoom(_vietnamZoom);
  RoomModel? _selectedRoom;
  StaylyMapLayerStyle _layerStyle = StaylyMapLayerStyle.street;
  int _tileEpoch = 0;
  int _tileErrorCount = 0;
  bool _showTileErrorBanner = false;

  void _handleTileError(TileImage tile, Object error, StackTrace? stackTrace) {
    _tileErrorCount++;
    if (_tileErrorCount >= _tileErrorThreshold && !_showTileErrorBanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_showTileErrorBanner) {
          setState(() => _showTileErrorBanner = true);
        }
      });
    }
  }

  void _switchMapLayer() {
    setState(() {
      _layerStyle = _layerStyle.alternate;
      _tileEpoch++;
      _tileErrorCount = 0;
      _showTileErrorBanner = false;
    });
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    final nextZoom = (_mapController.camera.zoom + delta).clamp(
      _minZoom,
      _maxZoom,
    );
    _mapController.move(_mapController.camera.center, nextZoom);
    _syncPrecision(nextZoom);
  }

  List<LatLng> _deduplicatePoints(Iterable<LatLng> points) {
    final seen = <String>{};
    final unique = <LatLng>[];
    for (final point in points) {
      final key =
          '${point.latitude.toStringAsFixed(5)},${point.longitude.toStringAsFixed(5)}';
      if (seen.add(key)) {
        unique.add(point);
      }
    }
    return unique;
  }

  @override
  void didUpdateWidget(covariant StaylyRoomMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectedStillPresent =
        _selectedRoom != null &&
        widget.rooms.any((r) => r.id == _selectedRoom!.id);
    if (_selectedRoom != null && !selectedStillPresent) {
      _selectedRoom = null;
    }
    final roomsChanged =
        oldWidget.rooms != widget.rooms ||
        (oldWidget.isLoading && !widget.isLoading) ||
        oldWidget.selectedLocationId != widget.selectedLocationId;
    if (roomsChanged && !widget.isLoading && widget.hasLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitCameraToRooms();
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _fitCameraToRooms() {
    if (!_mapReady || widget.isLoading) return;

    final points = _deduplicatePoints([
      for (final room in widget.rooms)
        if (room.hasCoordinates) LatLng(room.viDo!, room.kinhDo!),
    ]);
    if (points.length >= 2) {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(56),
          maxZoom: 16,
        ),
      );
    } else if (points.length == 1) {
      _mapController.move(points.first, _detailZoom);
    } else {
      final center = _selectedLocationCenter();
      _mapController.move(
        center ?? _vietnamCenter,
        center != null ? _regionZoom : _vietnamZoom,
      );
    }
    _syncPrecision(_mapController.camera.zoom);
  }

  LatLng? _selectedLocationCenter() {
    final id = widget.selectedLocationId;
    if (id == null) return null;
    final locations =
        Provider.of<LocationProvider?>(context, listen: false)?.locations ??
        const <LocationModel>[];
    for (final location in locations) {
      if (location.id == id && location.hasCoordinates) {
        return LatLng(location.viDoTrungTam!, location.kinhDoTrungTam!);
      }
    }
    return null;
  }

  void _syncPrecision(double zoom) {
    final precision = geohashPrecisionForZoom(zoom);
    if (precision != _precision && mounted) {
      setState(() => _precision = precision);
    }
  }

  void _onClusterTap(RoomCluster cluster) {
    if (cluster.isSingle) {
      setState(() => _selectedRoom = cluster.rooms.first);
      return;
    }
    final uniquePoints = _deduplicatePoints([
      for (final room in cluster.rooms) LatLng(room.viDo!, room.kinhDo!),
    ]);
    if (uniquePoints.length >= 2 && _mapController.camera.zoom < _detailZoom) {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: uniquePoints,
          padding: const EdgeInsets.all(80),
          maxZoom: _detailZoom + 1,
        ),
      );
      _syncPrecision(_mapController.camera.zoom);
      return;
    }
    _showClusterSheet(cluster);
  }

  void _showClusterSheet(RoomCluster cluster) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                '${cluster.rooms.length} chỗ ở tại khu vực này',
                style: AppTypography.heading3,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final room in cluster.rooms)
              ListTile(
                leading: StaylyNetworkImage(
                  imageUrl: room.anhDaiDien,
                  width: 56,
                  height: 56,
                  borderRadius: AppRadius.mdAll,
                  backgroundColor: AppColors.primaryTint,
                  fallbackIcon: Icons.home_rounded,
                  fallbackIconSize: 24,
                  semanticLabel: 'Ảnh ${room.tenPhong}',
                ),
                title: Text(
                  room.tenPhong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  room.isHotel && room.hasActiveRoomTypes
                      ? 'Từ ${formatVnd(room.effectiveNightlyPrice)} / đêm'
                      : '${formatVnd(room.effectiveNightlyPrice)} / đêm',
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onOpenRoom(room);
                },
              ),
          ],
        ),
      ),
    );
  }

  Marker _buildMarker(RoomCluster cluster) {
    final point = LatLng(cluster.latitude, cluster.longitude);
    if (cluster.isSingle) {
      final room = cluster.rooms.first;
      final displayPrice = room.effectiveNightlyPrice;
      return Marker(
        point: point,
        width: 96,
        height: 36,
        child: _PriceMarker(
          label: formatCompactVnd(displayPrice),
          semanticLabel: '${room.tenPhong}, ${formatVnd(displayPrice)} mỗi đêm',
          isSelected: _selectedRoom?.id == room.id,
          onTap: () => _onClusterTap(cluster),
        ),
      );
    }
    return Marker(
      point: point,
      width: 52,
      height: 52,
      child: _ClusterMarker(
        count: cluster.rooms.length,
        onTap: () => _onClusterTap(cluster),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clusters = clusterRoomsByGeohash(widget.rooms, _precision);
    final error = widget.errorMessage;
    final isLoaded = widget.hasLoaded && !widget.isLoading;
    final total = widget.rooms.length;
    final shown = clusters.fold<int>(0, (sum, c) => sum + c.rooms.length);
    final notice = !isLoaded || error != null
        ? null
        : total == 0
        ? 'Không có phòng nào khớp với tìm kiếm của bạn.'
        : shown == 0
        ? 'Có $total phòng phù hợp nhưng chưa phòng nào được thêm tọa độ, nên chưa hiện trên bản đồ.'
        : shown < total
        ? '${total - shown}/$total phòng chưa được thêm tọa độ nên không hiện trên bản đồ.'
        : null;

    return Column(
      children: [
        SizedBox(
          height: 2,
          child: widget.isLoading
              ? const LinearProgressIndicator(minHeight: 2)
              : null,
        ),
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _vietnamCenter,
                  initialZoom: _vietnamZoom,
                  minZoom: _minZoom,
                  maxZoom: _maxZoom,
                  backgroundColor: staylyMapCanvasBackgroundColor,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () {
                    _mapReady = true;
                    _fitCameraToRooms();
                  },
                  onPositionChanged: (camera, _) => _syncPrecision(camera.zoom),
                  onTap: (_, _) {
                    if (_selectedRoom != null) {
                      setState(() => _selectedRoom = null);
                    }
                  },
                ),
                children: [
                  buildStaylyTileLayer(
                    key: ValueKey(
                      'stayly_map_tiles_${_layerStyle.name}_$_tileEpoch',
                    ),
                    style: _layerStyle,
                    errorTileCallback: _handleTileError,
                  ),
                  MarkerLayer(markers: clusters.map(_buildMarker).toList()),
                  buildStaylyMapAttribution(style: _layerStyle),
                ],
              ),
              if (error != null)
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: _MapNotice(
                    icon: Icons.error_outline_rounded,
                    message: error,
                    actionLabel: widget.onRetry != null ? 'Thử lại' : null,
                    onAction: widget.onRetry,
                  ),
                )
              else if (_showTileErrorBanner)
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: _MapNotice(
                    icon: Icons.map_outlined,
                    message:
                        'Kết nối bản đồ nền đang gặp sự cố. Bạn có thể đổi sang lớp ${_layerStyle.alternate.label}.',
                    actionLabel: 'Đổi lớp nền',
                    onAction: _switchMapLayer,
                  ),
                )
              else if (notice != null)
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: _MapNotice(
                    icon: Icons.location_off_outlined,
                    message: notice,
                  ),
                ),
              Positioned(
                top: (error != null || _showTileErrorBanner || notice != null)
                    ? 72
                    : AppSpacing.sm,
                right: AppSpacing.sm,
                child: _MapControlRail(
                  currentLayerLabel: _layerStyle.label,
                  alternateLayerLabel: _layerStyle.alternate.label,
                  onSwitchLayer: _switchMapLayer,
                  onZoomIn: () => _zoomBy(1.0),
                  onZoomOut: () => _zoomBy(-1.0),
                  onRecenter: _fitCameraToRooms,
                ),
              ),
              if (_selectedRoom != null)
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: widget.bottomCardOffset,
                  child: _SelectedRoomCard(
                    room: _selectedRoom!,
                    onTap: () => widget.onOpenRoom(_selectedRoom!),
                    onClose: () => setState(() => _selectedRoom = null),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class RoomMapScreen extends StatefulWidget {
  const RoomMapScreen({super.key, this.query = const RoomSearchQuery()});

  final RoomSearchQuery query;

  @override
  State<RoomMapScreen> createState() => _RoomMapScreenState();
}

class _RoomMapScreenState extends State<RoomMapScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRooms();
    });
  }

  Future<void> _loadRooms({bool forceRefresh = false}) async {
    await context.read<RoomProvider>().fetchMapRooms(
      widget.query,
      forceRefresh: forceRefresh,
    );
  }

  void _openRoom(RoomModel room) {
    context.push('/home/room/${room.id}', extra: room);
  }

  @override
  Widget build(BuildContext context) {
    final roomProvider = context.watch<RoomProvider>();
    final isLoaded = roomProvider.hasLoadedMap && !roomProvider.isLoadingMap;
    final total = roomProvider.mapRooms.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Bản đồ kết quả tìm kiếm',
        subtitle: isLoaded ? '$total phòng phù hợp' : 'Đang tải phòng…',
      ),
      body: StaylyRoomMapView(
        rooms: roomProvider.mapRooms,
        isLoading: roomProvider.isLoadingMap,
        hasLoaded: roomProvider.hasLoadedMap,
        errorMessage: roomProvider.mapErrorMessage,
        selectedLocationId: widget.query.viTriId,
        onRetry: () => _loadRooms(forceRefresh: true),
        onOpenRoom: _openRoom,
      ),
    );
  }
}

class _PriceMarker extends StatelessWidget {
  const _PriceMarker({
    required this.label,
    required this.semanticLabel,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.textPrimary : AppColors.primary,
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: AppColors.surface, width: 1.5),
              boxShadow: AppShadows.card,
            ),
            child: Text(
              label,
              maxLines: 1,
              style: AppTypography.caption.copyWith(
                color: AppColors.surface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClusterMarker extends StatelessWidget {
  const _ClusterMarker({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Cụm $count chỗ ở, chạm để xem',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surface, width: 3),
            boxShadow: AppShadows.card,
          ),
          child: Text(
            '$count',
            style: AppTypography.body.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedRoomCard extends StatelessWidget {
  const _SelectedRoomCard({
    required this.room,
    required this.onTap,
    required this.onClose,
  });

  final RoomModel room;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final hasRating = room.soLuongDanhGia > 0 && room.diemDanhGia != null;
    final displayPrice = room.effectiveNightlyPrice;
    final priceText = (room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ ${formatVnd(displayPrice)}'
        : formatVnd(displayPrice);
    final images = room.danhSachHinhAnhTrinhBay;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      elevation: 6,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: StaylyHorizontalPhotoStrip(
                images: images,
                roomTitle: room.tenPhong,
                height: 128,
                horizontalPadding: 8,
                outerRadius: 12,
                tileRadius: 10,
                enableBentoMosaic: false,
                enableHorizontalScroll: true,
                showPhotoCountBadge: true,
                topLeftOverlay: Material(
                  color: Colors.black.withValues(alpha: 0.58),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onClose,
                    child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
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
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          room.tenPhong,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (room.id > 0) ...[
                        const SizedBox(width: 6),
                        FavoriteButton(
                          roomId: room.id,
                          room: room,
                          size: 20,
                          showBackground: false,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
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
                      if (hasRating) ...[
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${room.diemDanhGia!.toStringAsFixed(1)} (${room.soLuongDanhGia})',
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapNotice extends StatelessWidget {
  const _MapNotice({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.mdAll,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(message, style: AppTypography.caption)),
            if (actionLabel != null && onAction != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}

class _MapControlRail extends StatelessWidget {
  const _MapControlRail({
    required this.currentLayerLabel,
    required this.alternateLayerLabel,
    required this.onSwitchLayer,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onRecenter,
  });

  final String currentLayerLabel;
  final String alternateLayerLabel;
  final VoidCallback onSwitchLayer;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onRecenter;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.mdAll,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MapRailButton(
              icon: Icons.layers_outlined,
              tooltip:
                  'Đổi sang $alternateLayerLabel (đang dùng $currentLayerLabel)',
              onTap: onSwitchLayer,
            ),
            const SizedBox(
              width: 38,
              child: Divider(height: 1, color: AppColors.border),
            ),
            _MapRailButton(
              icon: Icons.add_rounded,
              tooltip: 'Phóng to bản đồ',
              onTap: onZoomIn,
            ),
            const SizedBox(
              width: 38,
              child: Divider(height: 1, color: AppColors.border),
            ),
            _MapRailButton(
              icon: Icons.remove_rounded,
              tooltip: 'Thu nhỏ bản đồ',
              onTap: onZoomOut,
            ),
            const SizedBox(
              width: 38,
              child: Divider(height: 1, color: AppColors.border),
            ),
            _MapRailButton(
              icon: Icons.my_location_rounded,
              tooltip: 'Căn giữa các phòng',
              onTap: onRecenter,
            ),
          ],
        ),
      ),
    );
  }
}

class _MapRailButton extends StatelessWidget {
  const _MapRailButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}
