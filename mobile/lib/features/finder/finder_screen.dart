import 'package:flutter/material.dart';

import '../../data/models/mosque_summary.dart';
import '../../services/device_location.dart';
import '../../services/mosque_directory_client.dart';

/// Find a mosque near the phone or by name. Pops with the chosen [MosqueSummary].
class FinderScreen extends StatefulWidget {
  const FinderScreen({super.key, required this.client, this.locate = deviceLocation});

  final MosqueDirectoryClient client;
  final Future<LatLng?> Function() locate;

  @override
  State<FinderScreen> createState() => _FinderScreenState();
}

class _FinderScreenState extends State<FinderScreen> {
  final _queryController = TextEditingController();
  List<MosqueSummary>? _results;
  bool _loading = false;
  String? _message;

  Future<void> _run(Future<List<MosqueSummary>> Function() search) async {
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final found = await search();
      if (!mounted) return;
      setState(() {
        _results = found;
        _message = found.isEmpty ? 'No mosques found. Try a wider search or a name.' : null;
      });
    } on DirectoryException catch (e) {
      if (!mounted) return;
      setState(() => _message = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'Could not reach the server. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _near() async {
    final position = await widget.locate();
    if (!mounted) return;
    if (position == null) {
      setState(() => _message = 'Location is off or not allowed. Search by name or city instead.');
      return;
    }
    await _run(() => widget.client.search(lat: position.lat, lng: position.lng));
  }

  Future<void> _byName() async {
    final q = _queryController.text.trim();
    if (q.isEmpty) return;
    await _run(() => widget.client.search(query: q));
  }

  @override
  Widget build(BuildContext context) {
    final results = _results ?? const <MosqueSummary>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Find a mosque')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _loading ? null : _near,
              icon: const Icon(Icons.my_location),
              label: const Text('Mosques near me'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _queryController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _byName(),
              decoration: InputDecoration(
                labelText: 'Mosque name or city',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search),
                  onPressed: _loading ? null : _byName,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_message!),
              ),
            Expanded(
              child: ListView.separated(
                itemCount: results.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final m = results[i];
                  return ListTile(
                    title: Text(m.name),
                    subtitle: Text([if (m.city != null) m.city!, m.distanceLabel]
                        .where((s) => s.isNotEmpty)
                        .join(' · ')),
                    onTap: () => Navigator.of(context).pop(m),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }
}
