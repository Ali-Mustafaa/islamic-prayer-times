import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/content.dart';
import '../core/hijri.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'reader_screen.dart';
import 'theme.dart';

/// Hijri month grid with Shia occasions and their recommended acts.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int? _year, _month;
  int? _selected;

  Color _kindColor(OccasionKind k) => switch (k) {
        OccasionKind.joy => AppColors.joy,
        OccasionKind.grief => AppColors.grief,
        OccasionKind.worship => AppColors.worship,
      };

  void _shift(int delta) => setState(() {
        var m = _month! + delta, y = _year!;
        if (m < 1) {
          m = 12;
          y--;
        } else if (m > 12) {
          m = 1;
          y++;
        }
        _month = m;
        _year = y;
        _selected = null;
      });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final today = toHijri(DateTime.now(), s.hijriOffset);
    _year ??= today.year;
    _month ??= today.month;
    final y = _year!, m = _month!;
    final len = hijriMonthLength(y, m);
    final first = fromHijri(y, m, 1, s.hijriOffset);
    final lead = (first.weekday - 1) % 7; // Monday-first grid
    final monthOcc = occasions.where((o) => o.month == m).toList();
    final scheme = Theme.of(context).colorScheme;
    final shown = _selected == null ? monthOcc : monthOcc.where((o) => o.day == _selected).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
            decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(22)),
            child: Column(children: [
              Row(children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded, color: Colors.white)),
                Expanded(
                  child: Column(children: [
                    Text('${HDate(y, m, 1).monthName(ar)} $y',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    Text('${first.day}/${first.month}/${first.year}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
                IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded, color: Colors.white)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                for (final d in ar ? weekdayAr : weekdayEn)
                  Expanded(
                    child: Text(ar ? d : d.substring(0, 3),
                        textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  ),
              ]),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.82,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var d = 1; d <= len; d++) _dayCell(d, first, today, y, m),
                ],
              ),
            ]),
          ),
          SectionTitle(
            _selected == null ? tr('occasions', ar) : '$_selected ${HDate(y, m, 1).monthName(ar)}',
            trailing: _selected == null
                ? null
                : TextButton(onPressed: () => setState(() => _selected = null), child: Text(tr('occasions', ar))),
          ),
          if (shown.isEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text(tr('noOccasions', ar), textAlign: TextAlign.center)),
          for (final o in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 46,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(color: _kindColor(o.kind).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Text('${o.day}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: _kindColor(o.kind))),
                        Text(() {
                          final g = fromHijri(y, m, o.day, s.hijriOffset);
                          return '${g.day}/${g.month}';
                        }(), style: TextStyle(fontSize: 10, color: _kindColor(o.kind))),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(ar ? o.ar : o.en, style: const TextStyle(fontWeight: FontWeight.w700)),
                        if (o.amalAr != null && ar) ...[
                          const SizedBox(height: 4),
                          Text('${tr('amal', ar)}: ${o.amalAr}', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
                        ],
                        Wrap(spacing: 6, children: [
                          for (final id in o.texts)
                            if (Content.I.library[id] case final d?)
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(Icons.menu_book_rounded, size: 16, color: scheme.primary),
                                label: Text(d.title(ar)),
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(doc: d))),
                              ),
                        ]),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dayCell(int d, DateTime first, HDate today, int y, int m) {
    final g = DateTime(first.year, first.month, first.day + d - 1);
    final occ = occasions.where((o) => o.month == m && o.day == d).toList();
    final isToday = today.year == y && today.month == m && today.day == d;
    final selected = _selected == d;
    return GestureDetector(
      onTap: () => setState(() => _selected = selected ? null : d),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday ? Colors.white : (selected ? Colors.white24 : Colors.transparent),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$d',
              style: TextStyle(
                  color: isToday ? AppColors.primary : Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          Text('${g.day}', style: TextStyle(color: isToday ? AppColors.primary : Colors.white60, fontSize: 10)),
          SizedBox(
            height: 6,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final o in occ.take(3))
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: o.kind == OccasionKind.grief ? Colors.black54 : (o.kind == OccasionKind.joy ? const Color(0xFF7CF0B4) : const Color(0xFFFFD27A)),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
