import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:flutter/material.dart';

enum PhotoStripBlockType {
  fullSingle,

  hero,

  peekSingle,

  bentoPair,

  trailingSingle,
}

class PhotoStripBlock {
  const PhotoStripBlock._({
    required this.type,
    required this.primaryIndex,
    this.secondaryIndex,
    this.topFlex = 50,
    this.bottomFlex = 50,
  });

  const PhotoStripBlock.fullSingle(int index)
    : this._(type: PhotoStripBlockType.fullSingle, primaryIndex: index);

  const PhotoStripBlock.hero(int index)
    : this._(type: PhotoStripBlockType.hero, primaryIndex: index);

  const PhotoStripBlock.peekSingle(int index)
    : this._(type: PhotoStripBlockType.peekSingle, primaryIndex: index);

  const PhotoStripBlock.bentoPair({
    required int topIndex,
    required int bottomIndex,
    required int topFlex,
    required int bottomFlex,
  }) : this._(
         type: PhotoStripBlockType.bentoPair,
         primaryIndex: topIndex,
         secondaryIndex: bottomIndex,
         topFlex: topFlex,
         bottomFlex: bottomFlex,
       );

  const PhotoStripBlock.trailingSingle(int index)
    : this._(type: PhotoStripBlockType.trailingSingle, primaryIndex: index);

  final PhotoStripBlockType type;
  final int primaryIndex;
  final int? secondaryIndex;
  final int topFlex;
  final int bottomFlex;
}

List<PhotoStripBlock> buildHorizontalPhotoLayoutBlocks(
  int imageCount, {
  bool enableBentoMosaic = true,
}) {
  if (imageCount <= 0) return const [];
  if (imageCount == 1) return const [PhotoStripBlock.fullSingle(0)];
  if (!enableBentoMosaic || imageCount <= 3) {
    return List<PhotoStripBlock>.generate(
      imageCount,
      (index) => PhotoStripBlock.peekSingle(index),
      growable: false,
    );
  }

  final blocks = <PhotoStripBlock>[const PhotoStripBlock.hero(0)];
  var index = 1;
  var pairCount = 0;
  while (index + 1 < imageCount) {
    final isEvenPair = pairCount.isEven;
    blocks.add(
      PhotoStripBlock.bentoPair(
        topIndex: index,
        bottomIndex: index + 1,
        topFlex: isEvenPair ? 44 : 56,
        bottomFlex: isEvenPair ? 56 : 44,
      ),
    );
    index += 2;
    pairCount += 1;
  }
  if (index < imageCount) {
    blocks.add(PhotoStripBlock.trailingSingle(index));
  }
  return List<PhotoStripBlock>.unmodifiable(blocks);
}

String formatStaylyRatingLabel(double rating) {
  if (rating >= 4.5) return 'Tuyệt vời';
  if (rating >= 4.0) return 'Rất tốt';
  if (rating >= 3.5) return 'Tốt';
  return 'Khá tốt';
}

class StaylyHorizontalPhotoStrip extends StatefulWidget {
  const StaylyHorizontalPhotoStrip({
    super.key,
    required this.images,
    required this.roomTitle,
    this.height = 228,
    this.outerRadius = AppRadius.lg,
    this.tileRadius = AppRadius.md,
    this.horizontalPadding = 0,
    this.enableBentoMosaic = true,
    this.enableHorizontalScroll = true,
    this.showPhotoCountBadge = true,
    this.showBadgeForSinglePhoto = false,
    this.topLeftOverlay,
    this.bottomRightOverlay,
    this.onPhotoTap,
    this.onOpenGallery,
  });

  final List<String> images;
  final String roomTitle;
  final double height;
  final double outerRadius;
  final double tileRadius;
  final double horizontalPadding;
  final bool enableBentoMosaic;
  final bool enableHorizontalScroll;
  final bool showPhotoCountBadge;
  final bool showBadgeForSinglePhoto;
  final Widget? topLeftOverlay;
  final Widget? bottomRightOverlay;
  final ValueChanged<int>? onPhotoTap;
  final ValueChanged<int>? onOpenGallery;

  @override
  State<StaylyHorizontalPhotoStrip> createState() =>
      _StaylyHorizontalPhotoStripState();
}

