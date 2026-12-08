import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_screen.dart';
import 'services/desktop_service.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final isPrimary = await DesktopService.instance.ensureSingleInstance();
  if (!isPrimary) {
    exit(0);
  }
  await DesktopService.instance.initWindow();
  runApp(const TickFlowApp());
}

class TickFlowApp extends StatefulWidget {
  const TickFlowApp({super.key});

  @override
  State<TickFlowApp> createState() => _TickFlowAppState();
}

class _TickFlowAppState extends State<TickFlowApp> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF4772FA);

    return MaterialApp(
      title: '轻滴清单',
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        cardColor: Colors.white,
        scrollbarTheme: ScrollbarThemeData(
          thickness: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered) ? 6.0 : 4.0,
          ),
          radius: const Radius.circular(8),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered)
                ? Colors.black26
                : Colors.black12,
          ),
          trackVisibility: const WidgetStatePropertyAll(false),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        scrollbarTheme: ScrollbarThemeData(
          thickness: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered) ? 6.0 : 4.0,
          ),
          radius: const Radius.circular(8),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.hovered)
                ? Colors.white30
                : Colors.white12,
          ),
          trackVisibility: const WidgetStatePropertyAll(false),
        ),
      ),
      home: HomeScreen(controller: _controller),
    );
  }
}
