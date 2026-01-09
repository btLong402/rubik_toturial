import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:vector_math/vector_math_64.dart' as vm;
import '../models/cubie_model.dart';
import 'sticker_widget2.dart';

/// Renders all 27 cubies with proper 3D perspective
class CubieRenderer extends StatelessWidget {
  final List<Cubie> cubies;
  final double xAngle;
  final double yAngle;
  final double cubieSize;

  const CubieRenderer({
    super.key,
    required this.cubies,
    required this.xAngle,
    required this.yAngle,
    this.cubieSize = 60.0,
  });

  @override
  Widget build(BuildContext context) {
    // Create rotation matrix
    final rotationMatrix = vm.Matrix4.identity()
      ..rotateX(xAngle)
      ..rotateY(yAngle);

    // Collect all visible stickers with their depths
    final stickers = <_StickerData>[];

    for (final cubie in cubies) {
      // Calculate cubie's world position
      final worldTransform = cubie.transform.clone();
      final position = cubie.position;

      // For each face on this cubie
      cubie.colors.forEach((face, color) {
        if (color == null) return;

        // Calculate face position and normal
        final faceData = _calculateFaceTransform(
          position,
          face,
          worldTransform,
          rotationMatrix,
        );

        if (faceData != null && faceData.normalZ > 0) {
          // Face is visible (pointing towards camera)
          stickers.add(_StickerData(
            color: color,
            transform: faceData.transform,
            depth: faceData.depth,
          ));
        }
      });
    }

    // Sort by depth (back to front)
    stickers.sort((a, b) => a.depth.compareTo(b.depth));

    return Stack(
      alignment: Alignment.center,
      children: stickers.map((sticker) {
        final perspective = vm.Matrix4.identity()..setEntry(3, 2, -0.0012);
        final finalTransform = perspective * sticker.transform;

        return Transform(
          transform: finalTransform,
          alignment: Alignment.center,
          child: StickerWidget(
            color: sticker.color,
            size: cubieSize * 0.92, // Small gap between stickers
          ),
        );
      }).toList(),
    );
  }

  _FaceTransformData? _calculateFaceTransform(
    vm.Vector3 cubiePos,
    CubieFace face,
    vm.Matrix4 cubieTransform,
    vm.Matrix4 viewRotation,
  ) {
    // Face offset from cubie center
    final vm.Vector3 faceOffset;
    final vm.Vector3 faceNormal;
    final vm.Matrix4 faceRotation = vm.Matrix4.identity();

    final double offset = 0.5;

    switch (face) {
      case CubieFace.front:
        faceOffset = vm.Vector3(0, 0, offset);
        faceNormal = vm.Vector3(0, 0, 1);
        break;
      case CubieFace.back:
        faceOffset = vm.Vector3(0, 0, -offset);
        faceNormal = vm.Vector3(0, 0, -1);
        faceRotation.rotateY(math.pi);
        break;
      case CubieFace.top:
        faceOffset = vm.Vector3(0, -offset, 0);
        faceNormal = vm.Vector3(0, -1, 0);
        faceRotation.rotateX(-math.pi / 2);
        break;
      case CubieFace.bottom:
        faceOffset = vm.Vector3(0, offset, 0);
        faceNormal = vm.Vector3(0, 1, 0);
        faceRotation.rotateX(math.pi / 2);
        break;
      case CubieFace.left:
        faceOffset = vm.Vector3(-offset, 0, 0);
        faceNormal = vm.Vector3(-1, 0, 0);
        faceRotation.rotateY(-math.pi / 2);
        break;
      case CubieFace.right:
        faceOffset = vm.Vector3(offset, 0, 0);
        faceNormal = vm.Vector3(1, 0, 0);
        faceRotation.rotateY(math.pi / 2);
        break;
    }

    // Build complete transform
    final transform = vm.Matrix4.identity()
      ..multiply(viewRotation)
      ..translateByVector3(cubiePos)
      ..multiply(cubieTransform)
      ..multiply(faceRotation)
      ..translateByVector3(faceOffset)
      ..scaleByVector3(vm.Vector3(cubieSize, cubieSize, 1.0));

    // Calculate transformed normal for backface culling
    final transformedNormal = viewRotation.transformed3(
      cubieTransform.transformed3(faceNormal).normalized(),
    );

    // Calculate depth (Z coordinate after rotation)
    final faceWorldPos = cubiePos + faceOffset;
    final rotatedPos = viewRotation.transformed3(faceWorldPos);

    return _FaceTransformData(
      transform: transform,
      normalZ: transformedNormal.z,
      depth: rotatedPos.z,
    );
  }
}

class _StickerData {
  final Color color;
  final vm.Matrix4 transform;
  final double depth;

  _StickerData({
    required this.color,
    required this.transform,
    required this.depth,
  });
}

class _FaceTransformData {
  final vm.Matrix4 transform;
  final double normalZ;
  final double depth;

  _FaceTransformData({
    required this.transform,
    required this.normalZ,
    required this.depth,
  });
}
