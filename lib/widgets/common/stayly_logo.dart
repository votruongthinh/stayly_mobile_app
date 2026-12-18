import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class StaylyLogo extends StatefulWidget {
  const StaylyLogo({
    super.key,
    this.size = 72,
    this.borderRadius = AppRadius.lg,
    this.animatePulse = false,
    this.showShadow = true,
    this.semanticLabel = 'Logo Stayly',
  });

  static const String assetPath = 'assets/logo/stayly_app_logo.png';

  final double size;
  final double borderRadius;
  final bool animatePulse;
  final bool showShadow;
  final String semanticLabel;

  @override
  State<StaylyLogo> createState() => _StaylyLogoState();
}

class _StaylyLogoState extends State<StaylyLogo>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant StaylyLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animatePulse != widget.animatePulse) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.animatePulse && _controller == null) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1100),
      )..repeat(reverse: true);
      _controller = controller;
      _scaleAnimation = Tween<double>(
        begin: 0.96,
        end: 1.04,
      ).animate(CurvedAnimation(parent: controller, curve: Curves.easeInOut));
    } else if (!widget.animatePulse && _controller != null) {
      _controller?.dispose();
      _controller = null;
      _scaleAnimation = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Dùng chung một kích thước cache cố định trên mobile/desktop để Splash,
    // Login, Register và Loading Overlay chia sẻ cùng một entry ImageCache.
    const int? decodeSize = kIsWeb ? null : 320;
    final radius = BorderRadius.circular(widget.borderRadius);

    final badge = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: widget.showShadow
            ? const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: const Color(0xFFC71022),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Image.asset(
              StaylyLogo.assetPath,
              width: widget.size,
              height: widget.size,
              cacheWidth: decodeSize,
              cacheHeight: decodeSize,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              semanticLabel: widget.semanticLabel,
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded || frame != null) {
                  return child;
                }
                return _StaylyBrandMonogram(size: widget.size);
              },
              errorBuilder: (_, error, _) {
                assert(() {
                  debugPrint(
                    'StaylyLogo: không tải được ${StaylyLogo.assetPath} ($error). '
                    'Hãy tắt hẳn app và chạy flutter run lại nếu vừa thay đổi asset.',
                  );
                  return true;
                }());
                return _StaylyBrandMonogram(size: widget.size);
              },
            ),
          ),
        ),
      ),
    );

    if (!widget.animatePulse || _scaleAnimation == null) {
      return badge;
    }

    return ScaleTransition(scale: _scaleAnimation!, child: badge);
  }
}

class _StaylyBrandMonogram extends StatelessWidget {
  const _StaylyBrandMonogram({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFC71022),
      child: Center(
        child: Text(
          'S',
          style: AppTypography.display.copyWith(
            color: Colors.white,
            fontSize: size * 0.48,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class StaylyBrandLoadingOverlay extends StatelessWidget {
  const StaylyBrandLoadingOverlay({
    super.key,
    required this.visible,
    required this.child,
    this.message = 'Đang xử lý...',
    this.logoSize = 72,
  });

  final bool visible;
  final Widget child;
  final String message;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (visible)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                color: AppColors.background.withValues(alpha: 0.92),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StaylyLogo(
                          size: logoSize,
                          borderRadius: AppRadius.lg,
                          animatePulse: true,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class StaylyBrandHeader extends StatelessWidget {
  const StaylyBrandHeader({
    super.key,
    this.logoSize = 80,
    this.borderRadius = AppRadius.xl,
    this.title = 'Stayly',
    this.subtitle,
    this.animatePulse = false,
  });

  final double logoSize;
  final double borderRadius;
  final String title;
  final String? subtitle;
  final bool animatePulse;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StaylyLogo(
          size: logoSize,
          borderRadius: borderRadius,
          animatePulse: animatePulse,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.display.copyWith(
            color: AppColors.primary,
            fontSize: 28,
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppTypography.secondary,
          ),
        ],
      ],
    );
  }
}
