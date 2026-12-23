import 'package:flutter/material.dart';

/// Señal en vivo (HLS).
const String kLiveUrl =
    'https://astl-mainstr.qvixsolutions.com/asltvtu_ext/index.m3u8';

/// Canal oficial de TuTV en YouTube ("Tu Tv VE").
const String kChannelId = 'UC3SufEA0bbmqewmUh5k_guw';

/// Paleta: todo gira en torno al azul marino y el logo blanco.
const Color kNavy = Color(0xFF0B1F4D); // azul marino principal (igual al ícono)
const Color kNavyDark = Color(0xFF071536); // fondo de las pantallas
const Color kNavyLight = Color(0xFF16306F); // chips, tarjetas, superficies
const Color kAccent = Colors.white;

/// Estos valores los inyecta el workflow de compilación (--dart-define).
/// Dirección de feed.php en el sitio del canal (caché de YouTube).
const String kFeedUrl = String.fromEnvironment('FEED_URL');

/// Política de privacidad pública (obligatoria en Google Play).
const String kPrivacyUrl = String.fromEnvironment('PRIVACY_URL');

/// Correo de contacto que se muestra en "Acerca de".
const String kContactEmail = String.fromEnvironment('CONTACT_EMAIL');

const String kYoutubeTermsUrl = 'https://www.youtube.com/t/terms';
const String kGooglePrivacyUrl = 'https://policies.google.com/privacy';
