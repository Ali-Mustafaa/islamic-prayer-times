import 'dart:convert';

import 'package:flutter/services.dart';

import 'prayer_calc.dart';

class Section {
  final String text;
  final int? repeat;
  final String? title;
  final String? note;
  const Section(this.text, {this.repeat, this.title, this.note});

  static Section fromJson(Map<String, dynamic> j) => Section(
        j['text'] as String,
        repeat: j['repeat'] as int?,
        title: j['title_ar'] as String?,
        note: j['note_ar'] as String?,
      );
}

/// A readable text: a du'a or ziyara from the library, or a weekday one.
class TextDoc {
  final String id;
  final String kind; // dua | ziyara
  final String titleAr, titleEn;
  final String? whenAr;
  final String? source;
  final List<Section> sections;
  const TextDoc(this.id, this.kind, this.titleAr, this.titleEn, this.sections,
      {this.whenAr, this.source});

  String title(bool ar) => ar ? titleAr : titleEn;

  static TextDoc fromJson(Map<String, dynamic> j, {String? id, String? kind}) => TextDoc(
        id ?? j['id'] as String,
        kind ?? j['kind'] as String,
        j['title_ar'] as String,
        j['title_en'] as String? ?? j['title_ar'] as String,
        [for (final s in j['sections'] as List) Section.fromJson((s as Map).cast())],
        whenAr: j['when_ar'] as String? ?? j['title'] as String?,
        source: j['source'] as String?,
      );
}

/// Order of the library list; files not named here are appended alphabetically.
const _libraryOrder = [
  'kumayl', 'tawassul', 'ahd', 'sabah', 'iftitah', 'abu_hamza', 'simat', 'nudba',
  'faraj', 'allahumma_kun', 'makarim', 'mashlool', 'jawshan_saghir', 'arafa',
  'ashura', 'warith', 'aminullah', 'jamia_saghira', 'al_yasin', 'arbaeen',
];

class Content {
  final Map<String, TextDoc> library;
  final Map<int, TextDoc> weekdayDuas, weekdayZiyarat;
  final Map<String, List<Section>> taqibat; // common, fajr, dhuhr, asr, maghrib, isha
  final Map<int, String> ramadanDays;
  Content(this.library, this.weekdayDuas, this.weekdayZiyarat, this.taqibat, this.ramadanDays);

  static Content? _instance;
  static Content get I => _instance!;

  List<TextDoc> get duas => library.values.where((d) => d.kind == 'dua').toList();
  List<TextDoc> get ziyarat => library.values.where((d) => d.kind == 'ziyara').toList();

  /// Any text by id, including weekday ones (ids `wd_dua_<n>` / `wd_ziy_<n>`).
  TextDoc? byId(String id) =>
      library[id] ??
      [...weekdayDuas.values, ...weekdayZiyarat.values].where((d) => d.id == id).firstOrNull;

  List<Section> taqibatFor(Prayer p) => taqibat[p.name] ?? const [];

  static Future<Content> load() async {
    if (_instance != null) return _instance!;
    Future<dynamic> json(String path) async => jsonDecode(await rootBundle.loadString(path));

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files = manifest
        .listAssets()
        .where((a) => a.startsWith('assets/content/library/') && a.endsWith('.json'))
        .toList();
    final docs = <String, TextDoc>{};
    for (final f in files) {
      final d = TextDoc.fromJson((await json(f) as Map).cast());
      docs[d.id] = d;
    }
    final ordered = <String, TextDoc>{
      for (final id in _libraryOrder)
        if (docs.containsKey(id)) id: docs[id]!,
      for (final id in (docs.keys.toList()..sort()))
        if (!_libraryOrder.contains(id)) id: docs[id]!,
    };

    Map<int, TextDoc> weekday(List raw, String prefix, String kind) => {
          for (final e in raw.cast<Map>())
            e['weekday'] as int: TextDoc.fromJson(e.cast(),
                id: '${prefix}_${e['weekday']}', kind: kind)
        };

    final taq = (await json('assets/content/taqibat.json') as Map).cast<String, dynamic>();
    final ram = await json('assets/content/ramadan_days.json') as List;
    return _instance = Content(
      ordered,
      weekday(await json('assets/content/weekday_duas.json') as List, 'wd_dua', 'dua'),
      weekday(await json('assets/content/weekday_ziyarat.json') as List, 'wd_ziy', 'ziyara'),
      {
        for (final e in taq.entries)
          e.key: [
            for (final s in (e.value as List).cast<Map>())
              Section.fromJson(s.cast()),
          ]
      },
      {for (final e in ram.cast<Map>()) e['day'] as int: e['text'] as String},
    );
  }
}
