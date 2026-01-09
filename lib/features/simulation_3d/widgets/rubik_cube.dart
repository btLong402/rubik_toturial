import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:vector_math/vector_math_64.dart' as vm;
import '../models/sticker_model.dart';
import 'sticker_renderer.dart';

/// 3D Rubik's Cube with 54 individual stickers
class RubikCube extends StatefulWidget {
  final double cubeSize;
  final bool enableGestures;

  const RubikCube({
    super.key,
    this.cubeSize = 300.0,
    this.enableGestures = true,
  });

  @override
  State<RubikCube> createState() => RubikCubeState();
}

class RubikCubeState extends State<RubikCube> with SingleTickerProviderStateMixin {
  double _xAngle = -math.pi / 5;
  double _yAngle = math.pi / 4.5;
  Offset _lastOffset = Offset.zero;
  
  // All 54 stickers
  late List<Sticker> _stickers;
  
  // Animation
  late AnimationController _animController;
  Animation<double>? _rotationAnimation;
  bool _isAnimating = false;
  String? _animatingFace;
  bool _animatingClockwise = true;
  List<Sticker>? _animatingStickers;

  @override
  void initState() {
    super.initState();
    _initializeStickers();
    
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    _animController.addListener(() {
      if (_animatingStickers != null && _rotationAnimation != null) {
        _applyAnimationTransform();
        setState(() {});
      }
    });

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishRotation();
      }
    });
  }

  void _initializeStickers() {
    _stickers = [];
    
    // Define colors for each face
    final colors = {
      StickerFace.front: const Color(0xFF4CAF50),  // Green
      StickerFace.back: const Color(0xFF2196F3),   // Blue
      StickerFace.top: Colors.white,                // White
      StickerFace.bottom: const Color(0xFFFFEB3B), // Yellow
      StickerFace.left: const Color(0xFFFF5722),   // Orange
      StickerFace.right: const Color(0xFFF44336),  // Red
    };

    // Create 9 stickers for each of the 6 faces = 54 total
    for (final face in StickerFace.values) {
      for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 3; col++) {
          _stickers.add(Sticker(
            row: row,
            col: col,
            face: face,
            color: colors[face]!,
          ));
        }
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void reset() {
    setState(() {
      _initializeStickers();
      _isAnimating = false;
      _animatingStickers = null;
    });
  }

  void scramble({int moves = 20}) {
    final random = math.Random();
    final allFaces = ['R', 'L', 'U', 'D', 'F', 'B'];
    
    for (int i = 0; i < moves; i++) {
      final face = allFaces[random.nextInt(allFaces.length)];
      final clockwise = random.nextBool();
      _rotateImmediate(face, clockwise);
    }
    setState(() {});
  }

  Future<void> rotateFace(String face, {bool clockwise = true}) async {
    if (_isAnimating) return;
    
    setState(() {
      _isAnimating = true;
      _animatingFace = face;
      _animatingClockwise = clockwise;
      _animatingStickers = _getStickersInSlice(face);
      
      // Reset transforms
      for (final sticker in _animatingStickers!) {
        sticker.transform = vm.Matrix4.identity();
      }
      
      final targetAngle = clockwise ? math.pi / 2 : -math.pi / 2;
      _rotationAnimation = Tween<double>(
        begin: 0.0,
        end: targetAngle,
      ).animate(CurvedAnimation(
        parent: _animController,
        curve: Curves.easeInOutCubic,
      ));
    });
    
    await _animController.forward(from: 0.0);
  }

  void _applyAnimationTransform() {
    if (_animatingStickers == null || _rotationAnimation == null) return;

    final angle = _rotationAnimation!.value;
    final rotationMatrix = _createRotationMatrix(_animatingFace!, angle);
    
    for (final sticker in _animatingStickers!) {
      sticker.transform = rotationMatrix;
    }
  }

  vm.Matrix4 _createRotationMatrix(String face, double angle) {
    final matrix = vm.Matrix4.identity();
    
    switch (face) {
      case 'R':
      case 'L':
        matrix.rotateX(face == 'R' ? angle : -angle);
        break;
      case 'U':
      case 'D':
        matrix.rotateY(face == 'U' ? -angle : angle);
        break;
      case 'F':
      case 'B':
        matrix.rotateZ(face == 'F' ? -angle : angle);
        break;
    }
    
    return matrix;
  }

  void _finishRotation() {
    if (_animatingStickers == null) return;

    // Update sticker positions after rotation
    _remapStickersAfterRotation(_animatingFace!, _animatingClockwise);
    
    // Reset transforms
    for (final sticker in _animatingStickers!) {
      sticker.transform = vm.Matrix4.identity();
    }
    
    setState(() {
      _isAnimating = false;
      _animatingStickers = null;
      _animatingFace = null;
    });
  }

  void _rotateImmediate(String face, bool clockwise) {
    _remapStickersAfterRotation(face, clockwise);
  }

  List<Sticker> _getStickersInSlice(String face) {
    switch (face) {
      case 'R': // Right column (col=2) on F, T, B, Bo faces
        return _stickers.where((s) =>
          (s.face == StickerFace.front && s.col == 2) ||
          (s.face == StickerFace.top && s.col == 2) ||
          (s.face == StickerFace.back && s.col == 0) || // Flipped
          (s.face == StickerFace.bottom && s.col == 2) ||
          s.face == StickerFace.right
        ).toList();
        
      case 'L': // Left column (col=0)
        return _stickers.where((s) =>
          (s.face == StickerFace.front && s.col == 0) ||
          (s.face == StickerFace.top && s.col == 0) ||
          (s.face == StickerFace.back && s.col == 2) || // Flipped
          (s.face == StickerFace.bottom && s.col == 0) ||
          s.face == StickerFace.left
        ).toList();
        
      case 'U': // Top row (row=0)
        return _stickers.where((s) =>
          (s.face == StickerFace.front && s.row == 0) ||
          (s.face == StickerFace.left && s.row == 0) ||
          (s.face == StickerFace.back && s.row == 0) ||
          (s.face == StickerFace.right && s.row == 0) ||
          s.face == StickerFace.top
        ).toList();
        
      case 'D': // Bottom row (row=2)
        return _stickers.where((s) =>
          (s.face == StickerFace.front && s.row == 2) ||
          (s.face == StickerFace.left && s.row == 2) ||
          (s.face == StickerFace.back && s.row == 2) ||
          (s.face == StickerFace.right && s.row == 2) ||
          s.face == StickerFace.bottom
        ).toList();
        
      case 'F': // Front face + edges
        return _stickers.where((s) =>
          s.face == StickerFace.front ||
          (s.face == StickerFace.top && s.row == 2) ||
          (s.face == StickerFace.right && s.col == 0) ||
          (s.face == StickerFace.bottom && s.row == 0) ||
          (s.face == StickerFace.left && s.col == 2)
        ).toList();
        
      case 'B': // Back face + edges
        return _stickers.where((s) =>
          s.face == StickerFace.back ||
          (s.face == StickerFace.top && s.row == 0) ||
          (s.face == StickerFace.left && s.col == 0) ||
          (s.face == StickerFace.bottom && s.row == 2) ||
          (s.face == StickerFace.right && s.col == 2)
        ).toList();
        
      default:
        return [];
    }
  }

  void _remapStickersAfterRotation(String face, bool clockwise) {
    // This is complex - for now just swap colors in a cycle
    // TODO: Full implementation with proper sticker position tracking
    final stickers = _getStickersInSlice(face);
    
    // Store original colors
    final originalColors = stickers.map((s) => s.color).toList();
    
    // Rotate colors (simplified for now)
    if (clockwise) {
      for (int i = 0; i < stickers.length; i++) {
        stickers[i].color = originalColors[(i + stickers.length ~/ 4) % stickers.length];
      }
    } else {
      for (int i = 0; i < stickers.length; i++) {
        stickers[i].color = originalColors[(i - stickers.length ~/ 4) % stickers.length];
      }
    }
  }

  void _onPanStart(DragStartDetails details) {
    _lastOffset = details.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      final dx = details.localPosition.dx - _lastOffset.dx;
      final dy = details.localPosition.dy - _lastOffset.dy;
      _yAngle -= dx * 0.01;
      _xAngle += dy * 0.01;
      _xAngle = _xAngle.clamp(-math.pi / 2.2, math.pi / 2.2);
      _lastOffset = details.localPosition;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: widget.enableGestures ? _onPanStart : null,
      onPanUpdate: widget.enableGestures ? _onPanUpdate : null,
      child: Container(
        width: widget.cubeSize,
        height: widget.cubeSize,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: StickerRenderer(
          stickers: _stickers,
          xAngle: _xAngle,
          yAngle: _yAngle,
          stickerSize: widget.cubeSize / 5.5,
        ),
      ),
    );
  }
}
