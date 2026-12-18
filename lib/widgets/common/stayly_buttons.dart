import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class StaylyPrimaryButton extends StatelessWidget {
  const StaylyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.backgroundColor,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final Color? backgroundColor;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final style = backgroundColor != null
        ? FilledButton.styleFrom(backgroundColor: backgroundColor)
        : null;

    final Widget child = isLoading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.surface,
            ),
          )
        : icon != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          )
        : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

    final button = FilledButton(
      style: style,
      onPressed: isLoading ? null : onPressed,
      child: child,
    );

    return expand
        ? SizedBox(
            width: double.infinity,
            height: AppSizes.buttonHeight,
            child: button,
          )
        : button;
  }
}

class StaylySecondaryButton extends StatelessWidget {
  const StaylySecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.foregroundColor,
    this.borderColor,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? foregroundColor;
  final Color? borderColor;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final style = (foregroundColor != null || borderColor != null)
        ? OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            side: BorderSide(color: borderColor ?? AppColors.border),
          )
        : null;

    final button = OutlinedButton(
      style: style,
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foregroundColor ?? AppColors.primary,
              ),
            )
          : icon != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    return expand
        ? SizedBox(
            width: double.infinity,
            height: AppSizes.buttonHeight,
            child: button,
          )
        : button;
  }
}
