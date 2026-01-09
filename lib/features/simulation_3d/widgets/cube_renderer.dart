import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vector;
import 'cube_face.dart' as widget;

/// Renders the 3D Rubik's Cube using Matrix4 transforms
class CubeRenderer extends StatelessWidget {
  final double xAngle;
  final double yAngle;
  final List<List<Color>> faceColors;
  final String? animatingFace; // Which face is rotating (R, L, U, D, F, B)
  final double animationAngle; // Current rotation angle

  const CubeRenderer({
    super.key,
    required this.xAngle,
    required this.yAngle,
    required this.faceColors,
    this.animatingFace,
    this.animationAngle = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    if (faceColors.length < 6) return const SizedBox();

    // Define the 6 faces with their base transformations
    final List<Map<String, dynamic>> faces = [
      {
        'id': 0, // Front (Green)
        'baseTransform': Matrix4.identity()..translateByVector3(vector.Vector3(0, 0, 100))
      },
      {
        'id': 1, // Back (Blue)
        'baseTransform': Matrix4.identity()
          ..translateByVector3(vector.Vector3(0, 0, -100))
          ..rotateY(math.pi)
      },
      {
        'id': 2, // Top (White)
        'baseTransform': Matrix4.identity()
          ..translateByVector3(vector.Vector3(0, -100, 0))
          ..rotateX(-math.pi / 2)
      },
      {
        'id': 3, // Bottom (Yellow)
        'baseTransform': Matrix4.identity()
          ..translateByVector3(vector.Vector3(0, 100, 0))
          ..rotateX(math.pi / 2)
      },
      {
        'id': 4, // Left (Orange)
        'baseTransform': Matrix4.identity()
          ..translateByVector3(vector.Vector3(-100, 0, 0))
          ..rotateY(-math.pi / 2)
      },
      {
        'id': 5, // Right (Red)
        'baseTransform': Matrix4.identity()
          ..translateByVector3(vector.Vector3(100, 0, 0))
          ..rotateY(math.pi / 2)
      },
    ];

    // Create rotation matrix from angles
    final Matrix4 rotationMatrix = Matrix4.identity()
      ..rotateX(xAngle)
      ..rotateY(yAngle);

    // Z-sort faces for correct rendering order
    faces.sort((a, b) {
      final Matrix4 transformA = a['baseTransform'] as Matrix4;
      final Matrix4 transformB = b['baseTransform'] as Matrix4;

      final vector.Vector3 zA = rotationMatrix.transformed3(transformA.getTranslation());
      final vector.Vector3 zB = rotationMatrix.transformed3(transformB.getTranslation());

      return zA.z.compareTo(zB.z);
    });

    return Stack(
      alignment: Alignment.center,
      children: faces.map((face) {
        final int id = face['id'] as int;
        final Matrix4 baseTransform = face['baseTransform'] as Matrix4;

        // Apply rotation animation if this face is being rotated
        Matrix4 animatedTransform = baseTransform.clone();
        if (animatingFace != null && animationAngle != 0.0) {
          animatedTransform = _applyFaceRotation(
            id,
            animatedTransform,
            animatingFace!,
            animationAngle,
          );
        }

        // Combine perspective + rotation + base transform
        final Matrix4 transform = Matrix4.identity()
          ..setEntry(3, 2, -0.001) // Perspective!
          ..rotateX(xAngle)
          ..rotateY(yAngle)
          ..multiply(animatedTransform);

        return Transform(
          transform: transform,
          alignment: Alignment.center,
          child: widget.CubeFace(colors: faceColors[id]),
        );
      }).toList(),
    );
  }

  // Apply rotation to face during animation
  Matrix4 _applyFaceRotation(
    int faceId,
    Matrix4 baseTransform,
    String rotatingFace,
    double angle,
  ) {
    final result = baseTransform.clone();

    switch (rotatingFace) {
      case 'R': // Right face
        if (faceId == 5) { // The right face itself
          result.rotateX(angle);
        }
        break;
      case 'L': // Left face
        if (faceId == 4) {
          result.rotateX(-angle);
        }
        break;
      case 'U': // Up/Top face
        if (faceId == 2) {
          result.rotateY(-angle);
        }
        break;
      case 'D': // Down/Bottom face
        if (faceId == 3) {
          result.rotateY(angle);
        }
        break;
      case 'F': // Front face
        if (faceId == 0) {
          result.rotateZ(-angle);
        }
        break;
      case 'B': // Back face
        if (faceId == 1) {
          result.rotateZ(angle);
        }
        break;
    }

    return result;
  }
}
