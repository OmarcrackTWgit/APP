import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config.dart';
import 'splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: kNavy,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: kNavyDark,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const TuTvApp());
}

class TuTvApp extends StatelessWidget {
  const TuTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kNavy,
      brightness: Brightness.dark,
    ).copyWith(
      surface: kNavyDark,
      primary: Colors.white,
      onPrimary: kNavy,
    );
    return MaterialApp(
      title: 'TuTV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: kNavyDark,
        appBarTheme: const AppBarTheme(
          backgroundColor: kNavy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        progressIndicatorTheme:
            const ProgressIndicatorThemeData(color: Colors.white),
      ),
      home: const SplashPage(),
    );
  }
}
