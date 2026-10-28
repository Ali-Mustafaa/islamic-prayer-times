import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../core/azan.dart';
import '../core/hijri.dart';
import '../core/locations.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _save(Settings s, void Function(Settings) change) async {
    await s.update(change);
    await scheduleAll(s);
  }

  Future<void> _useGps(BuildContext context, Settings s) async {
    final ar = s.isAr;
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        throw Exception('denied');
      }
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)));
      await _save(s, (s) {
        s.useGps = true;
        s.gpsLat = pos.latitude;
        s.gpsLng = pos.longitude;
      });
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('gpsFailed', ar))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final scheme = Theme.of(context).colorScheme;

    Widget card(List<Widget> children) => Card(child: Column(children: children));

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Center(child: Text(tr('settings', ar), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          SectionTitle(tr('azan', ar)),
          card([
            for (final p in salatPrayers)
              ListTile(
                leading: Icon(s.azanOn[p] == true ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: scheme.primary),
                title: Text('${tr('azanFor', ar)} ${prayerName(p, ar)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: FutureBuilder(
                  future: Voices.list(ar),
                  builder: (_, snap) => Text(
                    snap.data?.where((v) => v.id == s.voice[p]).firstOrNull?.name ?? tr('v_default', ar),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                trailing: Switch(value: s.azanOn[p] == true, onChanged: (v) => _save(s, (s) => s.azanOn[p] = v)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VoicePicker(prayer: p))),
              ),
            ListTile(
              leading: Icon(Icons.library_music_rounded, color: scheme.primary),
              title: Text(tr('voices', ar)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VoicePicker())),
            ),
            ListTile(
              leading: Icon(Icons.auto_awesome_rounded, color: scheme.primary),
              title: Text(tr('taqibReminder', ar)),
              trailing: DropdownButton<int>(
                value: s.taqibReminder,
                underline: const SizedBox(),
                items: [
                  for (final m in const [0, 5, 10, 15, 20, 30])
                    DropdownMenuItem(value: m, child: Text(m == 0 ? tr('off', ar) : '$m ${tr('minutes', ar)}')),
                ],
                onChanged: (v) => _save(s, (s) => s.taqibReminder = v!),
              ),
            ),
            ListTile(
              leading: Icon(Icons.play_circle_rounded, color: scheme.primary),
              title: Text(tr('testAzan', ar)),
              onTap: () async {
                await scheduleTest(s);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('testScheduled', ar))));
                }
              },
            ),
          ]),
          SectionTitle(tr('location', ar)),
          card([
            SwitchListTile(
              secondary: Icon(Icons.my_location_rounded, color: scheme.primary),
              title: Text(tr('useGps', ar)),
              subtitle: s.useGps && s.gpsLat != null
                  ? Text('${s.gpsLat!.toStringAsFixed(3)}, ${s.gpsLng!.toStringAsFixed(3)}')
                  : null,
              value: s.useGps,
              onChanged: (v) => v ? _useGps(context, s) : _save(s, (s) => s.useGps = false),
            ),
            if (!s.useGps)
              ListTile(
                leading: Icon(Icons.location_city_rounded, color: scheme.primary),
                title: Text(tr('city', ar)),
                trailing: DropdownButton<String>(
                  value: s.cityId,
                  underline: const SizedBox(),
                  items: [for (final c in cities) DropdownMenuItem(value: c.id, child: Text(ar ? c.nameAr : c.nameEn))],
                  onChanged: (v) => _save(s, (s) => s.cityId = v!),
                ),
              ),
            ListTile(
              leading: Icon(Icons.calculate_rounded, color: scheme.primary),
              title: Text(tr('method', ar)),
              subtitle: Text(tr('m_${s.methodId}', ar)),
              onTap: () => showModalBottomSheet(
                context: context,
                builder: (_) => SafeArea(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final m in CalcMethod.all)
                      ListTile(
                        leading: Icon(m.id == s.methodId ? Icons.radio_button_checked : Icons.radio_button_off, color: scheme.primary),
                        title: Text(tr('m_${m.id}', ar)),
                        subtitle: Text('Fajr ${m.fajrAngle}° · Maghrib ${m.maghribAngle}° · Isha ${m.ishaAngle}°'),
                        onTap: () {
                          _save(s, (s) => s.methodId = m.id);
                          Navigator.pop(context);
                        },
                      ),
                  ]),
                ),
              ),
            ),
            ExpansionTile(
              leading: Icon(Icons.tune_rounded, color: scheme.primary),
              title: Text(tr('adjustments', ar)),
              children: [
                for (final p in Prayer.values)
                  ListTile(
                    dense: true,
                    title: Text(prayerName(p, ar)),
                    trailing: _Stepper(
                      value: s.adjust[p] ?? 0,
                      onChanged: (v) => _save(s, (s) => v == 0 ? s.adjust.remove(p) : s.adjust[p] = v),
                    ),
                  ),
              ],
            ),
            ListTile(
              leading: Icon(Icons.dark_mode_rounded, color: scheme.primary),
              title: Text(tr('hijriOffset', ar)),
              subtitle: Text('${toHijri(DateTime.now(), s.hijriOffset).format(ar)}\n${tr('hijriOffsetHint', ar)}',
                  style: const TextStyle(fontSize: 12)),
              isThreeLine: true,
              trailing: _Stepper(value: s.hijriOffset, min: -3, max: 3, onChanged: (v) => s.update((s) => s.hijriOffset = v)),
            ),
          ]),
          SectionTitle(tr('appearance', ar)),
          card([
            ListTile(
              leading: Icon(Icons.translate_rounded, color: scheme.primary),
              title: Text(tr('language', ar)),
              trailing: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [ButtonSegment(value: 'ar', label: Text('عربي')), ButtonSegment(value: 'en', label: Text('EN'))],
                selected: {s.lang},
                onSelectionChanged: (v) => _save(s, (s) => s.lang = v.first),
              ),
            ),
            SwitchListTile(
              secondary: Icon(Icons.nightlight_round, color: scheme.primary),
              title: Text(tr('dark', ar)),
              value: s.darkMode,
              onChanged: (v) => s.update((s) => s.darkMode = v),
            ),
            ListTile(
              leading: Icon(Icons.format_size_rounded, color: scheme.primary),
              title: Text(tr('fontSize', ar)),
              subtitle: Slider(
                value: s.readerScale,
                min: 0.7,
                max: 2.2,
                divisions: 15,
                onChanged: (v) => s.update((s) => s.readerScale = v),
              ),
            ),
          ]),
          SectionTitle(tr('permissions', ar)),
          card([
            ListTile(
              leading: Icon(Icons.notifications_active_rounded, color: scheme.primary),
              title: Text(tr('grant', ar)),
              subtitle: Text(tr('permHint', ar), style: const TextStyle(fontSize: 12)),
              onTap: () async {
                await requestPermissions();
                await scheduleAll(s);
              },
            ),
          ]),
          SectionTitle(tr('about', ar)),
          card([
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tr('aboutText', ar), style: const TextStyle(fontSize: 13, height: 1.6)),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const _Stepper({required this.value, required this.onChanged, this.min = -30, this.max = 30});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 30,
          child: Text(value > 0 ? '+$value' : '$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ]);
}

/// Lists azan voices; with [prayer] set it also picks that prayer's voice.
class VoicePicker extends StatefulWidget {
  final Prayer? prayer;
  const VoicePicker({super.key, this.prayer});
  @override
  State<VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends State<VoicePicker> {
  late Future<List<Voice>> _voices;
  String? _playing;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _voices = Voices.list(context.read<Settings>().isAr);

  @override
  void dispose() {
    Preview.stop();
    super.dispose();
  }

  Future<void> _add() async {
    final res = await FilePicker.pickFiles(type: FileType.audio);
    final path = res.firstOrNull?.path;
    if (path == null) return;
    await Voices.addFromFile(path);
    setState(_reload);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final p = widget.prayer;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(p == null ? tr('voices', ar) : '${tr('voice', ar)} – ${prayerName(p, ar)}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: scheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.upload_file_rounded),
        label: Text(tr('addVoice', ar)),
      ),
      body: FutureBuilder<List<Voice>>(
        future: _voices,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            children: [
              if (p != null)
                SwitchListTile(
                  title: Text('${tr('azanFor', ar)} ${prayerName(p, ar)}'),
                  value: s.azanOn[p] == true,
                  onChanged: (v) async {
                    await s.update((s) => s.azanOn[p] = v);
                    await scheduleAll(s);
                  },
                ),
              for (final v in snap.data!)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: p == null
                        ? Icon(Icons.music_note_rounded, color: scheme.primary)
                        : Icon(s.voice[p] == v.id ? Icons.radio_button_checked : Icons.radio_button_off, color: scheme.primary),
                    title: Text(v.name),
                    onTap: p == null
                        ? null
                        : () async {
                            await s.update((s) => s.voice[p] = v.id);
                            await scheduleAll(s);
                          },
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (v.id != 'silent')
                        IconButton(
                          tooltip: tr(_playing == v.id ? 'stop' : 'preview', ar),
                          icon: Icon(_playing == v.id ? Icons.stop_circle_rounded : Icons.play_circle_rounded, color: scheme.primary),
                          onPressed: () async {
                            if (_playing == v.id) {
                              await Preview.stop();
                              setState(() => _playing = null);
                            } else {
                              setState(() => _playing = v.id);
                              await Preview.play(v.id);
                            }
                          },
                        ),
                      if (v.removable)
                        IconButton(
                          tooltip: tr('delete', ar),
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            await Voices.remove(v.id);
                            await s.update((s) {
                              for (final k in s.voice.keys) {
                                if (s.voice[k] == v.id) s.voice[k] = 'default';
                              }
                            });
                            await scheduleAll(s);
                            setState(_reload);
                          },
                        ),
                    ]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
