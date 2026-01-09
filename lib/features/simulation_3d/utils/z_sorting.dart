import 'package:vector_math/vector_math_64.dart' as vm;

/// Data structure for a sticker with its world position (for Z-sorting)
class StickerData {
  final int cubieIndex;
  final int faceIndex;
  final double depth;

  const StickerData({
    required this.cubieIndex,
    required this.faceIndex,
    required this.depth,
  });
}

/// Z-sorting algorithm for correct rendering order
class ZSorting {
  /// Sort stickers from back to front for correct transparency and layering
  /// Returns a sorted list of (cubieIndex, faceIndex) pairs
  static List<StickerData> sortStickers({
    required List<dynamic> cubies,
    required vm.Matrix4 viewMatrix,
  }) {
    final List<StickerData> stickers = [];

    // Collect all visible stickers with their depth
    for (int i = 0; i < cubies.length; i++) {
      final cubie = cubies[i];
      final worldTransform = viewMatrix * cubie.transform;

      for (int f = 0; f < cubie.faces.length; f++) {
        final face = cubie.faces[f];
        if (face != null) {
          final depth = face.calculateDepth(worldTransform);
          stickers.add(StickerData(
            cubieIndex: i,
            faceIndex: f,
            depth: depth,
          ));
        }
      }
    }

    // Sort by depth (far to near, so far objects are drawn first)
    stickers.sort((a, b) => a.depth.compareTo(b.depth));

    return stickers;
  }

  /// Alternative: Sort cubies themselves (if rendering entire cubies at once)
  static List<int> sortCubies({
    required List<dynamic> cubies,
    required vm.Matrix4 viewMatrix,
  }) {
    final List<(int index, double depth)> cubieDepths = [];

    for (int i = 0; i < cubies.length; i++) {
      final cubie = cubies[i];
      final worldPos = (viewMatrix * cubie.transform).getTranslation();
      cubieDepths.add((i, worldPos.z));
    }

    // Sort by depth
    cubieDepths.sort((a, b) => a.$2.compareTo(b.$2));

    return cubieDepths.map((e) => e.$1).toList();
  }

  /// Calculate average depth for a cubie (for simplified sorting)
  static double calculateCubieDepth(
    dynamic cubie,
    vm.Matrix4 viewMatrix,
  ) {
    final worldTransform = viewMatrix * cubie.transform;
    return worldTransform.getTranslation().z;
  }

  /// Check if backface culling should hide this face
  /// Returns true if the face is facing away from camera
  static bool shouldCullFace({
    required vm.Vector3 faceNormal,
    required vm.Vector3 viewDirection,
  }) {
    // If dot product is negative, face is pointing away from camera
    return faceNormal.dot(viewDirection) < 0;
  }
}
