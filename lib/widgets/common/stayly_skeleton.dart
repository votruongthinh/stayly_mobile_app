import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Khi hệ điều hành bật "Giảm chuyển động", nhịp dừng ở màu giữa.
class StaylySkeletonPulse extends StatefulWidget {
  const StaylySkeletonPulse({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    Color baseColor,
    Color subtleColor,
  )
  builder;

  @override
  State<StaylySkeletonPulse> createState() => _StaylySkeletonPulseState();
}

class _StaylySkeletonPulseState extends State<StaylySkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final baseColor = Color.lerp(
          AppColors.surfaceSubtle,
          AppColors.border,
          t,
        )!;
        final subtleColor = Color.lerp(
          AppColors.background,
          AppColors.surfaceSubtle,
          t,
        )!;
        return widget.builder(context, baseColor, subtleColor);
      },
    );
  }
}

class StaylySkeletonBox extends StatelessWidget {
  const StaylySkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = AppRadius.mdAll,
  });

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: StaylySkeletonPulse(
        builder: (context, baseColor, _) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: borderRadius,
          ),
        ),
      ),
    );
  }
}
