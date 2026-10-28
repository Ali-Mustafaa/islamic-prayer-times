import 'package:flutter_test/flutter_test.dart';
import 'package:salati/core/content.dart';
import 'package:salati/core/hijri.dart';
import 'package:salati/core/prayer_calc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all bundled texts load', () async {
    final c = await Content.load();
    expect(c.library.length, greaterThanOrEqualTo(20));
    expect(c.library.keys.first, 'kumayl');
    for (final d in c.library.values) {
      expect(d.sections, isNotEmpty, reason: d.id);
    }
    expect(c.weekdayDuas.keys.toSet(), {1, 2, 3, 4, 5, 6, 7});
    expect(c.weekdayZiyarat.keys.toSet(), {1, 2, 3, 4, 5, 6, 7});
    expect(c.ramadanDays.length, 30);
    for (final p in salatPrayers) {
      expect(c.taqibatFor(p), isNotEmpty, reason: p.name);
    }
    expect(c.taqibat['common'], isNotEmpty);
  });

  test('occasions only link to texts that exist', () async {
    final c = await Content.load();
    for (final o in occasions) {
      for (final id in o.texts) {
        expect(c.library.containsKey(id), isTrue, reason: '${o.en} -> $id');
      }
    }
  });

  test('hijri offset -1 matches al-Manar for 28 Oct 2026', () {
    final h = toHijri(DateTime(2026, 10, 28), -1);
    expect((h.year, h.month, h.day), (1448, 5, 16));
    expect(fromHijri(1448, 5, 16, -1), DateTime(2026, 10, 28));
  });

  test('hijri days stay one Gregorian day apart across the October DST change', () {
    final days = [for (var d = 20; d <= 30; d++) fromHijri(1448, 5, d, -1)];
    for (var i = 1; i < days.length; i++) {
      expect(days[i].difference(days[i - 1]).inHours, inInclusiveRange(23, 25));
      expect(days[i].day != days[i - 1].day, isTrue);
    }
  });
}
