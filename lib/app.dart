// Owner: Louis | FR: FR-01, FR-03, FR-29

import 'dart:async';

import 'package:budget_bites/core/services/local_storage.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/onboarding/screens/welcome_screen.dart';
import 'package:budget_bites/i18n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

class SmartBitesApp extends StatefulWidget {
  const SmartBitesApp({
    super.key,
    this.onThemeModeChanged,
    this.initialThemeMode = ThemeMode.system,
    this.locale = const Locale('id'),
  });
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final ThemeMode initialThemeMode;
  final Locale locale;

  @override
  State<SmartBitesApp> createState() => _SmartBitesAppState();
}

class _SmartBitesAppState extends State<SmartBitesApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    unawaited(_restoreThemeMode());
  }

  Future<void> _restoreThemeMode() async {
    final savedDark = await LocalStorage.loadDarkMode();
    if (!mounted || savedDark == null) return;
    final restored = savedDark ? ThemeMode.dark : ThemeMode.light;
    if (restored != _themeMode) {
      setState(() => _themeMode = restored);
    }
  }

  void handleThemeModeChanged(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
    if (mode != ThemeMode.system) {
      unawaited(LocalStorage.saveDarkMode(isDark: mode == ThemeMode.dark));
    }
    widget.onThemeModeChanged?.call(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      locale: widget.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: WelcomeScreen(onThemeModeChanged: handleThemeModeChanged),
    );
  }
}
