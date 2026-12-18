import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/location/location_model.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:flutter/material.dart';

class HomeFeaturedLocationCard extends StatefulWidget {
  const HomeFeaturedLocationCard({
    super.key,
    required this.location,
    this.isSelected = false,
    this.onTap,
  });

  final LocationModel location;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  State<HomeFeaturedLocationCard> createState() =>
      _HomeFeaturedLocationCardState();
}

class _HomeFeaturedLocationCardState extends State<HomeFeaturedLocationCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isInteractive = widget.onTap != null;
    final isSelected = isInteractive && widget.isSelected;
    final title = widget.location.tenViTri.isNotEmpty
        ? widget.location.tenViTri
        : widget.location.tinhThanh;

    final cardBody = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 136,
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 2.5 : 1,
        ),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          isSelected ? AppRadius.lg - 2 : AppRadius.lg - 1,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            StaylyNetworkImage(
              imageUrl: widget.location.hinhAnh,
              fallbackIcon: Icons.landscape_outlined,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.42, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.sm,
              right: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(
                  fontSize: 14.5,
                  height: 1.25,
                  color: AppColors.surface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!isInteractive) {
      return Semantics(
        button: false,
        label: 'Điểm nổi bật $title',
        child: cardBody,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Lọc theo địa điểm $title',
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.lgAll,
          child: InkWell(
            borderRadius: AppRadius.lgAll,
            onHighlightChanged: (pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            onTap: widget.onTap,
            child: cardBody,
          ),
        ),
      ),
    );
  }
}