class _StaylyHorizontalPhotoStripState
    extends State<StaylyHorizontalPhotoStrip> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollProgress = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant StaylyHorizontalPhotoStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images.length != widget.images.length) {
      _scrollProgress.value = 0.0;
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _scrollProgress.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    if (maxExtent <= 0) {
      if (_scrollProgress.value != 0.0) _scrollProgress.value = 0.0;
      return;
    }
    final next = (_scrollController.offset / maxExtent).clamp(0.0, 1.0);
    if ((next - _scrollProgress.value).abs() > 0.008) {
      _scrollProgress.value = next;
    }
  }

  int _estimatedCurrentIndex() {
    if (widget.images.length <= 1) return 0;
    final raw = (_scrollProgress.value * (widget.images.length - 1)).round();
    return raw.clamp(0, widget.images.length - 1);
  }

  double _resolveBlockWidth(PhotoStripBlockType type, double viewportWidth) {
    switch (type) {
      case PhotoStripBlockType.fullSingle:
        return viewportWidth;
      case PhotoStripBlockType.hero:
        return (viewportWidth * 0.82).clamp(160.0, 440.0);
      case PhotoStripBlockType.peekSingle:
        return (viewportWidth * 0.85).clamp(160.0, 440.0);
      case PhotoStripBlockType.bentoPair:
        return (viewportWidth * 0.46).clamp(112.0, 236.0);
      case PhotoStripBlockType.trailingSingle:
        return (viewportWidth * 0.68).clamp(140.0, 340.0);
    }
  }

  Widget _buildBlockItem(
    List<PhotoStripBlock> blocks,
    int blockIndex,
    List<String> cleanedImages,
    double innerWidth,
  ) {
    final total = cleanedImages.length;
    final block = blocks[blockIndex];
    final blockWidth = _resolveBlockWidth(block.type, innerWidth);
    if (block.type == PhotoStripBlockType.bentoPair &&
        block.secondaryIndex != null) {
      return _BentoPairBlock(
        block: block,
        width: blockWidth,
        height: widget.height,
        images: cleanedImages,
        roomTitle: widget.roomTitle,
        tileRadius: widget.tileRadius,
        onPhotoTap: widget.onPhotoTap,
      );
    }

    final idx = block.primaryIndex;
    return SizedBox(
      width: blockWidth,
      height: widget.height,
      child: _PhotoTile(
        key: ValueKey('photo_strip_tile_${widget.roomTitle}_$idx'),
        imageUrl: cleanedImages[idx],
        radius: blockIndex == 0 ? widget.outerRadius : widget.tileRadius,
        semanticLabel: 'Ảnh ${idx + 1} trên $total của ${widget.roomTitle}',
        onTap: widget.onPhotoTap != null ? () => widget.onPhotoTap!(idx) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cleanedImages = widget.images
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
    final total = cleanedImages.length;
    final canScrollHorizontally = widget.enableHorizontalScroll && total > 1;
    final blocks = canScrollHorizontally
        ? buildHorizontalPhotoLayoutBlocks(
            total,
            enableBentoMosaic: widget.enableBentoMosaic,
          )
        : (total > 0
              ? const [PhotoStripBlock.fullSingle(0)]
              : const <PhotoStripBlock>[]);

    final showCountBadge =
        widget.showPhotoCountBadge &&
        (total > 1 || (total == 1 && widget.showBadgeForSinglePhoto));

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth =
              constraints.maxWidth.isFinite && constraints.maxWidth > 0
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final innerWidth = (maxWidth - widget.horizontalPadding * 2).clamp(
            120.0,
            double.infinity,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              if (total == 0)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.horizontalPadding,
                  ),
                  child: _EmptyPhotoPlaceholder(
                    borderRadius: BorderRadius.circular(widget.outerRadius),
                    roomTitle: widget.roomTitle,
                    onTap: widget.onPhotoTap != null
                        ? () => widget.onPhotoTap!(0)
                        : null,
                  ),
                )
              else if (blocks.length == 1)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.horizontalPadding,
                  ),
                  child: _PhotoTile(
                    key: ValueKey('photo_strip_tile_${widget.roomTitle}_0'),
                    imageUrl: cleanedImages[0],
                    radius: widget.outerRadius,
                    semanticLabel: 'Ảnh 1 trên $total của ${widget.roomTitle}',
                    onTap: widget.onPhotoTap != null
                        ? () => widget.onPhotoTap!(0)
                        : null,
                  ),
                )
              else
                ListView.separated(
                  key: ValueKey('photo_strip_scroll_${widget.roomTitle}'),
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.horizontalPadding,
                  ),
                  itemCount: blocks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, blockIndex) => _buildBlockItem(
                    blocks,
                    blockIndex,
                    cleanedImages,
                    innerWidth,
                  ),
                ),
              if (total > 0 &&
                  (canScrollHorizontally || widget.bottomRightOverlay != null))
                Positioned(
                  left: widget.horizontalPadding,
                  right: widget.horizontalPadding,
                  bottom: 0,
                  height: 44,
                  child: _BottomFadeOverlay(radius: widget.outerRadius),
                ),
              if (widget.topLeftOverlay != null)
                Positioned(
                  top: AppSpacing.xs + 2,
                  left: widget.horizontalPadding + AppSpacing.xs + 2,
                  child: widget.topLeftOverlay!,
                ),
              if (showCountBadge)
                Positioned(
                  top: AppSpacing.xs + 2,
                  right: widget.horizontalPadding + AppSpacing.xs + 2,
                  child: _PhotoCountPillButton(
                    count: total,
                    onTap: widget.onOpenGallery != null
                        ? () => widget.onOpenGallery!(_estimatedCurrentIndex())
                        : null,
                  ),
                ),
              if (canScrollHorizontally)
                Positioned(
                  left: widget.horizontalPadding + AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: IgnorePointer(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _scrollProgress,
                      builder: (_, progress, _) =>
                          _ScrollProgressRail(progress: progress),
                    ),
                  ),
                ),
              if (widget.bottomRightOverlay != null)
                Positioned(
                  right: widget.horizontalPadding + AppSpacing.xs + 2,
                  bottom: AppSpacing.xs + 2,
                  child: widget.bottomRightOverlay!,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.imageUrl,
    required this.radius,
    required this.semanticLabel,
    this.onTap,
  });

  final String imageUrl;
  final double radius;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Semantics(
      image: true,
      button: onTap != null,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              StaylyNetworkImage(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                fallbackIcon: Icons.bed_rounded,
                fallbackIconSize: 36,
                backgroundColor: AppColors.surfaceSubtle,
                semanticLabel: semanticLabel,
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: borderRadius,
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPhotoPlaceholder extends StatelessWidget {
  const _EmptyPhotoPlaceholder({
    required this.borderRadius,
    required this.roomTitle,
    this.onTap,
  });

  final BorderRadius borderRadius;
  final String roomTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: borderRadius,
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bed_rounded,
              size: 40,
              color: AppColors.primary.withValues(alpha: 0.55),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Chưa có hình ảnh',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoCountPillButton extends StatelessWidget {
  const _PhotoCountPillButton({required this.count, this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.64),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 13,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            '$count ảnh',
            style: AppTypography.caption.copyWith(
              fontSize: 11.5,
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: 'Xem toàn bộ $count ảnh',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(2), child: pill),
      ),
    );
  }
}

