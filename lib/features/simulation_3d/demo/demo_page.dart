import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/cube_controller.dart';
import '../widgets/rubik_cube.dart';

/// Demo page showcasing the 3D Simulation Core
class SimulationDemoPage extends StatefulWidget {
  const SimulationDemoPage({super.key});

  @override
  State<SimulationDemoPage> createState() => _SimulationDemoPageState();
}

class _SimulationDemoPageState extends State<SimulationDemoPage> {
  late final CubeController _controller;
  final GlobalKey<RubikCubeState> _cubeKey = GlobalKey<RubikCubeState>();
  final int _fps = 60;

  @override
  void initState() {
    super.initState();
    _controller = CubeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27), // Dark blue background
      appBar: AppBar(
        title: Text(
          '3D Rubik Simulation',
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: const Color(0xFF1A1F3A),
        elevation: 0,
        actions: [
          // FPS Counter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0080FF).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF0080FF),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$_fps FPS',
                  style: GoogleFonts.dmSans(
                    color: const Color(0xFF0080FF),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) {
          return Column(
            children: [
              // 3D Cube Display Area
              Expanded(
                flex: 3,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF1A1F3A),
                          const Color(0xFF0A0E27),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0080FF).withOpacity(0.1),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: RubikCube(
                        key: _cubeKey,
                        cubeSize: 350,
                        enableGestures: true,
                      ),
                    ),
                  ),
                ),
              ),

              // Controls Section
              Expanded(
                flex: 2,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F3A),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          'Controls',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Drag to rotate • Tap buttons to move faces',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Quick Actions
                        Row(
                          children: [
                            Expanded(
                              child: _buildActionButton(
                                'Scramble',
                                Icons.shuffle,
                                const Color(0xFFFF1493), // Magenta
                                () => _cubeKey.currentState?.scramble(moves: 20),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildActionButton(
                                'Reset',
                                Icons.refresh,
                                const Color(0xFF0080FF), // Electric Blue
                                () => _cubeKey.currentState?.reset(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Face Rotation Controls
                        Text(
                          'Face Rotations',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // R L
                        _buildMoveRow([
                          ('R', () => _cubeKey.currentState?.rotateFace('R')),
                          ("R'", () => _cubeKey.currentState?.rotateFace('R', clockwise: false)),
                          ('L', () => _cubeKey.currentState?.rotateFace('L')),
                          ("L'", () => _cubeKey.currentState?.rotateFace('L', clockwise: false)),
                        ]),
                        const SizedBox(height: 12),

                        // U D
                        _buildMoveRow([
                          ('U', () => _cubeKey.currentState?.rotateFace('U')),
                          ("U'", () => _cubeKey.currentState?.rotateFace('U', clockwise: false)),
                          ('D', () => _cubeKey.currentState?.rotateFace('D')),
                          ("D'", () => _cubeKey.currentState?.rotateFace('D', clockwise: false)),
                        ]),
                        const SizedBox(height: 12),

                        // F B
                        _buildMoveRow([
                          ('F', () => _cubeKey.currentState?.rotateFace('F')),
                          ("F'", () => _cubeKey.currentState?.rotateFace('F', clockwise: false)),
                          ('B', () => _cubeKey.currentState?.rotateFace('B')),
                          ("B'", () => _cubeKey.currentState?.rotateFace('B', clockwise: false)),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.2),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color, width: 2),
        ),
        elevation: 0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoveRow(List<(String, VoidCallback)> moves) {
    return Row(
      children: moves.map((move) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _buildMoveButton(move.$1, move.$2),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMoveButton(String label, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2A2F4A),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
      ),
      child: Text(
        label,
        style: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
