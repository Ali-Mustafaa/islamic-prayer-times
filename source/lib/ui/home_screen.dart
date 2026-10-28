import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/azan.dart';
import '../core/content.dart';
import '../core/hijri.dart';
import '../core/prayer_calc.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'reader_screen.dart';
import 'taqibat_screen.dart';
import 'theme.dart';

/// The next upcoming time of the day (imsak/sunrise/midnight included).
(Prayer, DateTime) nextPrayer(Settings s, DateTime now) {
  final today = s.timesFor(now);
  for (final p in const [Prayer.fajr, Prayer.sunrise, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha]) {
    if (today[p].isAfter(now)) return (p, today[p]);
  }
  final tomorrow = s.timesFor(DateTime(now.year, now.month, now.day + 1));
  return (Prayer.fajr, tomorrow[Prayer.fajr]);
}

/// Texts that fit the current moment: Kumayl on Thursday night, al-Ahd after fajr, etc.
List<String> suggestedNow(Settings s, DateTime now) {
  final t = s.timesFor(now);
  final h = toHijri(now, s.hijriOffset);
  final afterMaghrib = now.isAfter(t[Prayer.maghrib]);
  final out = <String>[];
  if (now.isAfter(t[Prayer.fajr]) && now.isBefore(t[Prayer.sunrise].add(const Duration(hours: 2)))) {
    out.addAll(['ahd', 'sabah']);
  }
  if (h.month == 9) out.addAll(afterMaghrib ? ['iftitah', 'abu_hamza'] : ['abu_hamza']);
  switch (now.weekday) {
    case DateTime.thursday when afterMaghrib:
      out.add('kumayl');
    case DateTime.tuesday:
      out.add('tawassul');
    case DateTime.friday:
      out.addAll(afterMaghrib ? [] : ['nudba', 'simat']);
    default:
  }
  out.add('ashura');
  return out.toSet().where((id) => Content.I.library.containsKey(id)).take(4).toList();
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _open(TextDoc d) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(doc: d)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final h = toHijri(_now, s.hijriOffset);
    final times = s.timesFor(_now);
    final (next, nextAt) = nextPrayer(s, _now);
    final occ = occasionsOn(h);
    final c = Content.I;
    final lastRead = (s.bookmarks.entries.toList()..sort((a, b) => b.value.at.compareTo(a.value.at)))
        .map((e) => c.byId(e.key))
        .whereType<TextDoc>()
        .take(2)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          Center(
            child: Column(children: [
              Text(h.format(ar), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              Text(gregorian(_now, ar), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            ]),
          ),
          const SizedBox(height: 14),
          _Hero(
            title: tr('salam', ar),
            next: next,
            nextAt: nextAt,
            now: _now,
            place: s.useGps ? (ar ? 'موقعي' : 'My location') : (ar ? s.city.nameAr : s.city.nameEn),
            ar: ar,
          ),
          const SizedBox(height: 16),
          _TimesCard(times: times, next: next, now: _now, settings: s),
          if (occ.isNotEmpty) ...[
            SectionTitle(ar ? 'مناسبة اليوم' : "Today's occasion"),
            for (final o in occ) _OccasionTile(o: o, ar: ar, onOpen: _open),
          ],
          SectionTitle(tr('suggested', ar)),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final id in suggestedNow(s, _now))
                  _MiniDocCard(doc: c.library[id]!, ar: ar, onTap: () => _open(c.library[id]!)),
              ],
            ),
          ),
          if (lastRead.isNotEmpty) ...[
            SectionTitle(tr('continueReading', ar)),
            for (final d in lastRead)
              _DocTile(
                icon: Icons.bookmark_rounded,
                title: d.title(ar),
                subtitle: ar
                    ? 'الفقرة ${s.bookmarks[d.id]!.section + 1} من ${d.sections.length}'
                    : 'Paragraph ${s.bookmarks[d.id]!.section + 1} of ${d.sections.length}',
                onTap: () => _open(d),
              ),
          ],
          SectionTitle(ar ? 'اليوم' : 'Today'),
          if (c.weekdayDuas[_now.weekday] case final d?)
            _DocTile(icon: Icons.wb_sunny_rounded, title: tr('dayDua', ar), subtitle: d.title(ar), onTap: () => _open(d)),
          if (c.weekdayZiyarat[_now.weekday] case final d?)
            _DocTile(icon: Icons.mosque_rounded, title: tr('dayZiyara', ar), subtitle: d.whenAr ?? d.title(ar), onTap: () => _open(d)),
          if (h.month == 9 && c.ramadanDays[h.day] != null)
            _DocTile(
              icon: Icons.nightlight_round,
              title: tr('ramadanDua', ar),
              subtitle: ar ? 'اليوم ${h.day}' : 'Day ${h.day}',
              onTap: () => _open(TextDoc('ramadan_${h.day}', 'dua',
                  'دعاء اليوم ${h.day} من شهر رمضان', "Ramadan Day ${h.day} Du'a",
                  [Section(c.ramadanDays[h.day]!)])),
            ),
          _DocTile(
            icon: Icons.auto_awesome_rounded,
            title: tr('taqibat', ar),
            subtitle: ar ? 'بعد كل صلاة' : 'After every prayer',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TaqibatScreen())),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final String title, place;
  final Prayer next;
  final DateTime nextAt, now;
  final bool ar;
  const _Hero({required this.title, required this.next, required this.nextAt, required this.now, required this.place, required this.ar});

  @override
  Widget build(BuildContext context) {
    final left = nextAt.difference(now);
    return Container(
      height: 170,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 120,
          child: CustomPaint(painter: MosquePainter(color: Colors.white.withValues(alpha: 0.13))),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(title, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14)),
                const Spacer(),
                Icon(Icons.place_rounded, color: Colors.white.withValues(alpha: 0.8), size: 15),
                Text(place, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
              ]),
              const Spacer(),
              Text(prayerName(next, ar), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              Text(hm(nextAt),
                  style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, height: 1.1)),
              Text('${countdown(left, ar)} ${tr('left', ar)} ${prayerName(next, ar)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
            ],
          ),
        ),
      ]),
    );
  }
}

