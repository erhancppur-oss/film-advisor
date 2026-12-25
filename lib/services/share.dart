import 'package:share_plus/share_plus.dart';

import '../l10n/strings.dart';
import '../models/media.dart';

const String kStoreUrl = 'https://play.google.com/store/apps/details?id=com.maximasoft.filmadvisor';

String tmdbUrl(MediaItem m) =>
    'https://www.themoviedb.org/${m.type == MediaType.movie ? 'movie' : 'tv'}/${m.id}';

String _line(MediaItem m) => m.year.isEmpty ? m.title : '${m.title} (${m.year})';

String shareTitleText(S s, MediaItem m) =>
    '🎬 ${_line(m)}\n${tmdbUrl(m)}\n\n${s.t('share_foot')} $kStoreUrl';

String shareListText(S s, List<MediaItem> list) {
  final b = StringBuffer('🍿 ${s.t('share_list_head')}\n');
  for (var i = 0; i < list.length && i < 25; i++) {
    b.write('${i + 1}. ${_line(list[i])}\n');
  }
  if (list.length > 25) b.write('… +${list.length - 25}\n');
  b.write('\n${s.t('share_foot')} $kStoreUrl');
  return b.toString();
}

// ignore: deprecated_member_use
Future<void> shareText(String text) => Share.share(text);
