import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n/strings.dart';
import '../models/media.dart';
import 'common.dart';

/// "Can't decide?" – spins through the user's own watchlist and stops at one title.
Future<void> showRoulette(BuildContext context, List<MediaItem> items) => showDialog<void>(
      context: context,
      builder: (_) => _RouletteDialog(items: items),
    );

class _RouletteDialog extends StatefulWidget {
  const _RouletteDialog({required this.items});
  final List<MediaItem> items;

  @override
  State<_RouletteDialog> createState() => _RouletteDialogState();
}

class _RouletteDialogState extends State<_RouletteDialog> {
  final _rnd = Random();
  Timer? _timer;
  late MediaItem _shown = widget.items[_rnd.nextInt(widget.items.length)];
  bool _spinning = true;

  @override
  void initState() {
    super.initState();
    _spin();
  }

  void _spin() {
    setState(() => _spinning = true);
    var step = 0;
    void tick() {
      if (!mounted) return;
      setState(() {
        var next = widget.items[_rnd.nextInt(widget.items.length)];
        if (next.key == _shown.key && widget.items.length > 1) {
          next = widget.items[(widget.items.indexOf(next) + 1) % widget.items.length];
        }
        _shown = next;
        if (++step >= 16) _spinning = false;
      });
      if (_spinning) _timer = Timer(Duration(milliseconds: 60 + step * step), tick);
    }

    _timer = Timer(const Duration(milliseconds: 60), tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      title: Text(s.t('roulette_title'), textAlign: TextAlign.center),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 180,
          height: 270,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _spinning ? cs.outlineVariant : cs.primary, width: _spinning ? 1 : 3),
            boxShadow: _spinning ? null : [BoxShadow(color: cs.primary.withValues(alpha: 0.45), blurRadius: 28)],
          ),
          clipBehavior: Clip.antiAlias,
          child: NetImage(AppConfig.poster(_shown.posterPath)),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 46,
          child: Text(_shown.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, height: 1.2)),
        ),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: _spinning ? null : _spin, child: Text(s.t('roulette_again'))),
        FilledButton(
          onPressed: _spinning
              ? null
              : () {
                  final m = _shown;
                  Navigator.pop(context);
                  openDetail(context, m);
                },
          child: Text(s.t('roulette_open')),
        ),
      ],
    );
  }
}
