import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import 'config.dart';
import 'videos_page.dart' show formatDate;
import 'youtube_service.dart';

class PlayerPage extends StatefulWidget {
  final VideoItem video;
  const PlayerPage({super.key, required this.video});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
    videoId: widget.video.id,
    autoPlay: true,
    params: const YoutubePlayerParams(
      showFullscreenButton: true,
      strictRelatedVideos: true,
      // Evita el error 152-4: el reproductor se incrusta con el origen
      // privacy-enhanced de YouTube en lugar de www.youtube.com.
      origin: 'https://www.youtube-nocookie.com',
    ),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return YoutubePlayerScaffold(
      controller: _controller,
      aspectRatio: 16 / 9,
      builder: (context, player) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: kNavy,
            title: Image.asset('assets/logo_blanco.png', height: 40),
          ),
          body: ListView(
            children: [
              player,
              YoutubeValueBuilder(
                controller: _controller,
                buildWhen: (o, n) => o.hasError != n.hasError,
                builder: (context, value) {
                  if (!value.hasError) return const SizedBox.shrink();
                  return Container(
                    width: double.infinity,
                    color: Colors.red.shade900,
                    padding: const EdgeInsets.all(12),
                    child: const Text(
                      'No se pudo reproducir aquí. '
                      'Toca "Abrir en YouTube" para verlo.',
                    ),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    if (v.published != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          formatDate(v.published!),
                          style: const TextStyle(color: Colors.white54),
                        ),
                      ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Abrir en YouTube'),
                      onPressed: () => launchUrl(
                        Uri.parse('https://www.youtube.com/watch?v=${v.id}'),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
