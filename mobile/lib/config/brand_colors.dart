import 'package:flutter/material.dart';

/// Merishaw School brand palette derived from the official crest:
/// navy, maroon, warm gold, and crisp neutrals.
class BrandColors {
  const BrandColors._();

  // Primary - Merishaw navy.
  static const Color primary = Color(0xFF111827);
  static const Color primaryDark = Color(0xFF0B1220);
  static const Color primaryDarker = Color(0xFF070B12);
  static const Color primaryLight = Color(0xFF273349);
  static const Color primaryContainer = Color(0xFFE8EDF5);
  static const Color onPrimaryContainer = Color(0xFF0B1220);

  // School crest accents.
  static const Color maroon = Color(0xFF8C1D2C);
  static const Color maroonDark = Color(0xFF681421);
  static const Color gold = Color(0xFFDBBF88);
  static const Color goldDark = Color(0xFFB9924C);
  static const Color accent = gold;
  static const Color accentDark = goldDark;

  // Neutrals.
  static const Color ink = Color(0xFF111827);
  static const Color inkSoft = Color(0xFF374151);
  static const Color muted = Color(0xFF6B7280);
  static const Color mutedLight = Color(0xFF9CA3AF);
  static const Color line = Color(0xFFE5E7EB);
  static const Color surfaceAlt = Color(0xFFF8FAFC);
  static const Color goldSurface = Color(0xFFFFF8E8);
  static const Color unreadSurface = Color(0xFFFFFBF2);
  static const Color surface = Colors.white;

  // Status
  static const Color unread = maroon;
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);

  // Avatar gradient pairs (deterministic by name hash)
  static const List<List<Color>> avatarGradients = [
    [Color(0xFF111827), Color(0xFF273349)], // Merishaw navy
    [Color(0xFF8C1D2C), Color(0xFF681421)], // Merishaw maroon
    [Color(0xFFB9924C), Color(0xFF8A6529)], // crest gold
    [Color(0xFF1F7A5B), Color(0xFF14543F)], // green
    [Color(0xFF2563EB), Color(0xFF1E3A8A)], // blue
    [Color(0xFF7C3AED), Color(0xFF4C1D95)], // violet
    [Color(0xFFBE123C), Color(0xFF881337)], // rose
    [Color(0xFF0891B2), Color(0xFF155E75)], // cyan
    [Color(0xFF475569), Color(0xFF1E293B)], // slate
    [Color(0xFFCA8A04), Color(0xFF854D0E)], // amber
  ];
}