class _TimesCard extends StatelessWidget {
  final DayTimes times;
  final Prayer next;
  final DateTime now;
  final Settings settings;
  const _TimesCard({required this.times, required this.next, required this.now, required this.settings});

  static const _icons = {
    Prayer.imsak: Icons.dark_mode_outlined,
    Prayer.fajr: Icons.wb_twilight_rounded,
    Prayer.sunrise: Icons.wb_sunny_outlined,
    Prayer.dhuhr: Icons.light_mode_rounded,
    Prayer.asr: Icons.sunny_snowing,
    Prayer.maghrib: Icons.nights_stay_outlined,
    Prayer.isha: Icons.nightlight_round,
    Prayer.midnight: Icons.bedtime_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final ar = settings.isAr;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text(tr('todayTimes', ar), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            Container(
              decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.notifications_active_rounded, color: scheme.primary, size: 20),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TaqibatScreen())),
                tooltip: tr('taqibat', ar),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          for (final p in Prayer.values) _row(context, p, ar),
        ]),
      ),
    );
  }

  Widget _row(BuildContext context, Prayer p, bool ar) {
    final scheme = Theme.of(context).colorScheme;
    final passed = times[p].isBefore(now) && p != next;
    final isNext = p == next;
    final isSalat = salatPrayers.contains(p);
    final color = isNext
        ? scheme.primary
        : passed
            ? scheme.onSurface.withValues(alpha: 0.35)
            : scheme.onSurface;
    return InkWell(
      onTap: isSalat
          ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => TaqibatScreen(initial: p)))
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        decoration: BoxDecoration(
          color: isNext ? scheme.primary.withValues(alpha: 0.08) : null,
          borderRadius: BorderRadius.circular(12),
          border: Border(bottom: BorderSide(color: scheme.onSurface.withValues(alpha: 0.05))),
        ),
        child: Row(children: [
          Icon(_icons[p], size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(prayerName(p, ar),
                style: TextStyle(color: color, fontWeight: isSalat ? FontWeight.w700 : FontWeight.w500, fontSize: 15)),
          ),
          if (isSalat)
            GestureDetector(
              onTap: () async {
                await settings.update((s) => s.azanOn[p] = !(s.azanOn[p] ?? true));
                scheduleAll(settings);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  settings.azanOn[p] == true ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  size: 18,
                  color: color.withValues(alpha: 0.7),
                ),
              ),
            ),
          Text(hm(times[p]), style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _OccasionTile extends StatelessWidget {
  final Occasion o;
  final bool ar;
  final void Function(TextDoc) onOpen;
  const _OccasionTile({required this.o, required this.ar, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final color = switch (o.kind) {
      OccasionKind.joy => AppColors.joy,
      OccasionKind.grief => AppColors.grief,
      OccasionKind.worship => AppColors.worship,
    };
    final docs = o.texts.map((id) => Content.I.library[id]).whereType<TextDoc>();
    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: BorderDirectional(start: BorderSide(color: color, width: 5)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ar ? o.ar : o.en, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          if (o.amalAr != null && ar) ...[
            const SizedBox(height: 4),
            Text(o.amalAr!, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
          ],
          if (docs.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final d in docs) ActionChip(label: Text(d.title(ar)), onPressed: () => onOpen(d)),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _MiniDocCard extends StatelessWidget {
  final TextDoc doc;
  final bool ar;
  final VoidCallback onTap;
  const _MiniDocCard({required this.doc, required this.ar, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 10),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 150,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(gradient: AppColors.cardGradient, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(doc.kind == 'ziyara' ? Icons.mosque_rounded : Icons.auto_stories_rounded, color: Colors.white70, size: 20),
              const Spacer(),
              Text(doc.title(ar),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14, height: 1.3)),
            ]),
          ),
        ),
      );
}

class _DocTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _DocTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: scheme.primary),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}
