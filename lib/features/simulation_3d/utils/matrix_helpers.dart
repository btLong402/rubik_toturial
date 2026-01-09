import 'package:vector_math/vector_math_64.dart' as vm;
import 'dart:math' as math;

/// Helper functions for Matrix4 operations in 3D space
class MatrixHelpers {
  /// Create a rotation matrix around the X-axis
  static vm.Matrix4 rotationX(double angle) {
    return vm.Matrix4.identity()..rotateX(angle);
  }

  /// Create a rotation matrix around the Y-axis
  static vm.Matrix4 rotationY(double angle) {
    return vm.Matrix4.identity()..rotateY(angle);
  }

  /// Create a rotation matrix around the Z-axis
  static vm.Matrix4 rotationZ(double angle) {
    return vm.Matrix4.identity()..rotateZ(angle);
  }

  /// Rotate a matrix around a pivot point
  /// This is essential for rotating cube faces around the center
  static vm.Matrix4 rotateAroundPivot({
    required vm.Matrix4 currentTransform,
    required vm.Vector3 pivot,
    required vm.Vector3 axis,
    required double angle,
  }) {
    // Step 1: Translate to origin
    final translateToOrigin = vm.Matrix4.identity()
      ..translateByVector3(vm.Vector3(-pivot.x, -pivot.y, -pivot.z));

    // Step 2: Perform rotation
    final rotation = vm.Matrix4.identity()..rotate(axis, angle);

    // Step 3: Translate back
    final translateBack = vm.Matrix4.identity()
      ..translateByVector3(pivot);

    // Combine: translateBack * rotation * translateToOrigin * currentTransform
    return translateBack * rotation * translateToOrigin * currentTransform;
  }

  /// Create a perspective transformation matrix
  /// The perspective parameter controls the "strength" of the perspective effect
  /// Typical values: 0.001 for subtle, 0.003 for strong
  static vm.Matrix4 perspective(double perspective) {
    return vm.Matrix4.identity()..setEntry(3, 2, perspective);
  }

  /// Interpolate between two matrices for smooth animations
  /// t ranges from 0.0 (start) to 1.0 (end)
  static vm.Matrix4 lerp(vm.Matrix4 start, vm.Matrix4 end, double t) {
    final result = vm.Matrix4.identity();
    for (int i = 0; i < 16; i++) {
      result.storage[i] = 
        start.storage[i] + (end.storage[i] - start.storage[i]) * t;
    }
    return result;
  }

  /// Convert a quaternion to a rotation matrix
  static vm.Matrix4 fromQuaternion(vm.Quaternion q) {
    return vm.Matrix4.identity()..setFromTranslationRotation(
      vm.Vector3.zero(),
      q,
    );
  }

  /// Create a rotation matrix from Euler angles
  static vm.Matrix4 fromEuler(double x, double y, double z) {
    return vm.Matrix4.identity()
      ..rotateX(x)
      ..rotateY(y)
      ..rotateZ(z);
  }

  /// Calculate the world position of a point after transformation
  static vm.Vector3 transformPoint(vm.Matrix4 matrix, vm.Vector3 point) {
    return matrix.transform3(point);
  }

  /// Create a translation matrix
  static vm.Matrix4 translation(double x, double y, double z) {
    return vm.Matrix4.identity()..translateByVector3(vm.Vector3(x, y, z));
  }

  /// Create a scale matrix
  static vm.Matrix4 scale(double x, double y, double z) {
    return vm.Matrix4.identity()..scaleByVector3(vm.Vector3(x, y, z));
  }

  /// Decompose a matrix into rotation quaternion and translation
  static ({vm.Quaternion rotation, vm.Vector3 translation}) decompose(
    vm.Matrix4 matrix,
  ) {
    final translation = vm.Vector3(
      matrix.getTranslation().x,
      matrix.getTranslation().y,
      matrix.getTranslation().z,
    );

    final rotation = vm.Quaternion.identity();
    matrix.decompose(translation, rotation, vm.Vector3.zero());

    return (rotation: rotation, translation: translation);
  }

  /// Convert degrees to radians
  static double toRadians(double degrees) {
    return degrees * math.pi / 180.0;
  }

  /// Convert radians to degrees
  static double toDegrees(double radians) {
    return radians * 180.0 / math.pi;
  }
}
