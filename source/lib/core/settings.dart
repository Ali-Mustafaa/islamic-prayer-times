import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'locations.dart';
import 'prayer_calc.dart';

/// Where in a text the reader stopped.
class Bookmark {
  final int section;
  final DateTime at;
  Bookmark(this.section, this.at);
  Map<String, dynamic> toJson() => {'s': section, 'at': at.millisecondsSinceEpoch};
  static Bookmark fromJson(Map<String, dynamic> j) =>
      Bookmark(j['s'] as int, DateTime.fromMillisecondsSinceEpoch(j['at'] as int));
}

/// All persisted user choices. Stored as one JSON blob so the background
/// azan isolate can read the same values with [Settings.load].
class Settings extends ChangeNotifier {
  static const _key = 'settings_v1';
  final SharedPreferences _prefs;

  String lang = 'ar';
  bool useGps = false;
  String cityId = 'beirut';
  double? gpsLat, gpsLng;
  String methodId = 'lebanon';
  Map<Prayer, int> adjust = {};
  int hijriOffset = -1; // al-Manar's Hijri date is one day behind Umm al-Qura in 1448
  Map<Prayer, bool> azanOn = {for (final p in salatPrayers) p: true};
  Map<Prayer, String> voice = {for (final p in salatPrayers) p: 'asset:assets/azan/imam_rida_mashhad.mp3'};
  int taqibReminder = 10; // minutes after the azan, 0 = off
  double readerScale = 1.0;
  bool darkMode = false;
  Set<String> favourites = {};
  Map<String, Bookmark> bookmarks = {};
  int tasbihCount = 0;
  bool onboarded = false;

  Settings._(this._prefs) {
    final raw = _prefs.getString(_key);
    if (raw != null) _fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  static Future<Settings> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // pick up writes made by the other isolate
    return Settings._(prefs);
  }

  City get city => cityById(cityId);
  double get lat => useGps && gpsLat != null ? gpsLat! : city.lat;
  double get lng => useGps && gpsLng != null ? gpsLng! : city.lng;
  CalcMethod get method => CalcMethod.byId(methodId);
  bool get isAr => lang == 'ar';

  DayTimes timesFor(DateTime day) =>
      computeDay(day, lat, lng, method, adjust: adjust);

  Future<void> update(void Function(Settings s) change) async {
    change(this);
    await _prefs.setString(_key, jsonEncode(_toJson()));
    notifyListeners();
  }

  Future<void> setBookmark(String textId, int? section) => update((s) {
        if (section == null) {
          s.bookmarks.remove(textId);
        } else {
          s.bookmarks[textId] = Bookmark(section, DateTime.now());
        }
      });

  Future<void> toggleFavourite(String textId) => update((s) {
        if (!s.favourites.remove(textId)) s.favourites.add(textId);
      });

  Map<String, dynamic> _toJson() => {
        'lang': lang,
        'useGps': useGps,
        'cityId': cityId,
        'gpsLat': gpsLat,
        'gpsLng': gpsLng,
        'methodId': methodId,
        'adjust': {for (final e in adjust.entries) e.key.name: e.value},
        'hijriOffset': hijriOffset,
        'azanOn': {for (final e in azanOn.entries) e.key.name: e.value},
        'voice': {for (final e in voice.entries) e.key.name: e.value},
        'taqibReminder': taqibReminder,
        'readerScale': readerScale,
        'darkMode': darkMode,
        'favourites': favourites.toList(),
        'bookmarks': {for (final e in bookmarks.entries) e.key: e.value.toJson()},
        'tasbihCount': tasbihCount,
        'onboarded': onboarded,
      };

  void _fromJson(Map<String, dynamic> j) {
    Prayer p(String n) => Prayer.values.byName(n);
    lang = j['lang'] as String? ?? lang;
    useGps = j['useGps'] as bool? ?? useGps;
    cityId = j['cityId'] as String? ?? cityId;
    gpsLat = (j['gpsLat'] as num?)?.toDouble();
    gpsLng = (j['gpsLng'] as num?)?.toDouble();
    methodId = j['methodId'] as String? ?? methodId;
    adjust = {
      for (final e in (j['adjust'] as Map? ?? {}).entries) p(e.key as String): e.value as int
    };
    hijriOffset = j['hijriOffset'] as int? ?? hijriOffset;
    for (final e in (j['azanOn'] as Map? ?? {}).entries) {
      azanOn[p(e.key as String)] = e.value as bool;
    }
    for (final e in (j['voice'] as Map? ?? {}).entries) {
      voice[p(e.key as String)] = e.value as String;
    }
    taqibReminder = j['taqibReminder'] as int? ?? taqibReminder;
    readerScale = (j['readerScale'] as num?)?.toDouble() ?? readerScale;
    darkMode = j['darkMode'] as bool? ?? darkMode;
    favourites = {...(j['favourites'] as List? ?? []).cast<String>()};
    bookmarks = {
      for (final e in (j['bookmarks'] as Map? ?? {}).entries)
        e.key as String: Bookmark.fromJson((e.value as Map).cast<String, dynamic>())
    };
    tasbihCount = j['tasbihCount'] as int? ?? 0;
    onboarded = j['onboarded'] as bool? ?? false;
  }
}
