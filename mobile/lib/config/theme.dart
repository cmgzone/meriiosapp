import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'brand_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: BrandColors.primary,
      onPrimary: Colors.white,
      primaryContainer: BrandColors.primaryContainer,
      onPrimaryContainer: BrandColors.onPrimaryContainer,
      secondary: BrandColors.maroon,
      onSecondary: Colors.white,
      tertiary: BrandColors.gold,
      onTertiary: BrandColors.primary,
      surface: BrandColors.surface,
      onSurface: BrandColors.ink,
      surfaceContainerHighest: BrandColors.surfaceAlt,
      error: BrandColors.error,
      outline: BrandColors.mutedLight,
      outlineVariant: BrandColors.line,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: BrandColors.surface,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: BrandColors.surface,
        foregroundColor: BrandColors.ink,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: BrandColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BrandColors.line, width: 0.8),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: BrandColors.line,
        thickness: 0.8,
        space: 1,
      ),
      inputDecorationTheme: _inputDecoration(
        BrandColors.surfaceAlt,
        BrandColors.line,
        BrandColors.ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: BrandColors.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrandColors.primary,
          side: const BorderSide(color: BrandColors.line, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: BrandColors.surface,
        elevation: 0,
        height: 64,
        indicatorColor: BrandColors.gold.withValues(alpha: 0.35),
        labelTextStyle: WidgetStatePropertyAll(
          const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: BrandColors.inkSoft,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? BrandColors.primary : BrandColors.muted,
            size: 24,
          );
        }),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: TextStyle(fontSize: 14.5, color: BrandColors.ink),
        subtitleTextStyle: TextStyle(fontSize: 12.5, color: BrandColors.muted),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BrandColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: BrandColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: BrandColors.gold,
      onPrimary: BrandColors.primaryDarker,
      primaryContainer: Color(0xFF273349),
      onPrimaryContainer: BrandColors.primaryContainer,
      secondary: BrandColors.maroon,
      onSecondary: Colors.white,
      tertiary: BrandColors.gold,
      onTertiary: BrandColors.primary,
      surface: Color(0xFF0B1220),
      onSurface: Color(0xFFF8FAFC),
      surfaceContainerHighest: Color(0xFF111827),
      error: Color(0xFFF87171),
      outline: Color(0xFF4B5563),
      outlineVariant: Color(0xFF273349),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B1220),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: Color(0xFF0B1220),
        foregroundColor: Color(0xFFF8FAFC),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF111827),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF273349), width: 0.8),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF273349),
        thickness: 0.8,
        space: 1,
      ),
      inputDecorationTheme: _inputDecoration(
        const Color(0xFF111827),
        const Color(0xFF273349),
        const Color(0xFFF8FAFC),
        focusColor: BrandColors.gold,
        hintColor: const Color(0xFF94A3B8),
        labelColor: const Color(0xFFCBD5E1),
        iconColor: const Color(0xFF94A3B8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: BrandColors.gold,
          foregroundColor: BrandColors.primaryDarker,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrandColors.gold,
          side: const BorderSide(color: Color(0xFF273349), width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0B1220),
        elevation: 0,
        height: 64,
        indicatorColor: const Color(0xFF273349),
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFFCBD5E1),
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? BrandColors.gold : const Color(0xFF9CA3AF),
            size: 24,
          );
        }),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: TextStyle(fontSize: 14.5, color: Color(0xFFF8FAFC)),
        subtitleTextStyle: TextStyle(fontSize: 12.5, color: Color(0xFFCBD5E1)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF273349),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF8FAFC),
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: BrandColors.gold,
        foregroundColor: BrandColors.primaryDarker,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  static InputDecorationTheme _inputDecoration(
    Color fill,
    Color border,
    Color ink, {
    Color focusColor = BrandColors.primary,
    Color hintColor = BrandColors.mutedLight,
    Color labelColor = BrandColors.muted,
    Color iconColor = BrandColors.muted,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: fill,
      hintStyle: TextStyle(color: hintColor),
      labelStyle: TextStyle(color: labelColor, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: focusColor,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focusColor, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BrandColors.error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BrandColors.error, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIconColor: iconColor,
      suffixIconColor: iconColor,
    );
  }
}
