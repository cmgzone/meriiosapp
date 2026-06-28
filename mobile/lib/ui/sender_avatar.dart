import 'package:flutter/material.dart';
import '../config/brand_colors.dart';

/// Circle avatar with a deterministic gradient and initials derived from
/// the sender name/address. Falls back to a generic icon for empty input.
class SenderAvatar extends StatelessWidget {
  final String? name;
  final double radius;
  final String? fallback;

  const SenderAvatar({
    super.key,
    required this.name,
    this.radius = 20,
    this.fallback,
  });

  String _initials(String input) {
    final cleaned = input.trim();
    if (cleaned.isEmpty) return '?';
    // If it looks like an email, use the local part.
    final local = cleaned.contains('@') ? cleaned.split('@').first : cleaned;
    if (local.isEmpty) return '?';
    if (local.contains('.')) {
      final parts = local.split('.').where((e) => e.isNotEmpty).take(2);
      if (parts.length == 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
    }
    return local[0].toUpperCase();
  }

  List<Color> _gradient(String input) {
    var hash = 0;
    for (final c in input.codeUnits) {
      hash = (hash * 31 + c) & 0x7fffffff;
    }
    final pair =
        BrandColors.avatarGradients[hash % BrandColors.avatarGradients.length];
    return pair;
  }

  @override
  Widget build(BuildContext context) {
    final source = (name?.isNotEmpty == true ? name! : (fallback ?? ''));
    final colors = _gradient(source.isEmpty ? '?' : source);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(source),
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
