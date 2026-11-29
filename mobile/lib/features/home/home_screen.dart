import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _slugController = TextEditingController();
  bool _alertsEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Masjid Pulse')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Mosque', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _slugController,
              decoration: const InputDecoration(
                labelText: 'Mosque slug',
                hintText: 'e.g. al-iimaan',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                setState(() => _alertsEnabled = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Salat alerts enabled (Phase 1 stub)')),
                );
              },
              child: const Text('Enable Salat Alerts'),
            ),
            const SizedBox(height: 24),
            if (_alertsEnabled)
              const Text('Alerts will be scheduled from the latest snapshot.'),
          ],
        ),
      ),
    );
  }
}
