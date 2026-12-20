import 'package:budget_bites/features/auth/services/local_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const auth = LocalAuthService();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('validation rules enforce trimmed email and min 8-char password', () {
    expect(LocalAuthService.validateEmail('   '), 'Email wajib diisi');
    expect(
      LocalAuthService.validateEmail('bukan-email'),
      'Format email tidak valid',
    );
    expect(LocalAuthService.validateEmail(' rani@smartbites.id '), isNull);

    expect(LocalAuthService.validatePassword('   '), 'Kata sandi wajib diisi');
    expect(
      LocalAuthService.validatePassword('1234567'),
      'Kata sandi minimal 8 karakter',
    );
    expect(LocalAuthService.validatePassword(' 12345678 '), isNull);

    expect(
      LocalAuthService.validateDisplayName('   '),
      'Nama lengkap wajib diisi',
    );
    expect(LocalAuthService.validateDisplayName('Rani'), isNull);
  });

  test(
    'demo login works and wrong credentials return generic failure',
    () async {
      final wrongEmail = await auth.login(
        email: 'tidakada@smartbites.id',
        password: 'password123',
      );
      final wrongPassword = await auth.login(
        email: LocalAuthService.demoEmail,
        password: 'salahpassword',
      );
      expect(wrongEmail.success, isFalse);
      expect(wrongPassword.success, isFalse);
      expect(wrongEmail.errorMessage, wrongPassword.errorMessage);
      expect(wrongPassword.errorMessage, 'Email atau kata sandi tidak sesuai.');

      final ok = await auth.loginAsDemo();
      expect(ok.success, isTrue);
      expect(ok.session?.displayName, LocalAuthService.demoName);
      expect(ok.session?.email, LocalAuthService.demoEmail);

      final restored = await auth.getActiveSession();
      expect(restored?.email, LocalAuthService.demoEmail);
    },
  );

  test('register stores salted hash (never plaintext) and logout clears session only', () async {
    const secret = 'RahasiaKos99!';
    final registered = await auth.register(
      displayName: 'Dimas',
      email: 'dimas@kos.id',
      password: secret,
    );
    expect(registered.success, isTrue);
    expect(registered.session?.displayName, 'Dimas');

    final prefs = await SharedPreferences.getInstance();
    final accountsRaw = prefs.getString(LocalAuthService.accountsKey) ?? '';
    expect(accountsRaw, isNotEmpty);
    expect(accountsRaw.contains(secret), isFalse);

    final duplicate = await auth.register(
      displayName: 'Dimas 2',
      email: 'DIMAS@kos.id',
      password: 'passwordLain1',
    );
    expect(duplicate.success, isFalse);
    expect(duplicate.errorMessage, 'Email sudah terdaftar. Silakan masuk.');

    // Logout removes only session key, registered account remains intact
    await auth.logout();
    expect(await auth.getActiveSession(), isNull);
    final relogin = await auth.login(email: 'dimas@kos.id', password: secret);
    expect(relogin.success, isTrue);
  });

  test('corrupted session JSON returns null cleanly', () async {
    SharedPreferences.setMockInitialValues({
      LocalAuthService.sessionKey: '{corrupt-json',
    });
    expect(await auth.getActiveSession(), isNull);
  });
}
