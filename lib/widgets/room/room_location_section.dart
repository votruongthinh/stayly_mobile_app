import 'package:app_stayly/core/config/stayly_map_config.dart';
import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/providers/location/location_provider.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:app_stayly/widgets/common/stayly_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Alias tương thích ngược trỏ tới cấu hình bản đồ đa nguồn Stayly (`stayly_map_config.dart`).
TileLayer buildOsmTileLayer({
  Key? key,
  StaylyMapLayerStyle style = StaylyMapLayerStyle.street,
  ErrorTileCallBack? errorTileCallback,
}) => buildStaylyTileLayer(
  key: key,
  style: style,
  errorTileCallback: errorTileCallback,
);

/// Alias tương thích ngược trỏ tới dòng ghi nguồn chuẩn theo lớp bản đồ Stayly.
Widget buildOsmAttribution({
  StaylyMapLayerStyle style = StaylyMapLayerStyle.street,
}) => buildStaylyMapAttribution(style: style);

class RoomLocationSection extends StatelessWidget {
  const RoomLocationSection({super.key, required this.room});

  final RoomModel room;

  LocationModel? _findLocation(LocationProvider? provider) {
    if (provider == null) return null;
    for (final item in provider.locations) {
      if (item.id == room.viTriId) return item;
    }
    return null;
  }

  String _resolveMapQuery(LocationModel? matchedLocation, String fullAddress) {
    if (room.hasExactCoordinates) {
      return '${room.viDo},${room.kinhDo}';
    }
    if (fullAddress.trim().isNotEmpty && fullAddress.trim() != 'Việt Nam') {
      return fullAddress.trim();
    }
    if (room.hasCoordinates) {
      return '${room.viDo},${room.kinhDo}';
    }
    if (matchedLocation != null && matchedLocation.hasCoordinates) {
      return '${matchedLocation.viDoTrungTam},${matchedLocation.kinhDoTrungTam}';
    }
    return fullAddress;
  }

  LatLng? _resolveMapPoint(LocationModel? matchedLocation) {
    if (room.hasCoordinates) return LatLng(room.viDo!, room.kinhDo!);
    if (matchedLocation != null && matchedLocation.hasCoordinates) {
      return LatLng(
        matchedLocation.viDoTrungTam!,
        matchedLocation.kinhDoTrungTam!,
      );
    }
    return null;
  }

  Future<void> _openGoogleMaps(
    BuildContext context, {
    required String query,
    required bool isDirections,
  }) async {
    final encoded = Uri.encodeComponent(query);
    final uri = Uri.parse(
      isDirections
          ? 'https://www.google.com/maps/dir/?api=1&destination=$encoded'
          : 'https://www.google.com/maps/search/?api=1&query=$encoded',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showStaylySnackBar(
          'Không thể mở ứng dụng Google Maps.',
          type: StaylySnackBarType.error,
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showStaylySnackBar(
        'Không thể mở Google Maps.',
        type: StaylySnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider?>(context);
    final matchedLocation = _findLocation(locationProvider);

    final fullAddress =
        room.diaChiDayDu.isNotEmpty && room.diaChiDayDu != 'Việt Nam'
        ? room.diaChiDayDu
        : (matchedLocation?.diaChiDayDu ?? 'Việt Nam');

    final imageUrl =
        (room.hinhAnhViTri != null && room.hinhAnhViTri!.trim().isNotEmpty)
        ? room.hinhAnhViTri!.trim()
        : matchedLocation?.hinhAnh?.trim();

    final subtitle =
        (matchedLocation != null && matchedLocation.soLuongPhong > 0)
        ? 'Khu vực hiện có ${matchedLocation.soLuongPhong} chỗ ở đang hoạt động trên Stayly.'
        : 'Chỗ ở tọa lạc tại khu vực ${room.tinhThanh ?? matchedLocation?.tinhThanh ?? 'Việt Nam'}.';

    final mapQuery = _resolveMapQuery(matchedLocation, fullAddress);
    final mapPoint = _resolveMapPoint(matchedLocation);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nơi bạn sẽ đến', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md - 2),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StaylyNetworkImage(
                    imageUrl: imageUrl,
                    width: 60,
                    height: 60,
                    borderRadius: AppRadius.mdAll,
                    backgroundColor: AppColors.primaryTint,
                    fallbackIcon: Icons.location_on_rounded,
                    fallbackIconSize: 28,
                    semanticLabel: 'Hình ảnh khu vực $fullAddress',
                  ),
                  const SizedBox(width: AppSpacing.md - 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullAddress,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(subtitle, style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
              if (mapPoint != null) ...[
                const SizedBox(height: AppSpacing.md - 2),
                Semantics(
                  label: 'Bản đồ vị trí $fullAddress',
                  child: ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: SizedBox(
                      height: 180,
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: mapPoint,
                          initialZoom: room.hasExactCoordinates ? 15 : 12,
                          backgroundColor: staylyMapCanvasBackgroundColor,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.none,
                          ),
                        ),
                        children: [
                          buildStaylyTileLayer(),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: mapPoint,
                                width: 40,
                                height: 40,
                                alignment: Alignment.topCenter,
                                child: const Icon(
                                  Icons.location_on_rounded,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                          buildStaylyMapAttribution(),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!room.hasExactCoordinates) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Vị trí hiển thị ước lượng theo khu vực.',
                          style: AppTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.md - 2),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openGoogleMaps(
                        context,
                        query: mapQuery,
                        isDirections: false,
                      ),
                      icon: const Icon(
                        Icons.map_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      label: const Text('Xem bản đồ'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppSizes.compactButtonHeight,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openGoogleMaps(
                        context,
                        query: mapQuery,
                        isDirections: true,
                      ),
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: const Text('Chỉ đường'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppSizes.compactButtonHeight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
