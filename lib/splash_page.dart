import 'package:flutter/material.dart';

import 'config.dart';
import 'home_page.dart';

/// Animación inicial: el logo baja suavemente desde arriba de la pantalla.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _drop =
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    precacheImage(const AssetImage('assets/logo_blanco.png'), context);
    _run();
  }

  Future<void> _run() async {
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    await _ctrl.forward();
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double logo = (size.shortestSide * 0.6).clamp(160.0, 320.0).toDouble();
    return Scaffold(
      backgroundColor: kNavy,
      body: Center(
        child: AnimatedBuilder(
          animation: _drop,
          builder: (context, child) {
            // Empieza justo fuera del borde superior de la pantalla.
            final startY = -(size.height / 2 + logo);
            return Transform.translate(
              offset: Offset(0, startY * (1 - _drop.value)),
              child: child,
            );
          },
          child: Image.asset(
            'assets/logo_blanco.png',
            width: logo,
            height: logo,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
