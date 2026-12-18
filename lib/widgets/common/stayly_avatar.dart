import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/widgets/common/stayly_network_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class StaylyAvatar extends StatelessWidget {
  const StaylyAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 40,
    this.backgroundColor = AppColors.primaryTint,
    this.foregroundColor = AppColors.primary,
    this.semanticLabel,
  });

  final String name;
  final String? avatarUrl;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final String? semanticLabel;

  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.characters.first.toUpperCase();
  }

  Widget _buildFallback(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.titleMedium;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: backgroundColor,
      child: _initial.isNotEmpty
          ? Text(
              _initial,
              style: (baseStyle ?? const TextStyle()).copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.4,
              ),
            )
          : Icon(
              Icons.person_outline_rounded,
              size: size * 0.5,
              color: foregroundColor,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fallback = _buildFallback(context);
    final trimmed = avatarUrl?.trim() ?? '';

    Widget child;
    if (!isValidNetworkImageUrl(trimmed)) {
      child = fallback;
    } else {
      child = ClipOval(
        child: CachedNetworkImage(
          imageUrl: trimmed,
          memCacheWidth: networkImageCacheWidth(context, size),
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => fallback,
          errorWidget: (_, _, _) => fallback,
        ),
      );
    }

    if (semanticLabel != null && semanticLabel!.trim().isNotEmpty) {
      return Semantics(image: true, label: semanticLabel, child: child);
    }
    return child;
  }
}
