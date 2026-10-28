import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:provider/provider.dart';

import '../core/content.dart';
import '../core/hijri.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'reader_screen.dart';
import 'theme.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = context.watch<Settings>().isAr;
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
        children: [
          Center(child: Text(tr('tools', ar), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          const SizedBox(height: 16),
          ToolCard(title: tr('qibla', ar), subtitle: tr('qiblaSub', ar), button: tr('open', ar),
              icon: Icons.explore_rounded, onTap: () => go(const QiblaScreen())),
          const SizedBox(height: 14),
          ToolCard(title: tr('tasbih', ar), subtitle: tr('tasbihSub', ar), button: tr('open', ar),
              icon: Icons.blur_circular_rounded, onTap: () => go(const TasbihScreen())),
          const SizedBox(height: 14),
          ToolCard(title: tr('timetable', ar), subtitle: tr('timetableSub', ar), button: tr('open', ar),
              icon: Icons.table_chart_rounded, onTap: () => go(const TimetableScreen())),
          const SizedBox(height: 14),
          ToolCard(title: tr('ramadan', ar), subtitle: tr('ramadanSub', ar), button: tr('open', ar),
              icon: Icons.nightlight_round, onTap: () => go(const RamadanScreen())),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Qibla

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final qibla = qiblaBearing(s.lat, s.lng);
    return Scaffold(
      backgroundColor: AppColors.deep,
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: Text(tr('qibla', ar), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 19)),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 220,
            child: CustomPaint(painter: MosquePainter(color: Colors.black.withValues(alpha: 0.25))),
          ),
          StreamBuilder<CompassEvent>(
            stream: FlutterCompass.events,
            builder: (context, snap) {
              final heading = snap.data?.heading;
              if (FlutterCompass.events == null || (snap.hasData && heading == null)) {
                return Center(child: Text(tr('noCompass', ar), style: const TextStyle(color: Colors.white)));
              }
              final h = heading ?? 0;
              final diff = ((qibla - h + 540) % 360) - 180;
              final aligned = diff.abs() < 4;
              if (aligned) HapticFeedback.lightImpact();
              return Column(children: [
                const SizedBox(height: 20),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: aligned ? AppColors.joy.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('🕋', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Text(aligned ? tr('qiblaFound', ar) : tr('qiblaTurn', ar),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
                  ]),
                ),
                const SizedBox(height: 10),
                Text('${qibla.toStringAsFixed(1)}°',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: 30),
                Center(
                  child: SizedBox(
                    width: 280,
                    height: 280,
                    child: Transform.rotate(
                      angle: -h * math.pi / 180,
                      child: CustomPaint(painter: _CompassPainter(qibla: qibla, aligned: aligned)),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double qibla;
  final bool aligned;
  _CompassPainter({required this.qibla, required this.aligned});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF3B0C3A));
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = Colors.white.withValues(alpha: 0.12));
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      canvas.drawCircle(c + Offset(math.sin(a), -math.cos(a)) * (r - 22), i % 3 == 0 ? 4 : 2.2, dot);
    }
    // north marker
    final tp = TextPainter(
      text: TextSpan(text: 'N', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 20, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c + Offset(-tp.width / 2, -r + 34));

    // qibla beam
    final a = qibla * math.pi / 180;
    final dir = Offset(math.sin(a), -math.cos(a));
    final beam = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx + (dir.dx * (r - 30)) - dir.dy * 34, c.dy + (dir.dy * (r - 30)) + dir.dx * 34)
      ..lineTo(c.dx + (dir.dx * (r - 30)) + dir.dy * 34, c.dy + (dir.dy * (r - 30)) - dir.dx * 34)
      ..close();
    canvas.drawPath(beam, Paint()
      ..shader = RadialGradient(colors: [
        (aligned ? AppColors.joy : AppColors.pink).withValues(alpha: 0.7),
        Colors.transparent,
      ]).createShader(Rect.fromCircle(center: c, radius: r)));
    final k = c + dir * (r - 40);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: k, width: 30, height: 30), const Radius.circular(6)),
        Paint()..color = aligned ? AppColors.joy : AppColors.pink);
    canvas.drawRect(Rect.fromCenter(center: k + const Offset(0, -6), width: 30, height: 4), Paint()..color = const Color(0xFFE0B54A));
    canvas.drawCircle(c, 26, Paint()..color = Colors.white.withValues(alpha: 0.18));
    canvas.drawCircle(c, 14, Paint()..color = Colors.white.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.qibla != qibla || old.aligned != aligned;
}

// ---------------------------------------------------------------- Tasbih

class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  static const _presets = ['سبحان الله', 'الحمد لله', 'الله أكبر', 'لا إله إلا الله', 'أستغفر الله', 'اللهم صل على محمد وآل محمد'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('tasbih', ar)), actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => s.update((s) => s.tasbihCount = 0),
          tooltip: tr('reset', ar),
        ),
      ]),
      body: Column(children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final p in _presets)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ActionChip(
                    label: Text(p, style: const TextStyle(fontFamily: 'Amiri', fontSize: 15)),
                    onPressed: () => s.update((s) => s.tasbihCount = 0),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                final n = s.tasbihCount + 1;
                if (n % 33 == 0) HapticFeedback.heavyImpact();
                s.update((s) => s.tasbihCount = n);
              },
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.heroGradient,
                  boxShadow: [BoxShadow(color: scheme.primary.withValues(alpha: 0.4), blurRadius: 40, offset: const Offset(0, 16))],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${s.tasbihCount}', style: const TextStyle(color: Colors.white, fontSize: 72, fontWeight: FontWeight.w800)),
                  Text(tr('tapToCount', ar), style: const TextStyle(color: Colors.white70)),
                  Text('${s.tasbihCount ~/ 33} × 33', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Monthly timetable

class TimetableScreen extends StatefulWidget {
  /// When set, shows that Hijri month (used for the Ramadan imsakiya).
  final HDate? hijriMonth;
  const TimetableScreen({super.key, this.hijriMonth});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final List<DateTime> days;
    final String title;
    final hm0 = widget.hijriMonth;
    if (hm0 != null) {
      final start = fromHijri(hm0.year, hm0.month, 1, s.hijriOffset);
      days = [for (var i = 0; i < hijriMonthLength(hm0.year, hm0.month); i++) DateTime(start.year, start.month, start.day + i)];
      title = '${tr('timetable', ar)} – ${hm0.monthName(ar)} ${hm0.year}';
    } else {
      final len = DateTime(_month.year, _month.month + 1, 0).day;
      days = [for (var i = 1; i <= len; i++) DateTime(_month.year, _month.month, i)];
      title = '${(ar ? gMonthsAr : gMonthsEn)[_month.month - 1]} ${_month.year}';
    }
    const cols = [Prayer.imsak, Prayer.fajr, Prayer.sunrise, Prayer.dhuhr, Prayer.maghrib, Prayer.isha, Prayer.midnight];
    final today = DateTime.now();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(hm0 == null ? tr('timetable', ar) : title)),
      body: Column(children: [
        if (hm0 == null)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
            ),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            ),
          ]),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
            child: Card(
              child: Table(
                columnWidths: const {0: FlexColumnWidth(1.5)},
                children: [
                  TableRow(
                    decoration: BoxDecoration(gradient: AppColors.cardGradient, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
                    children: [
                      _cell(ar ? 'اليوم' : 'Day', header: true),
                      for (final p in cols) _cell(prayerName(p, ar), header: true),
                    ],
                  ),
                  for (final d in days)
                    () {
                      final t = s.timesFor(d);
                      final h = toHijri(d, s.hijriOffset);
                      final isToday = d.year == today.year && d.month == today.month && d.day == today.day;
                      return TableRow(
                        decoration: BoxDecoration(color: isToday ? scheme.primary.withValues(alpha: 0.12) : null),
                        children: [
                          _cell(hm0 != null ? '${h.day}\n${d.day}/${d.month}' : '${d.day}\n${h.day} ${h.monthName(ar).split(' ').first}', bold: true),
                          for (final p in cols) _cell(hm(t[p])),
                        ],
                      );
                    }(),
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _cell(String text, {bool header = false, bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: header ? 11 : 11.5,
            height: 1.2,
            color: header ? Colors.white : null,
            fontWeight: header || bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      );
}

// ---------------------------------------------------------------- Ramadan

class RamadanScreen extends StatelessWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final now = toHijri(DateTime.now(), s.hijriOffset);
    // this year's Ramadan, or next year's once it has passed
    final year = now.month > 9 ? now.year + 1 : now.year;
    final c = Content.I;
    final start = fromHijri(year, 9, 1, s.hijriOffset);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('${tr('ramadan', ar)} $year')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          ToolCard(
            title: ar ? 'إمساكية شهر رمضان' : 'Ramadan Imsakiya',
            subtitle: ar ? 'يبدأ ${start.day}/${start.month}/${start.year}' : 'Starts ${start.day}/${start.month}/${start.year}',
            button: tr('open', ar),
            icon: Icons.table_chart_rounded,
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => TimetableScreen(hijriMonth: HDate(year, 9, 1)))),
          ),
          SectionTitle(ar ? 'أدعية أيام شهر رمضان' : "Daily Ramadan Du'as"),
          for (var d = 1; d <= 30; d++)
            if (c.ramadanDays[d] case final text?)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  color: now.month == 9 && now.day == d ? scheme.primary.withValues(alpha: 0.12) : null,
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    leading: CircleAvatar(backgroundColor: scheme.primary, foregroundColor: Colors.white, child: Text('$d')),
                    title: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'Amiri', fontSize: 17)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ReaderScreen(doc: TextDoc('ramadan_$d', 'dua',
                          'دعاء اليوم $d من شهر رمضان', "Ramadan Day $d Du'a", [Section(text)])),
                    )),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
