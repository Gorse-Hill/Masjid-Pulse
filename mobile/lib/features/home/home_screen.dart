import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/snapshot_client.dart';
import '../../data/models/display_snapshot.dart';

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
  Position? _position;

  Future<void> _detectLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      setState(() {
        _position = pos;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Location unavailable: $e';
        _loading = false;
      });
    }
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
      setState(() {
        _snapshot = snap;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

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
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _idController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Mosque ID',
                      hintText: 'e.g. 1',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filled(
                  onPressed: _loading ? null : _detectLocation,
                  icon: const Icon(Icons.my_location),
                  tooltip: 'Use my location',
                ),
              ],
            ),
            if (_position != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Location: ${_position!.latitude.toStringAsFixed(4)}, ${_position!.longitude.toStringAsFixed(4)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _load,
              child: Text(_loading ? 'Loading…' : 'Load Times'),
            ),
            const SizedBox(height: 24),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_snapshot != null) ...[
              Text(
                _snapshot!.mosque.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Version ${_snapshot!.version} · ${_snapshot!.paused ? 'Paused' : 'Live'}'),
              const SizedBox(height: 16),
              if (_snapshot!.days.isNotEmpty) ...[
                const Text('Today', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ..._snapshot!.days.first.prayers.map(
                  (p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(p.name),
                        Text(p.adhan),
                      ],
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
