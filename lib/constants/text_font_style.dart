import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_colors.dart';

abstract final class TextFontStyle {
  static const fontFamily = 'Inter';
  static const fontFallback = ['Noto Sans Bengali', 'Roboto'];

  static TextStyle style(
    double size,
    FontWeight weight,
    double height, {
    Color color = AppColors.textPrimary,
    bool heading = false,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFallback,
    fontSize: size.sp,
    fontWeight: weight,
    height: height,
    letterSpacing: heading ? -0.35 : 0,
    color: color,
  );

  static TextStyle get display =>
      style(30, FontWeight.w700, 1.25, heading: true);
  static TextStyle get headline =>
      style(23, FontWeight.w700, 1.25, heading: true);
  static TextStyle get sectionTitle =>
      style(18, FontWeight.w600, 1.35, heading: true);
  static TextStyle get cardTitle => style(16, FontWeight.w600, 1.35);
  static TextStyle get body => style(15, FontWeight.w400, 1.5);
  static TextStyle get bodyStrong => style(15, FontWeight.w600, 1.45);
  static TextStyle get caption =>
      style(12.5, FontWeight.w500, 1.45, color: AppColors.textSecondary);
  static TextStyle get button => style(15.5, FontWeight.w700, 1.2);
  static TextStyle get navLabel => style(11.5, FontWeight.w600, 1.15);

  static TextTheme get theme => TextTheme(
    displaySmall: display,
    headlineSmall: headline,
    titleLarge: sectionTitle,
    titleMedium: cardTitle,
    bodyLarge: bodyStrong,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: button,
    labelSmall: navLabel,
  );
}
