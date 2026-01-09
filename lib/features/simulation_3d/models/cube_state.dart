import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import 'cubie.dart';
import '../utils/matrix_helpers.dart';

/// Enum for the six faces of a Rubik's Cube
enum CubeFace {
  right, // R
  left, // L
  up, // U
  down, // D
  front, // F
  back, // B
}

/// Represents the complete state of a 3x3x3 Rubik's Cube
class CubeState {
  /// All 27 cubies (26 visible + 1 invisible center)
  final List<Cubie> cubies;

  /// Global rotation for camera/orbit control
  vm.Quaternion globalRotation;

  /// Current animation state
  AnimationState? currentAnimation;

  /// List of callbacks to notify when state changes
  final List<VoidCallback> _listeners = [];

  CubeState({
    List<Cubie>? cubies,
    vm.Quaternion? globalRotation,
    this.currentAnimation,
  })  : cubies = cubies ?? _createInitialCubies(),
        globalRotation = globalRotation ?? vm.Quaternion.identity();

  /// Create the initial solved cube state with all 27 cubies
  static List<Cubie> _createInitialCubies() {
    final List<Cubie> result = [];

    for (int x = -1; x <= 1; x++) {
      for (int y = -1; y <= 1; y++) {
        for (int z = -1; z <= 1; z++) {
          result.add(Cubie.withStickers(x, y, z));
        }
      }
    }

    return result;
  }

  /// Get cubies that belong to a specific face
  List<Cubie> getCubiesForFace(CubeFace face) {
    switch (face) {
      case CubeFace.right:
        return cubies.where((c) => c.x == 1).toList();
      case CubeFace.left:
        return cubies.where((c) => c.x == -1).toList();
      case CubeFace.up:
        return cubies.where((c) => c.y == -1).toList(); // Y-axis points down
      case CubeFace.down:
        return cubies.where((c) => c.y == 1).toList();
      case CubeFace.front:
        return cubies.where((c) => c.z == 1).toList();
      case CubeFace.back:
        return cubies.where((c) => c.z == -1).toList();
    }
  }

  /// Rotate a face (R, L, U, D, F, B)
  void rotateFace(CubeFace face, {bool clockwise = true, bool animate = true}) {
    final targetCubies = getCubiesForFace(face);
    final axis = _getAxisForFace(face);
    final angle = clockwise ? math.pi / 2 : -math.pi / 2;

    if (animate) {
      // Set up animation state
      currentAnimation = AnimationState(
        face: face,
        targetCubies: targetCubies,
        axis: axis,
        targetAngle: angle,
        currentAngle: 0.0,
      );
      _notifyListeners(); // Notify that animation started
    } else {
      // Immediately apply rotation
      _applyRotation(targetCubies, axis, angle);
    }
  }

  /// Get the rotation axis for a given face
  vm.Vector3 _getAxisForFace(CubeFace face) {
    switch (face) {
      case CubeFace.right:
      case CubeFace.left:
        return vm.Vector3(1, 0, 0); // X-axis
      case CubeFace.up:
      case CubeFace.down:
        return vm.Vector3(0, 1, 0); // Y-axis
      case CubeFace.front:
      case CubeFace.back:
        return vm.Vector3(0, 0, 1); // Z-axis
    }
  }

  /// Apply rotation transform to cubies
  void _applyRotation(List<Cubie> targetCubies, vm.Vector3 axis, double angle) {
    final rotationMatrix = MatrixHelpers.rotateAroundPivot(
      currentTransform: vm.Matrix4.identity(),
      pivot: vm.Vector3.zero(), // Rotate around cube center
      axis: axis,
      angle: angle,
    );

    for (final cubie in targetCubies) {
      cubie.applyRotation(rotationMatrix);
    }

    // Update logical positions after rotation (for next move calculations)
    _updateLogicalPositions(targetCubies, axis, angle);
  }

  /// Update discrete (x,y,z) positions after rotation completes
  void _updateLogicalPositions(
    List<Cubie> rotatedCubies,
    vm.Vector3 axis,
    double angle,
  ) {
    // Determine which coordinate changes based on axis
    // This is complex - for now, we'll rely on transform matrices
    // In a full implementation, this would remap the cubie positions
  }

  /// Update animation progress (call this from animation controller)
  void updateAnimation(double progress) {
    if (currentAnimation == null) return;

    final anim = currentAnimation!;
    final currentAngle = anim.targetAngle * progress;

    // Calculate incremental rotation since last frame
    final deltaAngle = currentAngle - anim.currentAngle;

    if (deltaAngle.abs() > 0.001) {
      final deltaRotation = MatrixHelpers.rotateAroundPivot(
        currentTransform: vm.Matrix4.identity(),
        pivot: vm.Vector3.zero(),
        axis: anim.axis,
        angle: deltaAngle,
      );

      for (final cubie in anim.targetCubies) {
        cubie.applyRotation(deltaRotation);
      }

      anim.currentAngle = currentAngle;
    }

    // Animation complete
    if (progress >= 1.0) {
      _updateLogicalPositions(anim.targetCubies, anim.axis, anim.targetAngle);
      currentAnimation = null;
    }
  }

  /// Scramble the cube with random moves
  void scramble(int moveCount) {
    final random = math.Random();
    final faces = CubeFace.values;

    for (int i = 0; i < moveCount; i++) {
      final face = faces[random.nextInt(faces.length)];
      final clockwise = random.nextBool();
      rotateFace(face, clockwise: clockwise, animate: false);
    }
  }

  /// Reset to solved state
  void reset() {
    cubies.clear();
    cubies.addAll(_createInitialCubies());
    globalRotation = vm.Quaternion.identity();
    currentAnimation = null;
  }

  /// Create a copy of this state
  CubeState copy() {
    return CubeState(
      cubies: cubies.map((c) => c.copy()).toList(),
      globalRotation: vm.Quaternion.copy(globalRotation),
      currentAnimation: currentAnimation,
    );
  }

  /// Add a listener for state changes
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  /// Remove a listener
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Notify all listeners
  void _notifyListeners() {
    for (final listener in [..._listeners]) {
      listener();
    }
  }
}

/// Represents the current animation state for a face rotation
class AnimationState {
  final CubeFace face;
  final List<Cubie> targetCubies;
  final vm.Vector3 axis;
  final double targetAngle;
  double currentAngle;

  AnimationState({
    required this.face,
    required this.targetCubies,
    required this.axis,
    required this.targetAngle,
    this.currentAngle = 0.0,
  });
}
