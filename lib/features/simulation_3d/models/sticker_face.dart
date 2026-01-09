import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

/// Represents the orientation of a face on a Rubik's Cube
enum FaceOrientation {
  front,
  back,
  left,
  right,
  top,
  bottom,
}

/// Represents one colored face (sticker) of a cubie
class StickerFace {
  final FaceOrientation orientation;
  final Color color;
  final vm.Vector3 normal;
  final vm.Vector3 localPosition;

  const StickerFace({
    required this.orientation,
    required this.color,
    required this.normal,
    required this.localPosition,
  });

  /// Creates a sticker face with standard Rubik's cube colors
  factory StickerFace.fromOrientation(FaceOrientation orientation) {
    final normal = _getNormalVector(orientation);
    final color = _getColorForOrientation(orientation);
    final localPosition = normal * 0.5; // Half cube size

    return StickerFace(
      orientation: orientation,
      color: color,
      normal: normal,
      localPosition: localPosition,
    );
  }

  /// Get the normal vector for a given face orientation
  static vm.Vector3 _getNormalVector(FaceOrientation orientation) {
    switch (orientation) {
      case FaceOrientation.front:
        return vm.Vector3(0, 0, 1);
      case FaceOrientation.back:
        return vm.Vector3(0, 0, -1);
      case FaceOrientation.left:
        return vm.Vector3(-1, 0, 0);
      case FaceOrientation.right:
        return vm.Vector3(1, 0, 0);
      case FaceOrientation.top:
        return vm.Vector3(0, -1, 0); // Y-axis points down in Flutter
      case FaceOrientation.bottom:
        return vm.Vector3(0, 1, 0);
    }
  }

  /// Get the standard Rubik's cube color for a given face
  static Color _getColorForOrientation(FaceOrientation orientation) {
    switch (orientation) {
      case FaceOrientation.front:
        return const Color(0xFFFF5722); // Orange
      case FaceOrientation.back:
        return const Color(0xFFFF1744); // Red
      case FaceOrientation.left:
        return Colors.white;
      case FaceOrientation.right:
        return const Color(0xFFFFEB3B); // Yellow
      case FaceOrientation.top:
        return const Color(0xFF4CAF50); // Green
      case FaceOrientation.bottom:
        return const Color(0xFF2196F3); // Blue
    }
  }

  /// Transform this sticker by a given matrix
  StickerFace transform(vm.Matrix4 matrix) {
    final transformedNormal = matrix.transform3(normal);
    final transformedPosition = matrix.transform3(localPosition);

    return StickerFace(
      orientation: orientation,
      color: color,
      normal: transformedNormal,
      localPosition: transformedPosition,
    );
  }

  /// Calculate the Z-depth of this sticker in world space
  double calculateDepth(vm.Matrix4 worldTransform) {
    final worldPosition = worldTransform.transform3(localPosition);
    return worldPosition.z;
  }

  @override
  String toString() {
    return 'StickerFace(orientation: $orientation, color: $color)';
  }
}
