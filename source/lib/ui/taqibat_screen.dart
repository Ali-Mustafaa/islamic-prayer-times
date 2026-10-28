import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/content.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'home_screen.dart';
import 'theme.dart';

/// Ta'qibat for one prayer: the common ones first, then that prayer's own,
/// with the Tasbih al-Zahra counter at the top.
class TaqibatScreen extends StatefulWidget {
  final Prayer? initial;
  const TaqibatScreen({super.key, this.initial});
  @override
  State<TaqibatScreen> createState() => _TaqibatScreenState();
}

class _TaqibatScreenState extends State<TaqibatScreen> {
  late Prayer _prayer;

  @override
  void initState() {
    super.initState();
    _prayer = widget.initial ?? _justPrayed(context.read<Settings>());
  }

  /// The prayer whose time most recently began.
  Prayer _justPrayed(Settings s) {
    final now = DateTime.now();
    final t = s.timesFor(now);
    var last = Prayer.isha;
    for (final p in salatPrayers) {
      if (t[p].isBefore(now)) last = p;
    }
    if (now.isBefore(t[Prayer.fajr])) last = Prayer.isha;
    final (next, _) = nextPrayer(s, now);
    return next == Prayer.sunrise ? Prayer.fajr : last;
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<Settings>().isAr;
    final c = Content.I;
    final specific = c.taqibatFor(_prayer);
    final common = c.taqibat['common'] ?? const <Section>[];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('${tr('taqibatOf', ar)} ${prayerName(_prayer, ar)}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final p in salatPrayers)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(prayerName(p, ar)),
                      selected: p == _prayer,
                      onSelected: (_) => setState(() => _prayer = p),
                      selectedColor: scheme.primary,
                      labelStyle: TextStyle(color: p == _prayer ? Colors.white : null, fontWeight: FontWeight.w700),
                      showCheckmark: false,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const TasbihZahra(),
          if (specific.isNotEmpty) ...[
            SectionTitle('${tr('special', ar)} – ${prayerName(_prayer, ar)}'),
            for (final s in specific) _TaqibCard(section: s, ar: ar),
          ],
          SectionTitle(tr('common', ar)),
          for (final s in common.where((s) => !(s.title ?? '').contains('تسبيح الزهراء')))
            _TaqibCard(section: s, ar: ar),
        ],
      ),
    );
  }
}

class _TaqibCard extends StatefulWidget {
  final Section section;
  final bool ar;
  const _TaqibCard({required this.section, required this.ar});
  @override
  State<_TaqibCard> createState() => _TaqibCardState();
}

class _TaqibCardState extends State<_TaqibCard> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    final scale = context.watch<Settings>().readerScale;
    final scheme = Theme.of(context).colorScheme;
    final total = s.repeat;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (s.title != null)
              Text(s.title!, style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary)),
            const SizedBox(height: 4),
            Text(s.text,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.justify,
                style: TextStyle(fontFamily: 'Amiri', fontSize: 21 * scale, height: 1.85)),
            if (s.note != null)
              Text(s.note!, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            if (total != null && total > 1)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonal(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _count = _count >= total ? 0 : _count + 1);
                  },
                  child: Text(_count >= total
                      ? '✓ $total'
                      : '$_count / $total ${tr('times', widget.ar)}',
                      textDirection: TextDirection.ltr),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Tap-through counter: 34 × Allahu Akbar, 33 × Alhamdulillah, 33 × Subhan Allah.
class TasbihZahra extends StatefulWidget {
  const TasbihZahra({super.key});
  @override
  State<TasbihZahra> createState() => _TasbihZahraState();
}

class _TasbihZahraState extends State<TasbihZahra> {
  static const _stages = [
    ('اللهُ أكبر', 'Allahu Akbar', 34),
    ('الحمدُ لله', 'Alhamdulillah', 33),
    ('سُبحانَ الله', 'Subhan Allah', 33),
  ];
  int _stage = 0, _count = 0;

  bool get _finished => _stage >= _stages.length;

  void _tap() {
    if (_finished) return;
    setState(() {
      _count++;
      if (_count >= _stages[_stage].$3) {
        HapticFeedback.heavyImpact();
        _stage++;
        _count = 0;
      } else {
        HapticFeedback.selectionClick();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<Settings>().isAr;
    final cur = _finished ? null : _stages[_stage];
    return GestureDetector(
      onTap: _tap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          Row(children: [
            Text(tr('tasbihZahra', ar), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() {
                _stage = 0;
                _count = 0;
              }),
              child: Text(tr('reset', ar), style: const TextStyle(color: Colors.white70)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            cur == null ? (ar ? 'تقبّل الله' : 'May Allah accept') : (ar ? cur.$1 : cur.$2),
            style: const TextStyle(fontFamily: 'Amiri', color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700),
          ),
          if (cur != null)
            Text('$_count / ${cur.$3}', textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < _stages.length; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: Colors.white24),
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: i < _stage ? 1 : (i == _stage ? _count / _stages[i].$3 : 0),
                    child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: Colors.white)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          Text(tr('tapToCount', ar), style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ]),
      ),
    );
  }
}
