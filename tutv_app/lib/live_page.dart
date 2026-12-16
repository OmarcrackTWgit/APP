import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'config.dart';

/// Transmisión en vivo (HLS). Al salir de la página se libera el reproductor
/// y al volver se reconecta al punto en vivo.
class LivePage extends StatefulWidget {
  const LivePage({super.key});

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  VideoPlayerController? _vc;
  ChewieController? _cc;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _error = false);
    try {
      final vc = VideoPlayerController.networkUrl(Uri.parse(kLiveUrl));
      _vc = vc;
      await vc.initialize();
      if (!mounted) return;
      final ar = vc.value.aspectRatio;
      _cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: true,
        isLive: true,
        allowFullScreen: true,
        allowMuting: true,
        aspectRatio: ar > 0 ? ar : 16 / 9,
      );
      setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _retry() async {
    _cc?.dispose();
    await _vc?.dispose();
    _cc = null;
    _vc = null;
    await _init();
  }

  @override
  void dispose() {
    _cc?.dispose();
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget player;
    if (_error) {
      player = AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 40),
              const SizedBox(height: 8),
              const Text('No se pudo cargar la transmisión'),
              const SizedBox(height: 8),
              FilledButton(onPressed: _retry, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    } else if (_cc == null) {
      player = const AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      player = AspectRatio(
        aspectRatio: _cc!.aspectRatio ?? 16 / 9,
        child: Chewie(controller: _cc!),
      );
    }

    return SafeArea(
      top: false,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'EN VIVO',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Disfruta de la mejor televisión en vivo'),
                ),
              ],
            ),
          ),
          player,
          const SizedBox(height: 16),
          const Text(
            'Desliza hacia la izquierda para ver programas  ›',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
