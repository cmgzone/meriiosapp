import 'package:flutter/material.dart';

import 'brand_colors.dart';

extension AppColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get appSurface => Theme.of(this).colorScheme.surface;

  Color get appSurfaceAlt =>
      isDarkMode ? const Color(0xFF111827) : BrandColors.surfaceAlt;

  Color get appSurfaceRaised =>
      isDarkMode ? const Color(0xFF172033) : BrandColors.surface;

  Color get appText => Theme.of(this).colorScheme.onSurface;

  Color get appTextSoft =>
      isDarkMode ? const Color(0xFFCBD5E1) : BrandColors.inkSoft;

  Color get appMuted =>
      isDarkMode ? const Color(0xFF94A3B8) : BrandColors.muted;

  Color get appMutedLight =>
      isDarkMode ? const Color(0xFF64748B) : BrandColors.mutedLight;

  Color get appLine => isDarkMode ? const Color(0xFF273349) : BrandColors.line;

  Color get appPrimary => isDarkMode ? BrandColors.gold : BrandColors.primary;

  Color get appPrimaryText =>
      isDarkMode ? BrandColors.gold : BrandColors.primary;

  Color get appUnreadSurface =>
      isDarkMode ? const Color(0xFF1B1F2E) : BrandColors.unreadSurface;

  Color get appUnreadText =>
      isDarkMode ? const Color(0xFFFCA5A5) : BrandColors.maroon;

  Color get appChip =>
      isDarkMode ? const Color(0xFF273349) : BrandColors.primaryContainer;
}
