import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

bool isValidNetworkImageUrl(String? rawUrl) {
  final trimmed = rawUrl?.trim() ?? '';
  if (trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

/// Chiều rộng giải mã ảnh theo ô hiển thị, để ô nhỏ không giải mã ảnh gốc cỡ lớn.
// shortcut: chỉ giới hạn theo chiều rộng, dư gấp 2 để BoxFit.cover vẫn nét với
// ảnh tỉ lệ tới 2:1; ảnh panorama hơn có thể hơi mờ ở ô nhỏ.
int? networkImageCacheWidth(BuildContext context, double? width) {
  if (width == null || !width.isFinite) return null;
  final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
  return (width * dpr * 2).round();
}

class StaylyNetworkImage extends StatelessWidget {
  const StaylyNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.home_work_outlined,
    this.fallbackIconSize = 36,
    this.backgroundColor = AppColors.surfaceSubtle,
    this.semanticLabel,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final double fallbackIconSize;
  final Color backgroundColor;
  final String? semanticLabel;

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      color: backgroundColor,
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: fallbackIconSize,
        color: AppColors.textSecondary.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _buildLoading() {
    return Container(
      width: width,
      height: height,
      color: backgroundColor,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim() ?? '';
    Widget content;

    if (!isValidNetworkImageUrl(trimmed)) {
      content = _buildFallback();
    } else {
      content = CachedNetworkImage(
        imageUrl: trimmed,
        width: width,
        height: height,
        memCacheWidth: networkImageCacheWidth(context, width),
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 180),
        placeholder: (_, _) => _buildLoading(),
        errorWidget: (_, _, _) => _buildFallback(),
      );
    }

    if (borderRadius != null) {
      content = ClipRRect(borderRadius: borderRadius!, child: content);
    }

    if (semanticLabel != null && semanticLabel!.trim().isNotEmpty) {
      content = Semantics(image: true, label: semanticLabel, child: content);
    }

    return content;
  }
}
