import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../services/device_location.dart';
import '../../services/salat_alerts.dart';
import '../home/home_screen.dart';

const _methods = <String, String>{
  'MWL': 'Muslim World League',
  'Egyptian': 'Egyptian General Authority',
  'Karachi': 'University of Islamic Sciences, Karachi',
  'UmmAlQura': 'Umm al-Qura, Makkah',
  'NorthAmerica': 'ISNA, North America',
  'Dubai': 'Dubai',
  'Qatar': 'Qatar',
  'Kuwait': 'Kuwait',
  'Singapore': 'Singapore',
  'Turkey': 'Turkey (Diyanet)',
  'MoonsightingCommittee': 'Moonsighting Committee',
};

/// Private, on-device prayer alerts. Same idea as the Android Salat Alert app: times are calculated
/// on the phone for the next days and scheduled as local notifications, with no account or server.
class SalatScreen extends StatefulWidget {
  const SalatScreen({super.key, SalatAlerts? alerts}) : _alerts = alerts;

  final SalatAlerts? _alerts;

  @override
  State<SalatScreen> createState() => _SalatScreenState();
}

class _SalatScreenState extends State<SalatScreen> {
  late final SalatAlerts _alerts = widget._alerts ?? SalatAlerts();
  final _city = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _zone = TextEditingController();
  var _prefs = SalatPrefs.defaults();
  List<PlannedAlert> _plan = const [];
  String? _message;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await Hive.initFlutter();
      final box = await Hive.openBox('salat');
      final saved = box.get('prefs');
      if (saved is Map) _prefs = SalatPrefs.fromMap(saved);
    } catch (_) {
      // Storage unavailable: keep the defaults and keep the screen usable.
    }
    _fill();
    setState(() => _ready = true);
    // Rebuild the schedule every time the app opens, so the 64-alert iOS limit never runs dry.
    if (_prefs.enabled.values.any((v) => v)) await _save(quiet: true);
  }

  void _fill() {
    _city.text = _prefs.city;
    _lat.text = _prefs.latitude.toString();
    _lng.text = _prefs.longitude.toString();
    _zone.text = _prefs.timezone;
  }

  Future<void> _useLocation() async {
    final here = await deviceLocation();
    if (!mounted) return;
    if (here == null) {
      setState(() => _message = 'Location is off or not allowed. Enter the coordinates by hand.');
      return;
    }
    setState(() {
      _lat.text = here.lat.toStringAsFixed(4);
      _lng.text = here.lng.toStringAsFixed(4);
      _message = 'Location set. Check the time zone below, then save.';
    });
  }

  Future<void> _save({bool quiet = false}) async {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) {
      setState(() => _message = 'Enter a valid latitude and longitude.');
      return;
    }
    final next = SalatPrefs(
      city: _city.text.trim().isEmpty ? 'your city' : _city.text.trim(),
      latitude: lat,
      longitude: lng,
      timezone: _zone.text.trim(),
      method: _prefs.method,
      madhab: _prefs.madhab,
      enabled: _prefs.enabled,
      silent: _prefs.silent,
    );
    try {
      if (!quiet && !await _alerts.requestPermission()) {
        setState(() => _message = 'Notifications are off. Turn them on for Masjid Pulse in Settings.');
        return;
      }
      final plan = await _alerts.schedule(next);
      try {
        await (await Hive.openBox('salat')).put('prefs', next.toMap());
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _prefs = next;
        _plan = plan;
        _message = quiet ? _message : 'Saved. ${plan.length} alerts are scheduled on this phone.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = 'Could not schedule alerts. Check the time zone name (for example Africa/Mogadishu).');
    }
  }

  String _clock(PlannedAlert a) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(a.at.hour)}:${two(a.at.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final next = nextAlert(_plan);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salat Alert'),
        actions: [
          IconButton(
            tooltip: 'Find a mosque',
            icon: const Icon(Icons.mosque_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HomeScreen())),
          ),
        ],
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      next == null
                          ? 'Choose a location and save to schedule alerts.'
                          : 'Next: ${prayerLabels[next.prayer]} at ${_clock(next)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Location', style: Theme.of(context).textTheme.titleMedium),
                TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Latitude'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _lng,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                      decoration: const InputDecoration(labelText: 'Longitude'),
                    ),
                  ),
                ]),
                TextField(
                  controller: _zone,
                  decoration: const InputDecoration(labelText: 'Time zone (for example Africa/Mogadishu)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: _useLocation, child: const Text('Use my location')),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _methods.containsKey(_prefs.method) ? _prefs.method : 'MWL',
                  decoration: const InputDecoration(labelText: 'Calculation method'),
                  items: [for (final e in _methods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                  onChanged: (v) => setState(() => _prefs = SalatPrefs.fromMap({..._prefs.toMap(), 'method': v})),
                ),
                DropdownButtonFormField<String>(
                  value: _prefs.madhab,
                  decoration: const InputDecoration(labelText: 'Asr calculation'),
                  items: const [
                    DropdownMenuItem(value: 'shafi', child: Text('Standard (Shafi, Maliki, Hanbali)')),
                    DropdownMenuItem(value: 'hanafi', child: Text('Hanafi')),
                  ],
                  onChanged: (v) => setState(() => _prefs = SalatPrefs.fromMap({..._prefs.toMap(), 'madhab': v})),
                ),
                const SizedBox(height: 16),
                Text('Prayer alerts', style: Theme.of(context).textTheme.titleMedium),
                for (final key in alertPrayers)
                  CheckboxListTile(
                    title: Text(prayerLabels[key]!),
                    value: _prefs.enabled[key] == true,
                    onChanged: (v) => setState(() {
                      final on = {..._prefs.enabled, key: v == true};
                      _prefs = SalatPrefs.fromMap({..._prefs.toMap(), 'enabled': on});
                    }),
                  ),
                SwitchListTile(
                  title: const Text('Silent alerts'),
                  subtitle: const Text('Show the notification without a sound.'),
                  value: _prefs.silent,
                  onChanged: (v) => setState(() => _prefs = SalatPrefs.fromMap({..._prefs.toMap(), 'silent': v})),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _save, child: const Text('Save and schedule alerts')),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    if (await _alerts.requestPermission()) await _alerts.sendTest(_prefs.silent);
                  },
                  child: const Text('Send a test alert'),
                ),
                if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
                const SizedBox(height: 16),
                Text('Upcoming alerts', style: Theme.of(context).textTheme.titleMedium),
                for (final a in _plan.take(10))
                  ListTile(
                    dense: true,
                    title: Text(prayerLabels[a.prayer]!),
                    trailing: Text('${a.at.day}/${a.at.month}  ${_clock(a)}'),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Times are calculated on this phone and need no internet or account. '
                  'iPhone keeps up to 60 alerts, so the app refreshes them each time you open it. '
                  'Notification sounds on iPhone are short; a full Adhan cannot play from a notification.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Masjid Pulse is Designed & Developed by AG TECH.\nMasjid Pulse is Donated by AHMED GORSE WAQAF.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
    );
  }
}
