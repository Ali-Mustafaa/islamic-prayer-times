import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/content.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final c = Content.I;
    bool match(TextDoc d) =>
        _q.isEmpty || d.titleAr.contains(_q) || d.titleEn.toLowerCase().contains(_q.toLowerCase());
    final favs = s.favourites.map(c.byId).whereType<TextDoc>().where(match).toList();
    final tabs = <(String, List<TextDoc>)>[
      (tr('duas', ar), c.duas.where(match).toList()),
      (tr('ziyarat', ar), c.ziyarat.where(match).toList()),
      (tr('weekdays', ar), [for (var i = 1; i <= 7; i++) ?c.weekdayDuas[i]].where(match).toList()),
      (tr('weekdayZiyarat', ar), [for (var i = 1; i <= 7; i++) ?c.weekdayZiyarat[i]].where(match).toList()),
      (tr('favourites', ar), favs),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
            child: Text(tr('library', ar), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(
                hintText: tr('search', ar),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: Colors.transparent,
            tabs: [for (final t in tabs) Tab(text: t.$1)],
          ),
          Expanded(
            child: TabBarView(children: [
              for (final t in tabs) _DocList(docs: t.$2, settings: s),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _DocList extends StatelessWidget {
  final List<TextDoc> docs;
  final Settings settings;
  const _DocList({required this.docs, required this.settings});

  @override
  Widget build(BuildContext context) {
    final ar = settings.isAr;
    final scheme = Theme.of(context).colorScheme;
    if (docs.isEmpty) return Center(child: Text(tr('empty', ar)));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      itemCount: docs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final d = docs[i];
        final mark = settings.bookmarks[d.id];
        final progress = mark == null ? 0.0 : (mark.section + 1) / d.sections.length;
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(doc: d))),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(d.kind == 'ziyara' ? Icons.mosque_rounded : Icons.auto_stories_rounded, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.title(ar), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    if (d.whenAr != null && ar)
                      Text(d.whenAr!, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                    if (mark != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: progress, minHeight: 4),
                      ),
                    ],
                  ]),
                ),
                if (mark != null) Icon(Icons.bookmark_rounded, color: scheme.primary, size: 20),
                if (settings.favourites.contains(d.id)) const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
              ]),
            ),
          ),
        );
      },
    );
  }
}