class _ScrollProgressRail extends StatelessWidget {
  const _ScrollProgressRail({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    const railWidth = 52.0;
    const thumbWidth = 20.0;
    final leftOffset = (railWidth - thumbWidth) * progress.clamp(0.0, 1.0);

    return Container(
      width: railWidth,
      height: 4.5,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.42),
        borderRadius: AppRadius.pillAll,
      ),
      child: Stack(
        children: [
          Positioned(
            left: leftOffset,
            top: 0,
            bottom: 0,
            child: Container(
              width: thumbWidth,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.pillAll,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StaylyFloatingPricePill extends StatelessWidget {
  const StaylyFloatingPricePill({
    super.key,
    required this.priceText,
    this.unitLabel = '/ đêm',
    this.subtitle,
    this.compact = false,
  });

  final String priceText;
  final String unitLabel;
  final String? subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxWidth: compact ? 168 : 220),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 5 : 6.5,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.black.withValues(alpha: 0.07)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: priceText,
                  style: AppTypography.bodyLarge.copyWith(
                    fontSize: compact ? 13.5 : 15,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(
                  text: ' $unitLabel',
                  style: AppTypography.caption.copyWith(
                    fontSize: compact ? 10.5 : 11.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 1.5),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 10.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BentoPairBlock extends StatelessWidget {
  const _BentoPairBlock({
    required this.block,
    required this.width,
    required this.height,
    required this.images,
    required this.roomTitle,
    required this.tileRadius,
    this.onPhotoTap,
  });

  final PhotoStripBlock block;
  final double width;
  final double height;
  final List<String> images;
  final String roomTitle;
  final double tileRadius;
  final ValueChanged<int>? onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final topIdx = block.primaryIndex;
    final bottomIdx = block.secondaryIndex!;
    return SizedBox(
      width: width,
      height: height,
      child: Column(
        children: [
          Expanded(
            flex: block.topFlex,
            child: _PhotoTile(
              key: ValueKey('photo_strip_tile_${roomTitle}_$topIdx'),
              imageUrl: images[topIdx],
              radius: tileRadius,
              semanticLabel:
                  'Ảnh ${topIdx + 1} trên ${images.length} của $roomTitle',
              onTap: onPhotoTap != null ? () => onPhotoTap!(topIdx) : null,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            flex: block.bottomFlex,
            child: _PhotoTile(
              key: ValueKey('photo_strip_tile_${roomTitle}_$bottomIdx'),
              imageUrl: images[bottomIdx],
              radius: tileRadius,
              semanticLabel:
                  'Ảnh ${bottomIdx + 1} trên ${images.length} của $roomTitle',
              onTap: onPhotoTap != null ? () => onPhotoTap!(bottomIdx) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomFadeOverlay extends StatelessWidget {
  const _BottomFadeOverlay({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
