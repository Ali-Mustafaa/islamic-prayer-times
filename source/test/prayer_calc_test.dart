import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:salati/core/prayer_calc.dart';

/// Lebanon switches from UTC+3 to UTC+2 on the last Sunday of October.
Duration lebanonOffset(DateTime d) {
  var lastSun = DateTime(d.year, 10, 31);
  while (lastSun.weekday != DateTime.sunday) {
    lastSun = lastSun.subtract(const Duration(days: 1));
  }
  return Duration(hours: d.isBefore(lastSun) ? 3 : 2);
}

void main() {
  final fixture = jsonDecode(
          File('test/fixtures/almanar_2026.json').readAsStringSync())
      as Map<String, dynamic>;
  const coords = {
    'beirut': (33.8938, 35.5018),
    'tyre': (33.2705, 35.2038),
    'baalbek': (34.0047, 36.2110),
  };
  const tolerance = {Prayer.midnight: 3};

  for (final city in coords.keys) {
    test('lebanon method matches al-Manar timetable for $city', () {
      final (lat, lng) = coords[city]!;
      for (final row in fixture[city] as List) {
        final date = DateTime.parse(row['date'] as String);
        final day = computeDay(date, lat, lng, CalcMethod.lebanon,
            utcOffset: lebanonOffset(date));
        for (final p in Prayer.values) {
          final parts = (row[p.name] as String).split(':');
          final expected =
              DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
          final diff = day[p].difference(expected).inMinutes.abs();
          expect(diff, lessThanOrEqualTo(tolerance[p] ?? 1),
              reason: '$city ${row['date']} ${p.name}: got ${day[p]}, want $expected');
        }
      }
    });
  }

  test('qibla from Beirut points south-east', () {
    final b = qiblaBearing(33.8938, 35.5018);
    expect(b, closeTo(160, 3));
  });
}
