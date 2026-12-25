import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../models/advisor.dart';
import '../models/media.dart';
import '../services/share.dart';
import '../state/library_state.dart';
import '../state/settings_state.dart';
import '../widgets/common.dart';
import '../widgets/roulette.dart';
import '../widgets/star_bar.dart';

enum LibrarySort { added, rating, mine, year, title }

/// Sorted copy; [LibrarySort.added] keeps the newest-first order of the list.
List<MediaItem> sortLibrary(List<MediaItem> items, LibrarySort by, int Function(MediaItem) mine) {
  final l = List<MediaItem>.of(items);
  final order = {for (int i = 0; i < l.length; i++) l[i].key: i};
  int cmp(MediaItem a, MediaItem b) => switch (by) {
        LibrarySort.added => 0,
        LibrarySort.rating => b.voteAverage.compareTo(a.voteAverage),
        LibrarySort.mine => mine(b).compareTo(mine(a)),
        LibrarySort.year => b.year.compareTo(a.year),
        LibrarySort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      };
  l.sort((a, b) {
    final c = cmp(a, b);
    return c != 0 ? c : order[a.key]!.compareTo(order[b.key]!);
  });
  return l;
}

/// The unified genre key that appears most often in [items], or null.
String? topGenre(List<MediaItem> items) {
  final n = <String, int>{};
  for (final m in items) {
    for (final g in kGenres) {
      if (g.idFor(m.type) != null && m.genreIds.contains(g.idFor(m.type))) {
        n[g.key] = (n[g.key] ?? 0) + 1;
      }
    }
  }
  if (n.isEmpty) return null;
  return n.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  LibrarySort _sort = LibrarySort.added;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final lib = context.watch<LibraryState>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.t('nav_library')),
          actions: [
            Builder(
              builder: (ctx) => IconButton(
                tooltip: s.t('share_list'),
                icon: const Icon(Icons.share_outlined),
                onPressed: () {
                  final list = DefaultTabController.of(ctx).index == 0 ? lib.watchlist : lib.watched;
                  if (list.isEmpty) return;
                  shareText(shareListText(s, sortLibrary(list, _sort, lib.ratingOf)));
                },
              ),
            ),
            PopupMenuButton<LibrarySort>(
              tooltip: s.t('f_sort'),
              icon: const Icon(Icons.sort_rounded),
              initialValue: _sort,
              onSelected: (v) => setState(() => _sort = v),
              itemBuilder: (_) => [
                PopupMenuItem(value: LibrarySort.added, child: Text(s.t('sort_added'))),
                PopupMenuItem(value: LibrarySort.rating, child: Text(s.t('sort_best'))),
                PopupMenuItem(value: LibrarySort.mine, child: Text(s.t('sort_mine'))),
                PopupMenuItem(value: LibrarySort.year, child: Text(s.t('sort_newest'))),
                PopupMenuItem(value: LibrarySort.title, child: Text(s.t('sort_title'))),
              ],
            ),
          ],
          bottom: TabBar(tabs: [
            Tab(text: '${s.t('tab_watchlist')} (${lib.watchlist.length})'),
            Tab(text: '${s.t('tab_watched')} (${lib.watched.length})'),
          ]),
        ),
        body: TabBarView(children: [
          _ListGrid(items: sortLibrary(lib.watchlist, _sort, lib.ratingOf), watchedTab: false),
          _ListGrid(items: sortLibrary(lib.watched, _sort, lib.ratingOf), watchedTab: true),
        ]),
      ),
    );
  }
}

class _ListGrid extends StatelessWidget {
  const _ListGrid({required this.items, required this.watchedTab});
  final List<MediaItem> items;
  final bool watchedTab;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (items.isEmpty) {
      return EmptyView(
        icon: watchedTab ? Icons.visibility_outlined : Icons.bookmark_border_rounded,
        text: watchedTab ? s.t('empty_watched') : s.t('empty_watchlist'),
        action: watchedTab
            ? null
            : FilledButton.icon(
                icon: const Icon(Icons.auto_awesome_rounded),
                label: Text(s.t('go_advisor')),
                onPressed: () => context.read<SettingsState>().goToTab(2),
              ),
      );
    }
    final lib = context.read<LibraryState>();
    return Column(children: [
      watchedTab ? _Stats(items: items) : _RouletteBar(items: items),
      Expanded(child: _grid(context, lib)),
    ]);
  }

  Widget _grid(BuildContext context, LibraryState lib) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.52,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final m = items[i];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => openDetail(context, m),
          onLongPress: () => _menu(context, m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(fit: StackFit.expand, children: [
                  NetImage(AppConfig.poster(m.posterPath)),
                  Positioned(left: 4, top: 4, child: RatingBadge(m.voteAverage, small: true)),
                  Positioned(right: 4, top: 4, child: TypeChip(m.type)),
                  if (lib.ratingOf(m) > 0)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF2BE5C),
                          borderRadius: BorderRadius.only(topRight: Radius.circular(10)),
                        ),
                        child: Text('★ ${lib.ratingOf(m)}',
                            style: const TextStyle(
                                color: Color(0xFF2A1A00), fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: Colors.black54,
                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(10)),
                      child: InkWell(
                        onTap: () => _menu(context, m),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.more_horiz_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Text(m.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        );
      },
    );
  }

  void _menu(BuildContext context, MediaItem m) {
    final s = S.of(context);
    final lib = context.read<LibraryState>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(m.year),
          ),
          Consumer<LibraryState>(
            builder: (_, l, __) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: StarBar(value: l.ratingOf(m), onChanged: (v) => l.rate(m, v)),
            ),
          ),
          if (!watchedTab)
            ListTile(
              leading: const Icon(Icons.check_circle_outline_rounded),
              title: Text(s.t('move_watched')),
              onTap: () {
                lib.toggleWatched(m);
                Navigator.pop(ctx);
              },
            )
          else
            ListTile(
              leading: const Icon(Icons.bookmark_add_outlined),
              title: Text(s.t('move_watchlist')),
              onTap: () {
                lib.toggleWatched(m); // removes from watched
                lib.addToWatchlist(m);
                Navigator.pop(ctx);
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text(s.t('remove')),
            onTap: () {
              lib.remove(m);
              Navigator.pop(ctx);
            },
          ),
        ]),
      ),
    );
  }
}

class _RouletteBar extends StatelessWidget {
  const _RouletteBar({required this.items});
  final List<MediaItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.length < 2) return const SizedBox.shrink();
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Material(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [cs.secondaryContainer, cs.primaryContainer]),
          ),
          child: InkWell(
            onTap: () => showRoulette(context, items),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Icon(Icons.casino_rounded, color: cs.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('roulette_title'),
                        style: TextStyle(fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
                    Text(s.t('roulette_sub'),
                        style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer.withValues(alpha: 0.8))),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.items});
  final List<MediaItem> items;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    final lib = context.read<LibraryState>();
    final movies = items.where((m) => m.type == MediaType.movie).length;
    final rated = items.map(lib.ratingOf).where((r) => r > 0).toList();
    final genre = topGenre(items);
    Widget cell(String value, String label) => Expanded(
          child: Column(children: [
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: cs.primary)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: cs.outline)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration:
          BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        cell('$movies', s.t('movies')),
        cell('${items.length - movies}', s.t('series')),
        if (rated.isNotEmpty)
          cell('★ ${(rated.reduce((a, b) => a + b) / rated.length).toStringAsFixed(1)}', s.t('my_rating')),
        if (genre != null) cell(s.t('genre_$genre'), s.t('fav_genre')),
      ]),
    );
  }
}
