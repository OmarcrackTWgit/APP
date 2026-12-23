import 'package:flutter/material.dart';

import 'about_page.dart';
import 'config.dart';
import 'feed_service.dart';
import 'live_page.dart';
import 'videos_page.dart';
import 'youtube_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PageController _pc = PageController();
  final List<GlobalKey> _chipKeys = [];
  late final List<Section> _sections;
  Future<Feed?>? _feedFuture;
  bool _recentLoadedOnce = false;
  int _page = 0;

  /// Una sola descarga de feed.php por apertura de la app.
  Future<Feed?> _feed({bool fresh = false}) {
    if (fresh || _feedFuture == null) _feedFuture = FeedService.fetch();
    return _feedFuture!;
  }

  @override
  void initState() {
    super.initState();
    _sections = [Section('Programas recientes', _loadRecent)];
    _feed();
    _loadPlaylists();
  }

  Future<List<VideoItem>> _loadRecent() async {
    final feed = await _feed(fresh: _recentLoadedOnce);
    _recentLoadedOnce = true;
    if (feed != null && feed.recent.isNotEmpty) return feed.recent;
    return YoutubeService.recent(); // respaldo si el feed no está disponible
  }

  /// Una sección por cada lista de reproducción (de la más reciente a la más
  /// antigua). Usa el feed en caché; si no existe, lee YouTube directamente.
  Future<void> _loadPlaylists() async {
    try {
      final feed = await _feed();
      final List<Section> found;
      if (feed != null) {
        found = feed.playlists
            .map((p) => Section(p.title, () => _reloadPlaylist(p.id),
                initial: p.videos))
            .toList();
      } else {
        found = await _discoverPlaylists();
      }
      if (!mounted) return;
      setState(() => _sections.addAll(found));
    } catch (_) {
      // La app sigue funcionando con En vivo + Programas recientes.
    }
  }

  Future<List<VideoItem>> _reloadPlaylist(String id) async {
    final feed = await _feed(fresh: true);
    if (feed != null) {
      for (final p in feed.playlists) {
        if (p.id == id) return p.videos;
      }
    }
    return YoutubeService.playlistVideos(id);
  }

  Future<List<Section>> _discoverPlaylists() async {
    final lists = await YoutubeService.playlists();
    final results = await Future.wait<Section?>(lists.map((p) async {
      try {
        final v = await YoutubeService.playlistVideos(p.id);
        if (v.isEmpty) return null;
        return Section(
          p.title,
          () => YoutubeService.playlistVideos(p.id),
          initial: v,
        );
      } catch (_) {
        return null;
      }
    }));
    return results.whereType<Section>().toList();
  }

  GlobalKey _keyFor(int i) {
    while (_chipKeys.length <= i) {
      _chipKeys.add(GlobalKey());
    }
    return _chipKeys[i];
  }

  void _onPage(int i) {
    setState(() => _page = i);
    final ctx = _keyFor(i).currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.5,
      );
    }
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['En vivo', ..._sections.map((s) => s.title)];
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: kNavy,
              border: Border(bottom: BorderSide(color: Colors.white12)),
            ),
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 4, top: 4, bottom: 4),
                  child: Row(
                    children: [
                      Image.asset('assets/logo_blanco.png', height: 60),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          '#TelevisionQueEstáContigo',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Acerca de',
                        icon: const Icon(Icons.info_outline, color: Colors.white70),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AboutPage()),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        for (var i = 0; i < titles.length; i++)
                          Padding(
                            key: _keyFor(i),
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(titles[i]),
                              selected: i == _page,
                              showCheckmark: false,
                              selectedColor: Colors.white,
                              backgroundColor: kNavyLight,
                              side: BorderSide.none,
                              labelStyle: TextStyle(
                                color: i == _page ? kNavy : Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => _pc.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              onPageChanged: _onPage,
              itemCount: titles.length,
              itemBuilder: (context, i) {
                if (i == 0) return const LivePage();
                final s = _sections[i - 1];
                return VideosPage(key: ObjectKey(s), section: s);
              },
            ),
          ),
        ],
      ),
    );
  }
}
