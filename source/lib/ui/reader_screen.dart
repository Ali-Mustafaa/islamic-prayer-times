import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../core/content.dart';
import '../core/settings.dart';
import '../core/strings.dart';
import 'theme.dart';

/// Reads a du'a/ziyara paragraph by paragraph. Long-press a paragraph to mark
/// where you stopped; the text reopens there next time.
class ReaderScreen extends StatefulWidget {
  final TextDoc doc;
  const ReaderScreen({super.key, required this.doc});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _scroll = ItemScrollController();
  final _counts = <int, int>{};

  @override
  void initState() {
    super.initState();
    final mark = context.read<Settings>().bookmarks[widget.doc.id];
    if (mark != null && mark.section > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jump(mark.section));
    }
  }

  void _jump(int i) {
    if (_scroll.isAttached) {
      _scroll.scrollTo(index: i.clamp(0, widget.doc.sections.length - 1),
          duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic, alignment: 0.1);
    }
  }

  Future<void> _toggleMark(Settings s, int i) async {
    HapticFeedback.mediumImpact();
    final current = s.bookmarks[widget.doc.id]?.section;
    await s.setBookmark(widget.doc.id, current == i ? null : i);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr(current == i ? 'bookmarkRemoved' : 'bookmarkSet', s.isAr)),
        duration: const Duration(seconds: 1),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>();
    final ar = s.isAr;
    final doc = widget.doc;
    final mark = s.bookmarks[doc.id]?.section;
    final scheme = Theme.of(context).colorScheme;
    final fav = s.favourites.contains(doc.id);
    final library = Content.I.byId(doc.id) != null; // generated texts (e.g. Ramadan days) aren't favourited

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title(ar)),
        actions: [
          IconButton(
            tooltip: '-',
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () => s.update((s) => s.readerScale = (s.readerScale - 0.1).clamp(0.7, 2.2)),
          ),
          IconButton(
            tooltip: '+',
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () => s.update((s) => s.readerScale = (s.readerScale + 0.1).clamp(0.7, 2.2)),
          ),
          if (library)
            IconButton(
              icon: Icon(fav ? Icons.star_rounded : Icons.star_border_rounded, color: fav ? Colors.amber : null),
              onPressed: () => s.toggleFavourite(doc.id),
            ),
        ],
      ),
      floatingActionButton: mark == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: scheme.primary,
              foregroundColor: Colors.white,
              onPressed: () => _jump(mark),
              icon: const Icon(Icons.bookmark_rounded),
              label: Text(tr('goToMark', ar)),
            ),
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Icon(Icons.touch_app_rounded, size: 16, color: scheme.primary),
            const SizedBox(width: 6),
            Expanded(child: Text(tr('bookmarkHint', ar), style: TextStyle(fontSize: 12, color: scheme.primary))),
          ]),
        ),
        Expanded(
          child: ScrollablePositionedList.builder(
            itemScrollController: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            itemCount: doc.sections.length + (doc.whenAr != null ? 1 : 0),
            itemBuilder: (context, raw) {
              if (doc.whenAr != null && raw == doc.sections.length) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(doc.whenAr!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
                );
              }
              final i = raw;
              final sec = doc.sections[i];
              final marked = mark == i;
              return GestureDetector(
                onLongPress: () => _toggleMark(s, i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(
                    color: marked ? scheme.primary.withValues(alpha: 0.12) : scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: marked ? scheme.primary : Colors.transparent, width: 1.4),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (marked)
                      Row(children: [
                        Icon(Icons.bookmark_rounded, color: scheme.primary, size: 18),
                        Text(ar ? ' توقفت هنا' : ' You stopped here',
                            style: TextStyle(color: scheme.primary, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    if (sec.title != null)
                      Text(sec.title!, style: TextStyle(fontWeight: FontWeight.w700, color: scheme.primary)),
                    Text(
                      sec.text,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.justify,
                      style: TextStyle(fontFamily: 'Amiri', fontSize: 22 * s.readerScale, height: 1.9),
                    ),
                    if (sec.note != null)
                      Text(sec.note!, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                    if (sec.repeat != null) _RepeatCounter(
                      total: sec.repeat!,
                      count: _counts[i] ?? 0,
                      ar: ar,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _counts[i] = ((_counts[i] ?? 0) + 1) % (sec.repeat! + 1));
                      },
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _RepeatCounter extends StatelessWidget {
  final int total, count;
  final bool ar;
  final VoidCallback onTap;
  const _RepeatCounter({required this.total, required this.count, required this.ar, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final done = count >= total;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: done ? null : AppColors.cardGradient,
              color: done ? AppColors.joy : null,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              done ? '✓ ${tr('done', ar)} ($total)' : '$count / $total · ${tr('tapToCount', ar)}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}
