import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

/// Represents a single cubie (1/27 of the Rubik's cube)
class Cubie {
  // Discrete position in 3x3x3 grid (-1, 0, 1 for each axis)
  final int x, y, z;
  
  // Transform matrix for this cubie (for rotations)
  vm.Matrix4 transform;
  
  // Colors for each visible face (null if face is internal)
  final Map<CubieFace, Color?> colors;

  Cubie({
    required this.x,
    required this.y,
    required this.z,
    required this.transform,
    required this.colors,
  });

  /// Create a cubie at initial solved position
  factory Cubie.initial(int x, int y, int z) {
    final colors = <CubieFace, Color?>{};
    
    // Assign colors based on which faces are visible
    if (z == 1) colors[CubieFace.front] = const Color(0xFF4CAF50); // Green
    if (z == -1) colors[CubieFace.back] = const Color(0xFF2196F3);  // Blue
    if (y == -1) colors[CubieFace.top] = Colors.white;              // White
    if (y == 1) colors[CubieFace.bottom] = const Color(0xFFFFEB3B); // Yellow
    if (x == -1) colors[CubieFace.left] = const Color(0xFFFF5722);  // Orange
    if (x == 1) colors[CubieFace.right] = const Color(0xFFF44336);  // Red
    
    return Cubie(
      x: x,
      y: y,
      z: z,
      transform: vm.Matrix4.identity(),
      colors: colors,
    );
  }

  /// Get position in 3D space accounting for transform
  vm.Vector3 get position {
    final pos = vm.Vector3(x.toDouble(), y.toDouble(), z.toDouble());
    return transform.transformed3(pos);
  }

  Cubie copy() {
    return Cubie(
      x: x,
      y: y,
      z: z,
      transform: transform.clone(),
      colors: Map.from(colors),
    );
  }
}

enum CubieFace {
  front,  // +Z
  back,   // -Z
  top,    // -Y
  bottom, // +Y
  left,   // -X
  right,  // +X
}
