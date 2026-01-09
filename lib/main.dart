import 'package:flutter/material.dart';
import 'features/simulation_3d/demo/demo_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rubik 3D Simulation',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0080FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const SimulationDemoPage(),
    );
  }
}

