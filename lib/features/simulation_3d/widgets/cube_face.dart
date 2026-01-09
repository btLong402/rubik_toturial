import 'package:flutter/material.dart';

/// A single face of the Rubik's cube (3x3 grid of colored squares)
class CubeFace extends StatelessWidget {
  final List<Color> colors; // 9 colors for 3x3 grid

  const CubeFace({
    super.key,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(4),
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemCount: 9,
        itemBuilder: (context, index) {
          final color = index < colors.length ? colors[index] : Colors.grey;
          
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _lightenColor(color, 0.3),
                  color,
                  _darkenColor(color, 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.4),
                  offset: const Offset(-1, -1),
                  blurRadius: 2,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  offset: const Offset(2, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _lightenColor(Color color, double amount) {
    final r = color.r;
    final g = color.g;
    final b = color.b;

    return Color.fromRGBO(
      ((r + (1 - r) * amount) * 255).round().clamp(0, 255),
      ((g + (1 - g) * amount) * 255).round().clamp(0, 255),
      ((b + (1 - b) * amount) * 255).round().clamp(0, 255),
      1.0,
    );
  }

  Color _darkenColor(Color color, double amount) {
    final r = color.r;
    final g = color.g;
    final b = color.b;

    return Color.fromRGBO(
      (r * (1 - amount) * 255).round().clamp(0, 255),
      (g * (1 - amount) * 255).round().clamp(0, 255),
      (b * (1 - amount) * 255).round().clamp(0, 255),
      1.0,
    );
  }
}
