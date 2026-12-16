import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import 'config.dart';

class VideoItem {
  final String id;
  final String title;
  final DateTime? published;

  const VideoItem({required this.id, required this.title, this.published});

  String get thumb => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}

class PlaylistInfo {
  final String id;
  final String title;
  const PlaylistInfo(this.id, this.title);
}

/// Sección de videos (programas recientes o una lista de reproducción).
class Section {
  final String title;
  final Future<List<VideoItem>> Function() loader;
  Future<List<VideoItem>>? _future;

  Section(this.title, this.loader, {List<VideoItem>? initial}) {
    if (initial != null) _future = Future.value(initial);
  }

  Future<List<VideoItem>> get future => _future ??= loader();

  void reset() => _future = null;
}

class YoutubeService {
  static const String _desktopUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0 Safari/537.36';

  static Future<List<VideoItem>> _feed(String query) async {
    final r = await http
        .get(
          Uri.parse('https://www.youtube.com/feeds/videos.xml?$query'),
          headers: {'User-Agent': _desktopUa},
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('RSS ${r.statusCode}');
    }
    final doc = XmlDocument.parse(utf8.decode(r.bodyBytes));
    final items = <VideoItem>[];
    for (final e in doc.findAllElements('entry')) {
      final id = e.findElements('yt:videoId').firstOrNull?.innerText.trim();
      final title = e.findElements('title').firstOrNull?.innerText.trim();
      final pub = e.findElements('published').firstOrNull?.innerText.trim();
      if (id == null || id.isEmpty) continue;
      items.add(VideoItem(
        id: id,
        title: (title == null || title.isEmpty) ? 'Sin título' : title,
        published: pub == null ? null : DateTime.tryParse(pub),
      ));
    }
    return items;
  }

  /// Videos subidos recientemente, SIN transmisiones en vivo ni Shorts.
  ///
  /// YouTube genera para cada canal una lista automática "UULF…" que solo
  /// contiene los videos normales (UU = todo, UULV = en vivo, UUSH = shorts).
  /// Si por algún motivo no responde, se usa el RSS general del canal.
  static Future<List<VideoItem>> recent() async {
    try {
      final onlyVideos = await playlistVideos('UULF${kChannelId.substring(2)}');
      if (onlyVideos.isNotEmpty) return onlyVideos;
    } catch (_) {}
    return _feed('channel_id=$kChannelId');
  }

  /// Videos de una lista de reproducción (RSS de la lista).
  static Future<List<VideoItem>> playlistVideos(String playlistId) =>
      _feed('playlist_id=$playlistId');

  /// Listas de reproducción del canal, de la más recientemente modificada
  /// a la más antigua (orden "Último video agregado" de YouTube).
  static Future<List<PlaylistInfo>> playlists() async {
    final r = await http.get(
      Uri.parse(
          'https://www.youtube.com/channel/$kChannelId/playlists?view=1&sort=lad&hl=es'),
      headers: {
        'User-Agent': _desktopUa,
        'Accept-Language': 'es-VE,es;q=0.9',
        'Cookie': 'SOCS=CAI; CONSENT=YES+1',
      },
    ).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) {
      throw Exception('Playlists ${r.statusCode}');
    }
    final body = utf8.decode(r.bodyBytes);
    final m = RegExp(r'ytInitialData\s*=\s*(\{.*?\});\s*</script>', dotAll: true)
        .firstMatch(body);
    if (m == null) return [];
    final data = jsonDecode(m.group(1)!);

    final found = <String, String>{}; // conserva el orden de aparición

    void walk(dynamic n) {
      if (n is Map) {
        String? id;
        String? title;
        if (n['playlistId'] is String && n['title'] != null) {
          id = n['playlistId'] as String;
          title = _text(n['title']);
        } else if (n['contentId'] is String &&
            '${n['contentType']}'.contains('PLAYLIST')) {
          id = n['contentId'] as String;
          final meta = n['metadata'];
          if (meta is Map) {
            final lm = meta['lockupMetadataViewModel'];
            if (lm is Map && lm['title'] is Map) {
              title = (lm['title'] as Map)['content']?.toString();
            }
          }
        }
        if (id != null && title != null && title.isNotEmpty) {
          found.putIfAbsent(id, () => title!);
        }
        for (final v in n.values) {
          walk(v);
        }
      } else if (n is List) {
        for (final v in n) {
          walk(v);
        }
      }
    }

    walk(data);
    return found.entries.map((e) => PlaylistInfo(e.key, e.value)).toList();
  }

  static String? _text(dynamic t) {
    if (t is Map) {
      if (t['simpleText'] is String) return t['simpleText'] as String;
      final runs = t['runs'];
      if (runs is List && runs.isNotEmpty) {
        return runs.map((r) => r is Map ? (r['text'] ?? '') : '').join();
      }
    }
    return null;
  }
}
