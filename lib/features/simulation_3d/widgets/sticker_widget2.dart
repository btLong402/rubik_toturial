import 'package:flutter/material.dart';

/// A single sticker on a Rubik's cube with realistic rendering
class StickerWidget extends StatelessWidget {
  final Color color;
  final double size;

  const StickerWidget({
    super.key,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    // Create gradient from light to dark for 3D effect
    final lightColor = _lighten(color, 0.3);
    final darkColor = _darken(color, 0.15);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            lightColor,
            color,
            darkColor,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(3),
        // Bevel effect with multiple shadows
        boxShadow: [
          // Top-left highlight
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.5),
            offset: const Offset(-1, -1),
            blurRadius: 2,
            spreadRadius: 0,
          ),
          // Bottom-right shadow
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            offset: const Offset(2, 2),
            blurRadius: 4,
            spreadRadius: 0,
          ),
          // Inner depth
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            offset: const Offset(0, 1),
            blurRadius: 1,
            spreadRadius: -1,
          ),
        ],
      ),
    );
  }

  Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}
