import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/auth/screens/login_screen.dart';
import 'package:budget_bites/features/auth/screens/register_screen.dart';
import 'package:budget_bites/features/auth/services/local_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'LoginScreen validates inputs, shows generic error, and logs in demo',
    (tester) async {
      LocalAuthSession? signedIn;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(onAuthenticated: (s) => signedIn = s),
        ),
      );
      await tester.pumpAndSettle();

      // Submit empty
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

      // Wrong password shows generic error
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'rani@smartbites.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kata Sandi'),
        'passwordsalah',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi tidak sesuai.'), findsOneWidget);
      expect(signedIn, isNull);

      // Demo login button works
      await tester.ensureVisible(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.tap(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.pumpAndSettle();
      expect(signedIn?.email, LocalAuthService.demoEmail);
    },
  );

  testWidgets('RegisterScreen validates and returns created session', (
    tester,
  ) async {
    LocalAuthSession? registered;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LoginScreen(onAuthenticated: (s) => registered = s),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.widgetWithText(TextButton, 'Daftar'));
    await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Lengkap'),
      'Budi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'budi@smartbites.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      'pendek',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi'),
      'beda1234',
    );
    await tester.ensureVisible(find.text('Daftar & Mulai'));
    await tester.tap(find.text('Daftar & Mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Kata sandi minimal 8 karakter'), findsOneWidget);
    expect(find.text('Kata sandi tidak sama'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kata Sandi'),
      'aman12345',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi'),
      'aman12345',
    );
    await tester.ensureVisible(find.text('Daftar & Mulai'));
    await tester.tap(find.text('Daftar & Mulai'));
    await tester.pumpAndSettle();

    expect(registered?.displayName, 'Budi');
    expect(registered?.email, 'budi@smartbites.id');
  });

  testWidgets(
    'Login & Register have no overflow across 360/600/840/1024 and text scale 1.3',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in const [
        Size(360, 640),
        Size(600, 960),
        Size(840, 1024),
        Size(1024, 768),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: LoginScreen(onAuthenticated: (_) {}),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Login at $size');

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const RegisterScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Register at $size');
      }
    },
  );
}
