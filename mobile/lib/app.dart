import 'package:flutter/material.dart';
import 'features/salat/salat_screen.dart';

class MasjidPulseApp extends StatelessWidget {
  const MasjidPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Masjid Pulse',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF22C55E)),
        useMaterial3: true,
      ),
      home: const SalatScreen(),
    );
  }
}
