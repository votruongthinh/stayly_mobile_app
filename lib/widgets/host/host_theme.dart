import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

abstract final class HostColors {
  static const Color canvas = AppColors.background;
  static const Color surface = AppColors.surface;
  static const Color inkPrimary = AppColors.textPrimary;
  static const Color inkSecondary = AppColors.textSecondary;
  static const Color brand = AppColors.primary;
  static const Color brandTint = AppColors.primaryTint;
  static const Color brandSoft = AppColors.primarySoft;
  static const Color border = AppColors.border;
  static const Color success = AppColors.success;
  static const Color successTint = AppColors.successTint;
  static const Color warning = AppColors.warning;
  static const Color warningTint = AppColors.warningTint;
  static const Color danger = AppColors.error;
  static const Color dangerTint = AppColors.errorTint;
  static const Color neutralTint = AppColors.surfaceSubtle;
}
