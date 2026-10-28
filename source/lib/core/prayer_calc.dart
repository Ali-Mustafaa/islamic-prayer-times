import 'dart:math' as math;

/// The prayers and times shown in a Shia (Ja'fari) daily timetable.
enum Prayer { imsak, fajr, sunrise, dhuhr, asr, maghrib, isha, midnight }

/// The five obligatory prayers, the ones that get an azan and ta'qibat.
const salatPrayers = [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];

/// Calculation parameters. Angles are degrees below the horizon, offsets are minutes.
class CalcMethod {
  final String id;
  final double fajrAngle;
  final int fajrOffset;
  final double maghribAngle;
  final double ishaAngle;
  final int imsakBeforeFajr;
  final double asrShadow;

  /// Islamic midnight = halfway between [midnightFromMaghrib ? maghrib : sunset]
  /// and the next fajr, plus [midnightOffset] minutes.
  final bool midnightFromMaghrib;
  final int midnightOffset;

  const CalcMethod({
    required this.id,
    required this.fajrAngle,
    this.fajrOffset = 0,
    required this.maghribAngle,
    required this.ishaAngle,
    this.imsakBeforeFajr = 10,
    this.asrShadow = 1,
    this.midnightFromMaghrib = false,
    this.midnightOffset = 0,
  });

  /// Fitted against al-Manar's published 2026 timetables for Beirut, Tyre and
  /// Baalbek: every prayer is within ±1 minute (midnight within ±2).
  static const lebanon = CalcMethod(
    id: 'lebanon',
    fajrAngle: 17.5,
    fajrOffset: 7,
    maghribAngle: 4.5,
    ishaAngle: 15.0,
    imsakBeforeFajr: 8,
    midnightFromMaghrib: true,
    midnightOffset: -12,
  );

  /// Institute of Geophysics, University of Tehran.
  static const tehran = CalcMethod(
    id: 'tehran',
    fajrAngle: 17.7,
    maghribAngle: 4.5,
    ishaAngle: 14.0,
  );

  /// Shia Ithna Ashari, Leva Institute, Qum.
  static const qum = CalcMethod(
    id: 'qum',
    fajrAngle: 16.0,
    maghribAngle: 4.0,
    ishaAngle: 14.0,
  );

  static const all = [lebanon, tehran, qum];

  static CalcMethod byId(String id) =>
      all.firstWhere((m) => m.id == id, orElse: () => lebanon);
}

class DayTimes {
  final DateTime date;
  final Map<Prayer, DateTime> times;
  DayTimes(this.date, this.times);

  DateTime operator [](Prayer p) => times[p]!;
}

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;

double _julian(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = y ~/ 100;
  final b = 2 - a + a ~/ 4;
  return (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
}

/// Sun declination (radians) and equation of time (hours) for a Julian date.
(double, double) _sun(double jd) {
  final d = jd - 2451545.0;
  final g = _rad((357.529 + 0.98560028 * d) % 360);
  final q = (280.459 + 0.98564736 * d) % 360;
  final l = _rad((q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g)) % 360);
  final e = _rad(23.439 - 0.00000036 * d);
  var ra = _deg(math.atan2(math.cos(e) * math.sin(l), math.cos(l))) / 15;
  ra = ra % 24;
  final decl = math.asin(math.sin(e) * math.sin(l));
  var eqt = q / 15 - ra;
  eqt = (eqt + 12) % 24 - 12;
  return (decl, eqt);
}

/// Hour-angle based solar times, all returned as UTC hours of that date.
class _Solar {
  final double noon, decl, phi;
  _Solar(int y, int m, int d, double lat, double lng)
      : noon = _noon(y, m, d, lng),
        decl = _sun(_julian(y, m, d) - lng / 360 + 0.5).$1,
        phi = _rad(lat);

  static double _noon(int y, int m, int d, double lng) {
    final eqt = _sun(_julian(y, m, d) - lng / 360 + 0.5).$2;
    return 12 - lng / 15 - eqt;
  }

  /// Hours between noon and when the sun is [angle] degrees below the horizon.
  double hourAngle(double angle) {
    var c = (-math.sin(_rad(angle)) - math.sin(phi) * math.sin(decl)) /
        (math.cos(phi) * math.cos(decl));
    c = c.clamp(-1.0, 1.0); // high latitudes in summer: sun never gets that low
    return _deg(math.acos(c)) / 15;
  }

  double asrHourAngle(double shadow) {
    final a = -_deg(math.atan(1 / (shadow + math.tan((phi - decl).abs()))));
    return hourAngle(a);
  }
}

DateTime _at(DateTime dayUtc, double hours) =>
    dayUtc.add(Duration(seconds: (hours * 3600).round()));

/// Rounds to the nearest minute, as printed timetables do.
DateTime _round(DateTime t) {
  final r = t.add(const Duration(seconds: 30));
  return DateTime(r.year, r.month, r.day, r.hour, r.minute);
}

/// Computes the timetable for [date] (a local calendar day) at [lat]/[lng].
/// Results are in the device's local time zone, or at a fixed [utcOffset] when
/// given (wall-clock values, for tests). [adjust] adds minutes per prayer.
DayTimes computeDay(
  DateTime date,
  double lat,
  double lng,
  CalcMethod method, {
  Map<Prayer, int> adjust = const {},
  Duration? utcOffset,
}) {
  final y = date.year, m = date.month, d = date.day;
  final dayUtc = DateTime.utc(y, m, d);
  final s = _Solar(y, m, d, lat, lng);
  final next = DateTime(y, m, d + 1);
  final sn = _Solar(next.year, next.month, next.day, lat, lng);

  final fajrH = s.noon - s.hourAngle(method.fajrAngle) + method.fajrOffset / 60;
  // midnight is measured to the astronomical fajr, before the precaution offset
  final nextFajrH = 24 + sn.noon - sn.hourAngle(method.fajrAngle);
  final sunsetH = s.noon + s.hourAngle(0.833);
  final maghribH = s.noon + s.hourAngle(method.maghribAngle);
  final midStart = method.midnightFromMaghrib ? maghribH : sunsetH;

  final raw = <Prayer, double>{
    Prayer.imsak: fajrH - method.imsakBeforeFajr / 60,
    Prayer.fajr: fajrH,
    Prayer.sunrise: s.noon - s.hourAngle(0.833),
    Prayer.dhuhr: s.noon,
    Prayer.asr: s.noon + s.asrHourAngle(method.asrShadow),
    Prayer.maghrib: maghribH,
    Prayer.isha: s.noon + s.hourAngle(method.ishaAngle),
    Prayer.midnight: (midStart + nextFajrH) / 2 + method.midnightOffset / 60,
  };

  final times = <Prayer, DateTime>{};
  raw.forEach((p, h) {
    final extra = adjust[p] ?? 0;
    final utc = _at(dayUtc, h + extra / 60);
    final wall = utcOffset == null
        ? utc.toLocal()
        : DateTime(utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second)
            .add(utcOffset);
    times[p] = _round(wall);
  });
  return DayTimes(DateTime(y, m, d), times);
}

/// Qibla bearing in degrees clockwise from true north.
double qiblaBearing(double lat, double lng) {
  const kLat = 21.422487, kLng = 39.826206;
  final p1 = _rad(lat), p2 = _rad(kLat), dl = _rad(kLng - lng);
  final y = math.sin(dl);
  final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}
