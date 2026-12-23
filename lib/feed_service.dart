import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'youtube_service.dart';

class FeedPlaylist {
  final String id;
  final String title;
  final List<VideoItem> videos;
  const FeedPlaylist(this.id, this.title, this.videos);
}

class Feed {
  final List<VideoItem> recent;
  final List<FeedPlaylist> playlists;
  const Feed(this.recent, this.playlists);
}

/// Lee feed.php, que vive en el sitio del canal (tutv.com.ve) y guarda el
/// contenido de YouTube 30 minutos. Así los usuarios no gastan cuota de
/// YouTube sin importar cuántos sean.
class FeedService {
  static bool get enabled => kFeedUrl.isNotEmpty;

  static Future<Feed?> fetch() async {
    if (!enabled) return null;
    try {
      final r = await http
          .get(Uri.parse(kFeedUrl), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is! Map) return null;
      final lists = <FeedPlaylist>[];
      final rawLists = j['playlists'];
      if (rawLists is List) {
        for (final p in rawLists) {
          if (p is! Map) continue;
          final id = p['id']?.toString() ?? '';
          final title = p['title']?.toString() ?? '';
          final vids = _videos(p['videos']);
          if (id.isEmpty || title.isEmpty || vids.isEmpty) continue;
          lists.add(FeedPlaylist(id, title, vids));
        }
      }
      return Feed(_videos(j['recent']), lists);
    } catch (_) {
      return null;
    }
  }

  static List<VideoItem> _videos(dynamic raw) {
    final out = <VideoItem>[];
    if (raw is! List) return out;
    for (final v in raw) {
      if (v is! Map) continue;
      final id = v['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final title = v['title']?.toString() ?? '';
      final pub = v['published']?.toString();
      out.add(VideoItem(
        id: id,
        title: title.isEmpty ? 'Sin título' : title,
        published: pub == null ? null : DateTime.tryParse(pub),
      ));
    }
    return out;
  }
}
