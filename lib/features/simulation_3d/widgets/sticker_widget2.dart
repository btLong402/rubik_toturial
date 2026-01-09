import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

/// Photorealistic sticker with lighting and layered structure
class StickerWidget extends StatelessWidget {
  final Color color;
  final double size;
  final vm.Vector3? faceNormal; // Normal vector for lighting
  final vm.Matrix4? currentRotation; // Current rotation for lighting calc

  const StickerWidget({
    super.key,
    required this.color,
    required this.size,
    this.faceNormal,
    this.currentRotation,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate lighting if normal and rotation provided
    double brightness = 0.0;
    if (faceNormal != null && currentRotation != null) {
      brightness = _calculateBrightness(faceNormal!, currentRotation!);
    }

    return Container(
      width: size,
      height: size,
      // BLACK PLASTIC BASE
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(3),
      ),
      // INSET PADDING (gap between plastic and sticker)
      padding: const EdgeInsets.all(3.0),
      child: Container(
        // COLORED STICKER with lighting overlay
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
          // LIGHTING OVERLAY
          boxShadow: [
            // Ambient shadow
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              offset: const Offset(1, 1),
              blurRadius: 2,
            ),
          ],
        ),
        // Foreground decoration for lighting
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          // Dynamic lighting based on face orientation
          color: brightness > 0
              ? Colors.white.withValues(alpha: brightness * 0.25)
              : Colors.black.withValues(alpha: brightness.abs() * 0.4),
          // SPECULAR GRADIENT (diagonal shine)
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.3),
              Colors.transparent,
              Colors.black.withValues(alpha: 0.1),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  /// Calculate brightness using dot product of face normal and light vector
  double _calculateBrightness(vm.Vector3 normal, vm.Matrix4 rotation) {
    // Light source position (top-left-front)
    final lightDir = vm.Vector3(-0.5, -0.7, 1.0).normalized();
    
    // Transform normal by current rotation
    final transformedNormal = rotation.transformed3(normal).normalized();
    
    // Dot product gives cosine of angle between normal and light
    final dotProduct = transformedNormal.dot(lightDir);
    
    // Clamp to reasonable range
    return dotProduct.clamp(-0.6, 0.6);
  }
}
