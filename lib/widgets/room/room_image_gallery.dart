import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/widgets/common/stayly_horizontal_photo_strip.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:flutter/material.dart';

void showRoomImageViewer(
  BuildContext context, {
  required List<String> images,
  required String title,
  int initialIndex = 0,
  VoidCallback? onViewDetail,
  String detailActionLabel = 'Xem chi tiết phòng',
}) {
  final validImages = images
      .map((url) => url.trim())
      .where((url) => url.isNotEmpty)
      .toList(growable: false);
  if (validImages.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _FullScreenGalleryViewer(
        images: validImages,
        initialIndex: initialIndex.clamp(0, validImages.length - 1),
        roomTitle: title,
        onViewDetail: onViewDetail,
        detailActionLabel: detailActionLabel,
      ),
    ),
  );
}

class RoomImageGallery extends StatefulWidget {
  const RoomImageGallery({
    super.key,
    required this.images,
    required this.roomTitle,
    this.height = 276,
    this.horizontalPadding = AppSpacing.md,
    this.showThumbnails = true,
  });

  final List<String> images;
  final String roomTitle;
  final double height;
  final double horizontalPadding;
  final bool showThumbnails;

  @override
  State<RoomImageGallery> createState() => _RoomImageGalleryState();
}

class _RoomImageGalleryState extends State<RoomImageGallery> {
  int _selectedThumbnailIndex = 0;

  @override
  void didUpdateWidget(covariant RoomImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedThumbnailIndex >= widget.images.length &&
        widget.images.isNotEmpty) {
      _selectedThumbnailIndex = 0;
    }
  }

  void _openFullScreenGallery(BuildContext context, int initialIndex) {
    if (widget.images.isEmpty) return;
    setState(() {
      _selectedThumbnailIndex = initialIndex.clamp(0, widget.images.length - 1);
    });
    showRoomImageViewer(
      context,
      images: widget.images,
      title: widget.roomTitle,
      initialIndex: initialIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final validImages = widget.images
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
    final total = validImages.length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(
            top: widget.horizontalPadding > 0 ? AppSpacing.xs : 0,
          ),
          child: StaylyHorizontalPhotoStrip(
            images: validImages,
            roomTitle: widget.roomTitle,
            height: widget.height,
            horizontalPadding: widget.horizontalPadding,
            outerRadius: AppRadius.lg,
            tileRadius: AppRadius.md,
            enableBentoMosaic: true,
            enableHorizontalScroll: true,
            showPhotoCountBadge: true,
            showBadgeForSinglePhoto: true,
            onPhotoTap: (index) => _openFullScreenGallery(context, index),
            onOpenGallery: (index) => _openFullScreenGallery(context, index),
          ),
        ),
        if (widget.showThumbnails && total > 1)
          Container(
            height: 70,
            width: double.infinity,
            margin: const EdgeInsets.only(top: AppSpacing.xs),
            decoration: widget.horizontalPadding > 0
                ? const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  )
                : BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: AppColors.border),
                  ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.horizontalPadding > 0
                  ? widget.horizontalPadding
                  : AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: total,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final isSelected = index == _selectedThumbnailIndex;
                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: 'Xem ảnh ${index + 1}',
                  child: GestureDetector(
                    onTap: () => _openFullScreenGallery(context, index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 68,
                      decoration: BoxDecoration(
                        borderRadius:
                            AppRadius.smAll + BorderRadius.circular(2),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _GalleryImage(imageUrl: validImages[index]),
                          if (index == 0)
                            Positioned(
                              left: 4,
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Bìa',
                                  style: AppTypography.caption.copyWith(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _GalleryImage extends StatelessWidget {
  const _GalleryImage({
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String imageUrl;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return const _GalleryPlaceholder();
    }
    return StaylyNetworkImage(
      imageUrl: trimmed,
      width: double.infinity,
      height: double.infinity,
      fit: fit,
      fallbackIcon: Icons.bed_rounded,
      fallbackIconSize: 48,
      backgroundColor: AppColors.surfaceSubtle,
      semanticLabel: semanticLabel,
    );
  }
}

class _GalleryPlaceholder extends StatelessWidget {
  const _GalleryPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryTint,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bed_rounded,
            size: 56,
            color: AppColors.primary.withValues(alpha: 0.55),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Chưa có hình ảnh phòng',
            style: AppTypography.body.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenGalleryViewer extends StatefulWidget {
  const _FullScreenGalleryViewer({
    required this.images,
    required this.initialIndex,
    required this.roomTitle,
    this.onViewDetail,
    this.detailActionLabel = 'Xem chi tiết phòng',
  });

  final List<String> images;
  final int initialIndex;
  final String roomTitle;
  final VoidCallback? onViewDetail;
  final String detailActionLabel;

  @override
  State<_FullScreenGalleryViewer> createState() =>
      _FullScreenGalleryViewerState();
}

class _FullScreenGalleryViewerState extends State<_FullScreenGalleryViewer> {
  late final PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _jumpToImage(int index) {
    if (!_controller.hasClients) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.images.length;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'Đóng thư viện ảnh',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${_currentIndex + 1} / $total',
              style: AppTypography.heading3.copyWith(
                color: Colors.white,
                fontSize: 16,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (widget.roomTitle.trim().isNotEmpty)
              Text(
                widget.roomTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 11.5,
                ),
              ),
          ],
        ),
        centerTitle: true,
        actions: [
          if (widget.onViewDetail != null)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onViewDetail!();
              },
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(
                widget.detailActionLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: total,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Center(
                      child: _GalleryImage(
                        imageUrl: widget.images[index],
                        fit: BoxFit.contain,
                        semanticLabel:
                            '${widget.roomTitle} ảnh ${index + 1} trên $total',
                      ),
                    ),
                  );
                },
              ),
            ),
            if (total > 1)
              Container(
                height: 76,
                width: double.infinity,
                color: Colors.black.withValues(alpha: 0.88),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: total,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (_, index) {
                    final isSelected = index == _currentIndex;
                    return GestureDetector(
                      onTap: () => _jumpToImage(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 62,
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.smAll,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.white.withValues(alpha: 0.25),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Opacity(
                          opacity: isSelected ? 1.0 : 0.62,
                          child: _GalleryImage(imageUrl: widget.images[index]),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
