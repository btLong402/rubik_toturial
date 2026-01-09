import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:vector_math/vector_math_64.dart' as vm;
import '../models/sticker_model.dart';
import 'sticker_widget2.dart';

/// Renders 54 stickers with Z-sorting and perspective
class StickerRenderer extends StatelessWidget {
  final List<Sticker> stickers;
  final double xAngle;
  final double yAngle;
  final double stickerSize;

  const StickerRenderer({
    super.key,
    required this.stickers,
    required this.xAngle,
    required this.yAngle,
    this.stickerSize = 55.0,
  });

  @override
  Widget build(BuildContext context) {
    // Create view rotation matrix
    final viewRotation = vm.Matrix4.identity()
      ..rotateX(xAngle)
      ..rotateY(yAngle);

    // Collect all stickers with depth for Z-sorting
    final stickerData = <_StickerRenderData>[];

    for (final sticker in stickers) {
      final pos3D = sticker.position3D;
      
      // Apply sticker's transform (for animations)
      final transformedPos = sticker.transform.transformed3(pos3D);
      
      // Apply view rotation
      final viewPos = viewRotation.transformed3(transformedPos);
      
      // Calculate face normal
      final normal = _getFaceNormal(sticker.face);
      final transformedNormal = viewRotation.transformed3(
        sticker.transform.transformed3(normal).normalized(),
      );
      
      // Only render if facing camera (backface culling)
      if (transformedNormal.z > 0) {
        // Build complete transform
        // CRITICAL: Translate using original position, THEN rotate
        final faceRot = _getFaceRotation(sticker.face);
        final pos3D = sticker.position3D;
        
        final transform = vm.Matrix4.identity()
          ..setEntry(3, 2, -0.0012) // Perspective
          ..rotateX(xAngle)
          ..rotateY(yAngle)
          ..translateByVector3(pos3D * 100) // Translate to position
          ..multiply(faceRot) // THEN rotate face
          ..multiply(sticker.transform) // THEN apply animation
          ..scaleByVector3(vm.Vector3(stickerSize, stickerSize, 1.0));

        stickerData.add(_StickerRenderData(
          sticker: sticker,
          transform: transform,
          depth: viewPos.z,
        ));
      }
    }

    // Sort by depth (back to front)
    stickerData.sort((a, b) => a.depth.compareTo(b.depth));

    return Stack(
      alignment: Alignment.center,
      children: stickerData.map((data) {
        return Transform(
          transform: data.transform,
          alignment: Alignment.center,
          child: StickerWidget(
            color: data.sticker.color,
            size: stickerSize * 0.92, // Small gap
          ),
        );
      }).toList(),
    );
  }

  vm.Vector3 _getFaceNormal(StickerFace face) {
    switch (face) {
      case StickerFace.front:
        return vm.Vector3(0, 0, 1);
      case StickerFace.back:
        return vm.Vector3(0, 0, -1);
      case StickerFace.top:
        return vm.Vector3(0, -1, 0);
      case StickerFace.bottom:
        return vm.Vector3(0, 1, 0);
      case StickerFace.left:
        return vm.Vector3(-1, 0, 0);
      case StickerFace.right:
        return vm.Vector3(1, 0, 0);
    }
  }

  vm.Matrix4 _getFaceRotation(StickerFace face) {
    final matrix = vm.Matrix4.identity();
    
    switch (face) {
      case StickerFace.front:
        // No rotation needed
        break;
      case StickerFace.back:
        matrix.rotateY(math.pi);
        break;
      case StickerFace.top:
        matrix.rotateX(-math.pi / 2);
        break;
      case StickerFace.bottom:
        matrix.rotateX(math.pi / 2);
        break;
      case StickerFace.left:
        matrix.rotateY(-math.pi / 2);
        break;
      case StickerFace.right:
        matrix.rotateY(math.pi / 2);
        break;
    }
    
    return matrix;
  }
}

class _StickerRenderData {
  final Sticker sticker;
  final vm.Matrix4 transform;
  final double depth;

  _StickerRenderData({
    required this.sticker,
    required this.transform,
    required this.depth,
  });
}
