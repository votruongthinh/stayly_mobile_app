import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/core/utils/formatters.dart';
import 'package:app_stayly/models/favorite/favorite_model.dart';
import 'package:app_stayly/models/room/room_model.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_state_views.dart';
import 'package:app_stayly/widgets/favorite/favorite_button.dart';
import 'package:app_stayly/widgets/room/room_image_gallery.dart';
import 'package:flutter/material.dart';

class FavoriteCard extends StatelessWidget {
  const FavoriteCard({super.key, required this.favorite, required this.onTap});

  final FavoriteModel favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final room = favorite.phong;
    final title = room?.tenPhong ?? 'Phòng lưu trú';
    final price = room?.giaTien ?? 0;
    final formattedPrice = formatVnd(price);
    final displayPrice =
        (room != null && room.isHotel && room.hasActiveRoomTypes)
        ? 'Từ $formattedPrice'
        : formattedPrice;

    return Semantics(
      button: true,
      label: '$title, $displayPrice mỗi đêm',
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _FavoritePhotos(
                  room: room,
                  title: title,
                  displayPrice: displayPrice,
                  onTap: onTap,
                ),
                _FavoriteInfo(favorite: favorite, title: title),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FavoriteSkeletonList extends StatelessWidget {
  const FavoriteSkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, _) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: SizedBox(
                height: 196,
                child: Row(
                  children: [
                    Expanded(
                      flex: 82,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 18,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 15,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppRadius.smAll,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    height: 12,
                    width: 140,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppRadius.smAll,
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
}

class FavoriteEmptyState extends StatelessWidget {
  const FavoriteEmptyState({super.key, required this.onExplorePressed});

  final VoidCallback onExplorePressed;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 64),
        StaylyEmptyView(
          icon: Icons.favorite_border_rounded,
          title: 'Chưa có phòng yêu thích',
          description:
              'Nhấn biểu tượng trái tim trên các phòng bạn thích để lưu lại cho chuyến đi sắp tới.',
          actionLabel: 'Khám phá phòng',
          onAction: onExplorePressed,
        ),
      ],
    );
  }
}

class FavoriteErrorState extends StatelessWidget {
  const FavoriteErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 64),
        StaylyErrorView(
          title: 'Không thể tải danh sách yêu thích',
          message: message,
          onRetry: onRetry,
        ),
      ],
    );
  }
}

class _FavoritePhotos extends StatelessWidget {
  const _FavoritePhotos({
    required this.room,
    required this.title,
    required this.displayPrice,
    required this.onTap,
  });

  final RoomModel? room;
  final String title;
  final String displayPrice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final room = this.room;
    final images = room?.danhSachHinhAnhTrinhBay ?? const <String>[];
    final categoryLabel = room != null
        ? formatAccommodationTypeLabel(
            rawName: room.tenLoaiHinh,
            categoryId: room.loaiHinhId,
          )
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: StaylyHorizontalPhotoStrip(
        images: images,
        roomTitle: title,
        height: 196,
        horizontalPadding: 10,
        outerRadius: 14,
        tileRadius: 11,
        enableBentoMosaic: true,
        enableHorizontalScroll: true,
        showPhotoCountBadge: true,
        topLeftOverlay: categoryLabel != null
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.94),
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.06),
                  ),
                ),
                child: Text(
                  categoryLabel,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : null,
        bottomRightOverlay: StaylyFloatingPricePill(
          priceText: displayPrice,
          unitLabel: '/ đêm',
        ),
        onPhotoTap: (_) => onTap(),
        onOpenGallery: (idx) => showRoomImageViewer(
          context,
          images: images,
          title: title,
          initialIndex: idx,
          onViewDetail: onTap,
        ),
      ),
    );
  }
}

class _FavoriteInfo extends StatelessWidget {
  const _FavoriteInfo({required this.favorite, required this.title});

  final FavoriteModel favorite;
  final String title;

  @override
  Widget build(BuildContext context) {
    final room = favorite.phong;
    final location = room?.diaDiemHienThi ?? 'Việt Nam';
    final specs = _buildSpecsText(room);
    final rating = room?.diemDanhGia;
    final ratingCount = room?.soLuongDanhGia ?? 0;
    final hasRating = rating != null && ratingCount > 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.28,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              FavoriteButton(
                roomId: favorite.maPhong,
                room: room,
                size: 22,
                showBackground: false,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14.5,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
              ),
            ],
          ),
          if (specs.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              specs,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption,
            ),
          ],
          if (hasRating) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 15.5,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: rating.toStringAsFixed(1),
                          style: AppTypography.body.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        TextSpan(
                          text: ' ${formatStaylyRatingLabel(rating)}',
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextSpan(
                          text: ' ($ratingCount đánh giá)',
                          style: AppTypography.caption.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _buildSpecsText(RoomModel? room) {
    if (room == null) return '';
    if (room.isHotel && room.hasActiveRoomTypes) {
      return '${room.activeLoaiPhongs.length} hạng phòng${room.khach != null && room.khach! > 0 ? ' · Tối đa ${room.khach} khách/phòng' : ''}';
    }
    final specs = <String>[
      if (room.khach != null && room.khach! > 0) '${room.khach} khách',
      if (room.phongNgu != null && room.phongNgu! > 0)
        '${room.phongNgu} phòng ngủ',
      if (room.giuong != null && room.giuong! > 0) '${room.giuong} giường',
    ];
    return specs.join(' · ');
  }
}
