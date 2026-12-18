import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class StaylySvgIcon extends StatelessWidget {
  const StaylySvgIcon({
    super.key,
    required this.assetPath,
    this.size = 24,
    this.color,
    this.fallbackIcon = Icons.category_outlined,
    this.semanticLabel,
    this.preserveColors = false,
  });

  final String assetPath;
  final double size;
  final Color? color;
  final IconData fallbackIcon;
  final String? semanticLabel;
  final bool preserveColors;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color;
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticsLabel: semanticLabel,
      colorFilter: !preserveColors && effectiveColor != null
          ? ColorFilter.mode(effectiveColor, BlendMode.srcIn)
          : null,
      placeholderBuilder: (_) => SizedBox(
        width: size,
        height: size,
        child: Icon(fallbackIcon, size: size * 0.9, color: effectiveColor),
      ),
      errorBuilder: (_, _, _) =>
          Icon(fallbackIcon, size: size * 0.95, color: effectiveColor),
    );
  }
}
