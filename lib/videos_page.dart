import 'package:flutter/material.dart';

import 'player_page.dart';
import 'youtube_service.dart';

class VideosPage extends StatefulWidget {
  final Section section;
  const VideosPage({super.key, required this.section});

  @override
  State<VideosPage> createState() => _VideosPageState();
}

class _VideosPageState extends State<VideosPage> {
  late Future<List<VideoItem>> _future = widget.section.future;

  Future<void> _refresh() async {
    widget.section.reset();
    setState(() => _future = widget.section.future);
    await _future.catchError((_) => <VideoItem>[]);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<VideoItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return const _Message(
              icon: Icons.wifi_off,
              text: 'No se pudieron cargar los videos.\n'
                  'Desliza hacia abajo para reintentar.',
            );
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return const _Message(
              icon: Icons.video_library_outlined,
              text: 'No hay videos todavía.',
            );
          }
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) => VideoCard(item: items[i]),
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 320,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 44, color: Colors.white54),
                const SizedBox(height: 12),
                Text(text, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

String formatDate(DateTime d) {
  final l = d.toLocal();
  final dd = l.day.toString().padLeft(2, '0');
  final mm = l.month.toString().padLeft(2, '0');
  return '$dd/$mm/${l.year}';
}

class VideoCard extends StatelessWidget {
  final VideoItem item;
  const VideoCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PlayerPage(video: item)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      item.thumb,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: Colors.black26),
                    ),
                    const Center(
                      child: Icon(Icons.play_circle_fill,
                          size: 56, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            if (item.published != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  formatDate(item.published!),
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
