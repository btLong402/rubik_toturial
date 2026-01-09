import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

/// Represents a single sticker on the Rubik's cube
class Sticker {
  // Grid position (0-2 for each axis)
  int row;    // 0=top, 1=middle, 2=bottom
  int col;    // 0=left, 1=middle, 2=right
  
  // Which face this sticker belongs to
  final StickerFace face;
  
  // Color of this sticker
  Color color;
  
  // Transform matrix (for animations)
  vm.Matrix4 transform;

  Sticker({
    required this.row,
    required this.col,
    required this.face,
    required this.color,
    vm.Matrix4? transform,
  }) : transform = transform ?? vm.Matrix4.identity();

  /// Get 3D position of this sticker
  vm.Vector3 get position3D {
    final double size = 1.0; // Cube size units
    final double offset = size / 3; // Offset per sticker
    
    // Convert grid position to 3D coordinates
    double x = 0, y = 0, z = 0;
    
    switch (face) {
      case StickerFace.front: // Z = 1
        x = (col - 1) * offset;
        y = (row - 1) * offset;
        z = size / 2;
        break;
      case StickerFace.back: // Z = -1
        x = (1 - col) * offset; // Flip horizontally
        y = (row - 1) * offset;
        z = -size / 2;
        break;
      case StickerFace.top: // Y = -1
        x = (col - 1) * offset;
        y = -size / 2;
        z = (1 - row) * offset; // Flip depth
        break;
      case StickerFace.bottom: // Y = 1
        x = (col - 1) * offset;
        y = size / 2;
        z = (row - 1) * offset;
        break;
      case StickerFace.left: // X = -1
        x = -size / 2;
        y = (row - 1) * offset;
        z = (1 - col) * offset; // Flip depth
        break;
      case StickerFace.right: // X = 1
        x = size / 2;
        y = (row - 1) * offset;
        z = (col - 1) * offset;
        break;
    }
    
    return vm.Vector3(x, y, z);
  }

  Sticker copy() {
    return Sticker(
      row: row,
      col: col,
      face: face,
      color: color,
      transform: transform.clone(),
    );
  }
}

enum StickerFace {
  front,
  back,
  top,
  bottom,
  left,
  right,
}
