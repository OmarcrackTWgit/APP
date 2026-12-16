import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class _PlayerPageState extends State<PlayerPage>
    with WidgetsBindingObserver {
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

  StreamSubscription<YoutubePlayerValue>? _sub;
  Timer? _widenTimer;
  bool _wasFull = false;
  bool _sawLandscape = false;
  bool _rotationLocked = false;
  DateTime? _widenedAt;

  bool get _isPortrait {
    final s =
        WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;
    return s.height > s.width;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _controller.listen(_onValue);
  }

  /// Al entrar a pantalla completa el reproductor fuerza solo horizontal.
  /// Pasado un momento (ya girada la pantalla) se vuelve a permitir todo
  /// para que al girar el teléfono a vertical se pueda salir.
  void _onValue(YoutubePlayerValue v) {
    final full = v.fullScreenOption.enabled;
    if (full == _wasFull) return;
    _wasFull = full;
    _widenTimer?.cancel();
    _widenedAt = null;
    if (full) {
      _sawLandscape = !_isPortrait;
      if (!_rotationLocked) {
        _widenTimer = Timer(const Duration(milliseconds: 900), () {
          if (!mounted || !_controller.value.fullScreenOption.enabled) return;
          _widenedAt = DateTime.now();
          SystemChrome.setPreferredOrientations(DeviceOrientation.values);
        });
      }
    } else {
      _sawLandscape = false;
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!_controller.value.fullScreenOption.enabled) return;
    if (!_isPortrait) {
      _sawLandscape = true;
      return;
    }
    if (!_sawLandscape) return;
    final w = _widenedAt;
    if (w != null &&
        DateTime.now().difference(w) < const Duration(milliseconds: 800)) {
      // El sistema nos devolvió a vertical por sí solo: el giro automático
      // del teléfono está desactivado. Se mantiene horizontal.
      _rotationLocked = true;
      _widenedAt = null;
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      return;
    }
    // El usuario giró a vertical: salir de pantalla completa.
    _controller.exitFullScreen(lock: false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widenTimer?.cancel();
    _sub?.cancel();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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
