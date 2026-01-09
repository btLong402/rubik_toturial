import 'package:flutter/material.dart';
import '../models/cube_state.dart';

/// Controller for managing Rubik's Cube interactions and animations
class CubeController extends ChangeNotifier {
  final CubeState _state;
  bool _isAnimating = false;

  CubeController() : _state = CubeState();

  CubeState get state => _state;
  bool get isAnimating => _isAnimating;

  /// Rotate a face with animation
  Future<void> rotateFace(
    CubeFace face, {
    bool clockwise = true,
  }) async {
    if (_isAnimating) return;

    _isAnimating = true;
    _state.rotateFace(face, clockwise: clockwise, animate: true);
    notifyListeners();

    // Wait for animation to complete (250ms as defined in RubikCube)
    await Future.delayed(const Duration(milliseconds: 250));

    _isAnimating = false;
    notifyListeners();
  }

  /// Perform multiple rotations in sequence
  Future<void> performSequence(List<(CubeFace face, bool clockwise)> moves) async {
    for (final move in moves) {
      await rotateFace(move.$1, clockwise: move.$2);
    }
  }

  /// Scramble the cube
  void scramble({int moves = 20}) {
    _state.scramble(moves);
    notifyListeners();
  }

  /// Reset to solved state
  void reset() {
    _state.reset();
    _isAnimating = false;
    notifyListeners();
  }

  /// Quick move helpers
  Future<void> moveR() => rotateFace(CubeFace.right, clockwise: true);
  Future<void> moveRPrime() => rotateFace(CubeFace.right, clockwise: false);
  Future<void> moveL() => rotateFace(CubeFace.left, clockwise: true);
  Future<void> moveLPrime() => rotateFace(CubeFace.left, clockwise: false);
  Future<void> moveU() => rotateFace(CubeFace.up, clockwise: true);
  Future<void> moveUPrime() => rotateFace(CubeFace.up, clockwise: false);
  Future<void> moveD() => rotateFace(CubeFace.down, clockwise: true);
  Future<void> moveDPrime() => rotateFace(CubeFace.down, clockwise: false);
  Future<void> moveF() => rotateFace(CubeFace.front, clockwise: true);
  Future<void> moveFPrime() => rotateFace(CubeFace.front, clockwise: false);
  Future<void> moveB() => rotateFace(CubeFace.back, clockwise: true);
  Future<void> moveBPrime() => rotateFace(CubeFace.back, clockwise: false);
}
