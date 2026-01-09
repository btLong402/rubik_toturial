import 'package:vector_math/vector_math_64.dart' as vm;
import 'sticker_face.dart';

/// Represents one of the 27 cubies (sub-cubes) in a 3x3x3 Rubik's Cube
class Cubie {
  /// Discrete position in the cube grid {-1, 0, 1}³
  final int x;
  final int y;
  final int z;

  /// Current transformation matrix (accumulated rotations)
  vm.Matrix4 transform;

  /// The 6 faces of this cubie (some may be internal and not visible)
  final List<StickerFace?> faces;

  Cubie({
    required this.x,
    required this.y,
    required this.z,
    vm.Matrix4? transform,
    List<StickerFace?>? faces,
  })  : transform = transform ?? vm.Matrix4.identity(),
        faces = faces ?? List.filled(6, null);

  /// Create a cubie with its visible sticker faces
  factory Cubie.withStickers(int x, int y, int z) {
    final List<StickerFace?> faces = List.filled(6, null);

    // Only create sticker faces for external surfaces
    // Front face (z == 1)
    if (z == 1) {
      faces[FaceOrientation.front.index] =
          StickerFace.fromOrientation(FaceOrientation.front);
    }
    // Back face (z == -1)
    if (z == -1) {
      faces[FaceOrientation.back.index] =
          StickerFace.fromOrientation(FaceOrientation.back);
    }
    // Left face (x == -1)
    if (x == -1) {
      faces[FaceOrientation.left.index] =
          StickerFace.fromOrientation(FaceOrientation.left);
    }
    // Right face (x == 1)
    if (x == 1) {
      faces[FaceOrientation.right.index] =
          StickerFace.fromOrientation(FaceOrientation.right);
    }
    // Top face (y == -1, Y-axis points down in Flutter)
    if (y == -1) {
      faces[FaceOrientation.top.index] =
          StickerFace.fromOrientation(FaceOrientation.top);
    }
    // Bottom face (y == 1)
    if (y == 1) {
      faces[FaceOrientation.bottom.index] =
          StickerFace.fromOrientation(FaceOrientation.bottom);
    }

    // Initialize transform with position offset
    final initialTransform = vm.Matrix4.identity()
      ..translateByVector3(vm.Vector3(x.toDouble(), y.toDouble(), z.toDouble()));

    return Cubie(
      x: x,
      y: y,
      z: z,
      transform: initialTransform,
      faces: faces,
    );
  }

  /// Check if this is a center cubie (fixed position)
  bool get isCenter => [x.abs(), y.abs(), z.abs()].where((v) => v == 0).length == 2;

  /// Check if this is an edge cubie
  bool get isEdge => [x.abs(), y.abs(), z.abs()].where((v) => v == 0).length == 1;

  /// Check if this is a corner cubie
  bool get isCorner => x.abs() + y.abs() + z.abs() == 3;

  /// Check if this is the invisible center core
  bool get isCore => x == 0 && y == 0 && z == 0;

  /// Get all visible sticker faces
  List<StickerFace> get visibleFaces {
    return faces.whereType<StickerFace>().toList();
  }

  /// Apply a rotation matrix to this cubie
  void applyRotation(vm.Matrix4 rotation) {
    transform = rotation * transform;
  }

  /// Update logical position after a rotation (for re-indexing)
  void updatePosition(int newX, int newY, int newZ) {
    // This would be used after animation completes to update the grid position
    // The actual transform matrix is already updated during rotation
  }

  /// Get the world position of this cubie's center
  vm.Vector3 get worldPosition {
    return transform.getTranslation();
  }

  /// Calculate Z-depth for a specific face for Z-sorting
  double getFaceDepth(FaceOrientation orientation, vm.Matrix4 viewMatrix) {
    final face = faces[orientation.index];
    if (face == null) return 0.0;

    final worldTransform = viewMatrix * transform;
    return face.calculateDepth(worldTransform);
  }

  @override
  String toString() {
    return 'Cubie(pos: ($x, $y, $z), visible: ${visibleFaces.length} faces)';
  }

  /// Create a copy of this cubie
  Cubie copy() {
    return Cubie(
      x: x,
      y: y,
      z: z,
      transform: transform.clone(),
      faces: List.from(faces),
    );
  }
}
