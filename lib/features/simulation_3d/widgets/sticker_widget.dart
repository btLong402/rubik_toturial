import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import '../models/sticker_face.dart';

/// Widget representing a single sticker face of a cubie
class StickerWidget extends StatelessWidget {
  final StickerFace stickerFace;
  final vm.Matrix4 transform;
  final double size;
  final bool showBorder;

  const StickerWidget({
    super.key,
    required this.stickerFace,
    required this.transform,
    this.size = 50.0,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Transform(
      transform: transform,
      alignment: Alignment.center,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: stickerFace.color,
          border: showBorder
              ? Border.all(
                  color: Colors.black,
                  width: 2.0,
                )
              : null,
          borderRadius: BorderRadius.circular(4.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4.0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
  }
}
