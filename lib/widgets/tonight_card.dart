import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../models/media.dart';
import '../services/tmdb_api.dart';
import '../state/library_state.dart';
import 'common.dart';

/// Same title for the whole day, a new one tomorrow.
int daySeed(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

/// Deterministic choice of the day; skips titles for which [skip] is true.
MediaItem? pickOfTheDay(List<MediaItem> pool, int seed, bool Function(MediaItem) skip) {
  if (pool.isEmpty) return null;
  final start = (seed * 7919) % pool.length;
  for (int i = 0; i < pool.length; i++) {
    final m = pool[(start + i) % pool.length];
    if (!skip(m)) return m;
  }
  return null;
}

/// "Tonight's pick": one well rated title per day, large and cinematic.
class TonightCard extends StatefulWidget {
  const TonightCard({super.key, required this.type});
  final MediaType type;

  @override
  State<TonightCard> createState() => _TonightCardState();
}

class _TonightCardState extends State<TonightCard> {
  late final Future<MediaItem?> _future = _load();

  Future<MediaItem?> _load() async {
    final api = context.read<TmdbApi>();
    final lib = context.read<LibraryState>();
    final movie = widget.type == MediaType.movie;
    final seed = daySeed(DateTime.now()) + (movie ? 0 : 3);
    try {
      final r = await api.discover(widget.type, {
        'sort_by': 'vote_count.desc',
        'vote_count.gte': movie ? '2500' : '600',
        'vote_average.gte': '7.4',
      }, page: 1 + (seed * 5) % (movie ? 20 : 8));
      return pickOfTheDay(r.items.where((m) => m.backdropPath != null).toList(), seed,
          (m) => lib.isWatched(m) || lib.isDisliked(m));
    } catch (_) {
      return null; // the feed above already shows the network error
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<MediaItem?>(
      future: _future,
      builder: (context, snap) {
        final m = snap.data;
        if (m == null) return const SizedBox.shrink();
        final lib = context.watch<LibraryState>();
        final saved = lib.isInWatchlist(m);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Material(
            color: cs.surfaceContainerHigh,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: cs.primary.withValues(alpha: 0.45)),
            ),
            child: InkWell(
              onTap: () => openDetail(context, m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AspectRatio(
                  aspectRatio: 16 / 8.4,
                  child: Stack(fit: StackFit.expand, children: [
                    NetImage(AppConfig.backdrop(m.backdropPath)),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black38, Colors.transparent, cs.surfaceContainerHigh],
                          stops: const [0, 0.45, 1],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 14,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2BE5C),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.local_movies_rounded, size: 15, color: Color(0xFF2A1A00)),
                          const SizedBox(width: 5),
                          Text(s.t('tonight_title'),
                              style: const TextStyle(
                                  color: Color(0xFF2A1A00), fontWeight: FontWeight.w800, fontSize: 12.5)),
                        ]),
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800, height: 1.15)),
                    const SizedBox(height: 6),
                    Row(children: [
                      RatingBadge(m.voteAverage),
                      const SizedBox(width: 8),
                      Text(m.year, style: TextStyle(color: cs.outline, fontWeight: FontWeight.w600)),
                    ]),
                    if (m.overview.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(m.overview,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: cs.onSurfaceVariant, height: 1.4, fontSize: 13.5)),
                    ],
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: Text(s.t('tonight_sub'),
                            style: TextStyle(color: cs.outline, fontSize: 12)),
                      ),
                      FilledButton.icon(
                        onPressed: () => lib.toggleWatchlist(m),
                        icon: Icon(saved ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined,
                            size: 19),
                        label: Text(saved ? s.t('watchlist_added') : s.t('watchlist_add')),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
