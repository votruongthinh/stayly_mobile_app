import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTypography {
  static String get fontFamily =>
      GoogleFonts.googleSans().fontFamily ?? 'GoogleSans';

  static const TextStyle _displayBase = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle _heading1Base = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  static const TextStyle _heading2Base = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.28,
    letterSpacing: -0.25,
    color: AppColors.textPrimary,
  );

  static const TextStyle _heading3Base = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  static const TextStyle _cardTitleBase = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  static const TextStyle _bodyLargeBase = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle _bodyBase = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle _secondaryBase = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const TextStyle _captionBase = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const TextStyle _buttonBase = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );

  static const TextStyle _statisticBase = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.3,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
    color: AppColors.textPrimary,
  );

  static TextStyle get display =>
      GoogleFonts.googleSans(textStyle: _displayBase);

  static TextStyle get heading1 =>
      GoogleFonts.googleSans(textStyle: _heading1Base);

  static TextStyle get heading2 =>
      GoogleFonts.googleSans(textStyle: _heading2Base);

  static TextStyle get heading3 =>
      GoogleFonts.googleSans(textStyle: _heading3Base);

  static TextStyle get cardTitle =>
      GoogleFonts.googleSans(textStyle: _cardTitleBase);

  static TextStyle get bodyLarge =>
      GoogleFonts.googleSans(textStyle: _bodyLargeBase);

  static TextStyle get body => GoogleFonts.googleSans(textStyle: _bodyBase);

  static TextStyle get secondary =>
      GoogleFonts.googleSans(textStyle: _secondaryBase);

  static TextStyle get caption =>
      GoogleFonts.googleSans(textStyle: _captionBase);

  static TextStyle get button => GoogleFonts.googleSans(textStyle: _buttonBase);

  static TextStyle get statistic =>
      GoogleFonts.googleSans(textStyle: _statisticBase);

  static const TextTheme baseTextTheme = TextTheme(
    displayLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      height: 1.18,
      letterSpacing: -0.5,
      color: AppColors.textPrimary,
    ),
    displayMedium: _displayBase,
    displaySmall: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.22,
      letterSpacing: -0.4,
      color: AppColors.textPrimary,
    ),
    headlineLarge: _heading1Base,
    headlineMedium: _heading2Base,
    headlineSmall: _heading3Base,
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: AppColors.textPrimary,
    ),
    titleMedium: _cardTitleBase,
    titleSmall: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 1.35,
      color: AppColors.textPrimary,
    ),
    bodyLarge: _bodyLargeBase,
    bodyMedium: _bodyBase,
    bodySmall: _captionBase,
    labelLarge: _buttonBase,
    labelMedium: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: AppColors.textPrimary,
    ),
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: AppColors.textSecondary,
    ),
  );

  static TextTheme get textTheme =>
      GoogleFonts.googleSansTextTheme(baseTextTheme);
}
