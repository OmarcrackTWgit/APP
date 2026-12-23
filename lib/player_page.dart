import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player/youtube_player.dart';

import 'config.dart';
import 'videos_page.dart' show formatDate;
import 'youtube_service.dart';

class PlayerPage extends StatefulWidget {
  final VideoItem video;
  const PlayerPage({super.key, required this.video});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  // El paquete envía el ID de la app (applicationId) como Referer y origin,
  // que es lo que exige YouTube a los reproductores incrustados.
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
    videoId: widget.video.id,
    autoPlay: true,
    params: const YoutubePlayerParams(
      showFullscreenButton: true,
      strictRelatedVideos: true,
      // En pantalla completa el video sigue el sensor del teléfono.
      fullscreenOrientation: FullscreenOrientation.auto,
    ),
  );

  StreamSubscription<YoutubePlayerValue>? _sub;
  bool _sawLandscape = false;

  bool get _isPortrait {
    final s =
        WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;
    return s.height > s.width;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _controller.stream.listen((v) {
      if (v.isFullScreen && !_isPortrait) _sawLandscape = true;
      if (!v.isFullScreen) _sawLandscape = false;
    });
  }

  /// Si estás en pantalla completa y giras el teléfono a vertical,
  /// sale de pantalla completa (como la app de YouTube).
  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!_controller.value.isFullScreen) {
      _sawLandscape = false;
      return;
    }
    if (!_isPortrait) {
      _sawLandscape = true;
      return;
    }
    if (_sawLandscape) {
      _sawLandscape = false;
      _controller.exitFullScreen();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kNavy,
        title: Image.asset('assets/logo_blanco.png', height: 40),
      ),
      body: ListView(
        children: [
          YoutubePlayer(controller: _controller, aspectRatio: 16 / 9),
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
  }
}
