// Owner: Louis | FR: FR-01, FR-03

import 'dart:async';

import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/auth/screens/login_screen.dart';
import 'package:budget_bites/features/auth/services/local_auth_service.dart';
import 'package:budget_bites/i18n/generated/app_localizations.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:budget_bites/navigation/services/local_storage_service.dart';
import 'package:flutter/material.dart';

class SmartBitesApp extends StatefulWidget {
  const SmartBitesApp({
    super.key,
    this.onThemeModeChanged,
    this.initialThemeMode = ThemeMode.system,
    this.locale = const Locale('id'),
    this.initialSession,
    this.authService = const LocalAuthService(),
    this.storageService = const LocalStorageService(),
  });

  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final ThemeMode initialThemeMode;
  final Locale locale;
  final LocalAuthSession? initialSession;
  final LocalAuthService authService;
  final LocalStorageService storageService;

  @override
  State<SmartBitesApp> createState() => _SmartBitesAppState();
}

class _SmartBitesAppState extends State<SmartBitesApp> {
  late ThemeMode _themeMode;
  LocalAuthSession? _session;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    _session = widget.initialSession;
    if (_session == null) {
      unawaited(_restoreSession());
    }
  }

  Future<void> _restoreSession() async {
    final restored = await widget.authService.getActiveSession();
    if (!mounted || restored == null || _session != null) return;
    setState(() => _session = restored);
  }

  void handleThemeModeChanged(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
    widget.onThemeModeChanged?.call(mode);
  }

  void _handleAuthenticated(LocalAuthSession session) {
    setState(() => _session = session);
  }

  Future<void> _handleLogout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      locale: widget.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: session == null
          ? LoginScreen(
              authService: widget.authService,
              onAuthenticated: _handleAuthenticated,
            )
          : MainNavigation(
              userName: session.displayName,
              userEmail: session.email,
              onThemeModeChanged: handleThemeModeChanged,
              onLogout: () => unawaited(_handleLogout()),
              storageService: widget.storageService,
            ),
    );
  }
}
