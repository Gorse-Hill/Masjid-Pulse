import 'package:flutter/material.dart';

import '../../data/models/display_snapshot.dart';
import '../../data/models/mosque_summary.dart';
import '../../services/mosque_directory_client.dart';
import '../../services/snapshot_client.dart';
import '../finder/finder_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _idController = TextEditingController();
  final _client = SnapshotClient();
  DisplaySnapshot? _snapshot;
  bool _loading = false;
  String? _error;

  Future<void> _find() async {
    final picked = await Navigator.of(context).push<MosqueSummary>(
      MaterialPageRoute(builder: (_) => FinderScreen(client: MosqueDirectoryClient())),
    );
    if (picked == null) return;
    _idController.text = '${picked.id}';
    await _load();
  }

  Future<void> _load() async {
    final id = _idController.text.trim();
    if (id.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final snap = await _client.fetchSnapshot(id);
      if (!mounted) return;
      setState(() {
        _snapshot = snap ?? _snapshot;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Scaffold(
      appBar: AppBar(title: const Text('Masjid Pulse')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Mosque', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loading ? null : _find,
              icon: const Icon(Icons.search),
              label: const Text('Find a mosque'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _idController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Mosque ID',
                hintText: 'e.g. 1',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _load,
              child: Text(_loading ? 'Loading…' : 'Load Times'),
            ),
            const SizedBox(height: 24),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
            if (snapshot != null) ...[
              Text(
                snapshot.mosque.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Version ${snapshot.version} · ${snapshot.paused ? 'Paused' : 'Live'}'),
              const SizedBox(height: 16),
              if (snapshot.days.isNotEmpty) ...[
                const Text('Today', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ...snapshot.days.first.prayers.map(
                  (p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [Text(p.name), Text(p.adhan)],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }
}
