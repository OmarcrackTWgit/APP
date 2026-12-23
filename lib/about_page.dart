import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  Future<void> _open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          Center(child: Image.asset('assets/logo_blanco.png', height: 130)),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Televisión en vivo y programas de YouTube.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ),
          const SizedBox(height: 24),
          if (kPrivacyUrl.isNotEmpty)
            _LinkTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Política de privacidad',
              onTap: () => _open(Uri.parse(kPrivacyUrl)),
            ),
          _LinkTile(
            icon: Icons.gavel_outlined,
            title: 'Términos de servicio de YouTube',
            onTap: () => _open(Uri.parse(kYoutubeTermsUrl)),
          ),
          _LinkTile(
            icon: Icons.policy_outlined,
            title: 'Política de privacidad de Google',
            onTap: () => _open(Uri.parse(kGooglePrivacyUrl)),
          ),
          if (kContactEmail.isNotEmpty)
            _LinkTile(
              icon: Icons.mail_outline,
              title: 'Contacto: $kContactEmail',
              onTap: () => _open(Uri(scheme: 'mailto', path: kContactEmail)),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Text(
              'Esta app utiliza servicios de la API de YouTube. Al usarla '
              'aceptas los Términos de servicio de YouTube. Los videos y la '
              'señal en vivo pertenecen a sus respectivos titulares.',
              style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _LinkTile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title),
      trailing: const Icon(Icons.open_in_new, size: 18, color: Colors.white38),
      onTap: onTap,
    );
  }
}
