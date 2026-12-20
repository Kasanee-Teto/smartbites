// Owner: Louis | FR: FR-01 (PRD v1.2 — Option B Local Demo Auth)
//
// IMPORTANT: Ini adalah autentikasi DEMO LOKAL khusus UI tugas kuliah
// (tanpa backend, tanpa server, tanpa sinkronisasi cloud). Jangan gunakan
// mekanisme hash lokal ini sebagai pengganti autentikasi backend produksi.
// Kata sandi TIDAK PERNAH disimpan dalam teks polos (plaintext) di
// shared_preferences; hanya hash lokal bergaram (salted digest) yang disimpan.

import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class LocalAuthSession {
  const LocalAuthSession({
    required this.email,
    required this.displayName,
    required this.loggedInAt,
  });

  final String email;
  final String displayName;
  final DateTime loggedInAt;

  Map<String, Object?> toJson() => {
    'email': email,
    'displayName': displayName,
    'loggedInAt': loggedInAt.toIso8601String(),
  };

  static LocalAuthSession? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final email = raw['email'];
    final displayName = raw['displayName'];
    final loggedInRaw = raw['loggedInAt'];
    if (email is! String || email.trim().isEmpty) return null;
    if (displayName is! String || displayName.trim().isEmpty) return null;
    if (loggedInRaw is! String) return null;
    final parsed = DateTime.tryParse(loggedInRaw);
    if (parsed == null) return null;
    return LocalAuthSession(
      email: email.trim().toLowerCase(),
      displayName: displayName.trim(),
      loggedInAt: parsed.isUtc ? parsed.toLocal() : parsed,
    );
  }
}

class AuthResult {
  const AuthResult({required this.success, this.session, this.errorMessage});

  final bool success;
  final LocalAuthSession? session;
  final String? errorMessage;
}

class _LocalAccountRecord {
  const _LocalAccountRecord({
    required this.email,
    required this.displayName,
    required this.salt,
    required this.passwordHash,
  });

  final String email;
  final String displayName;
  final String salt;
  final String passwordHash;

  Map<String, Object?> toJson() => {
    'email': email,
    'displayName': displayName,
    'salt': salt,
    'passwordHash': passwordHash,
  };

  static _LocalAccountRecord? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final email = raw['email'];
    final displayName = raw['displayName'];
    final salt = raw['salt'];
    final hash = raw['passwordHash'];
    if (email is! String ||
        displayName is! String ||
        salt is! String ||
        hash is! String) {
      return null;
    }
    if (email.trim().isEmpty ||
        displayName.trim().isEmpty ||
        salt.isEmpty ||
        hash.isEmpty) {
      return null;
    }
    return _LocalAccountRecord(
      email: email.trim().toLowerCase(),
      displayName: displayName.trim(),
      salt: salt,
      passwordHash: hash,
    );
  }
}

/// Layanan autentikasi demo lokal (UI-only, tanpa backend) dengan sesi di
/// `shared_preferences`.
class LocalAuthService {
  const LocalAuthService();

  static const int schemaVersion = 1;
  static const String accountsKey = 'smartbites_auth_accounts_v1';
  static const String sessionKey = 'smartbites_auth_session_v1';

  // Akun demo bawaan agar penguji dapat mencoba aplikasi tanpa registrasi.
  static const String demoEmail = 'rani@smartbites.id';
  static const String demoPassword = 'smartbites123';
  static const String demoName = 'Rani';
  static const String _demoSalt = 'sb_demo_salt_v1';

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Validasi format email (trimmed & non-empty).
  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Validasi kata sandi (trimmed, non-empty, minimal 8 karakter).
  static String? validatePassword(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (trimmed.length < 8) {
      return 'Kata sandi minimal 8 karakter';
    }
    return null;
  }

  /// Validasi nama pengguna (trimmed & non-empty).
  static String? validateDisplayName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    return null;
  }

  /// Hash deterministik lokal bergaram agar tidak ada password plaintext yang
  /// ditulis ke penyimpanan lokal. (Khusus demo lokal, bukan kriptografi server.)
  static String hashPasswordLocal(String password, String salt) {
    final input = utf8.encode('$salt::smartbites_local_demo::$password');
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    var h3 = 0x85ebca6b;
    var h4 = 0xc2b2ae35;
    for (var round = 0; round < 64; round++) {
      for (final byte in input) {
        h1 = ((h1 ^ (byte + round)) * 0x01000193) & 0xFFFFFFFF;
        h2 = ((h2 + h1 + byte) * 0x27d4eb2d) & 0xFFFFFFFF;
        h3 = ((h3 ^ (h2 >> 3) ^ byte) * 0x165667b1) & 0xFFFFFFFF;
        h4 = ((h4 + h3 + (h1 << 1)) * 0x01000193) & 0xFFFFFFFF;
      }
    }
    return [
      h1,
      h2,
      h3,
      h4,
    ].map((part) => part.toRadixString(16).padLeft(8, '0')).join();
  }

  static String _generateSalt() {
    final random = Random();
    final bytes = List<int>.generate(12, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  Future<List<_LocalAccountRecord>> _loadAccounts(
    SharedPreferences prefs,
  ) async {
    final seededDemo = _LocalAccountRecord(
      email: demoEmail,
      displayName: demoName,
      salt: _demoSalt,
      passwordHash: hashPasswordLocal(demoPassword, _demoSalt),
    );
    final raw = prefs.getString(accountsKey);
    if (raw == null || raw.trim().isEmpty) {
      return [seededDemo];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['schemaVersion'] != schemaVersion) {
        return [seededDemo];
      }
      final list = decoded['accounts'];
      if (list is! List) return [seededDemo];
      final accounts = <_LocalAccountRecord>[];
      for (final entry in list) {
        final parsed = _LocalAccountRecord.tryFromJson(entry);
        if (parsed != null) accounts.add(parsed);
      }
      if (!accounts.any((a) => a.email == demoEmail)) {
        accounts.insert(0, seededDemo);
      }
      return accounts;
    } on FormatException {
      return [seededDemo];
    }
  }

  Future<void> _saveAccounts(
    SharedPreferences prefs,
    List<_LocalAccountRecord> accounts,
  ) async {
    await prefs.setString(
      accountsKey,
      jsonEncode({
        'schemaVersion': schemaVersion,
        'accounts': [for (final account in accounts) account.toJson()],
      }),
    );
  }

  Future<void> _saveSession(
    SharedPreferences prefs,
    LocalAuthSession session,
  ) async {
    await prefs.setString(
      sessionKey,
      jsonEncode({'schemaVersion': schemaVersion, 'session': session.toJson()}),
    );
  }

  /// Mengambil sesi aktif dari `shared_preferences` (mengembalikan `null` jika
  /// tidak ada atau data rusak).
  Future<LocalAuthSession?> getActiveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(sessionKey);
      if (raw == null || raw.trim().isEmpty) return null;
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['schemaVersion'] != schemaVersion) {
        await prefs.remove(sessionKey);
        return null;
      }
      final session = LocalAuthSession.tryFromJson(decoded['session']);
      if (session == null) {
        await prefs.remove(sessionKey);
      }
      return session;
    } on Object {
      return null;
    }
  }

  /// Login dengan pesan kegagalan generik agar tidak membocorkan keberadaan akun.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();
    if (validateEmail(normalizedEmail) != null ||
        validatePassword(trimmedPassword) != null) {
      return const AuthResult(
        success: false,
        errorMessage: 'Email atau kata sandi tidak sesuai.',
      );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _loadAccounts(prefs);
      final account = accounts
          .where((item) => item.email == normalizedEmail)
          .firstOrNull;
      if (account == null ||
          hashPasswordLocal(trimmedPassword, account.salt) !=
              account.passwordHash) {
        return const AuthResult(
          success: false,
          errorMessage: 'Email atau kata sandi tidak sesuai.',
        );
      }

      final session = LocalAuthSession(
        email: account.email,
        displayName: account.displayName,
        loggedInAt: DateTime.now(),
      );
      await _saveAccounts(prefs, accounts);
      await _saveSession(prefs, session);
      return AuthResult(success: true, session: session);
    } on Object {
      return const AuthResult(
        success: false,
        errorMessage: 'Tidak dapat memproses login saat ini. Coba lagi.',
      );
    }
  }

  /// Masuk cepat ke akun demo lokal bawaan (`Rani`).
  Future<AuthResult> loginAsDemo() {
    return login(email: demoEmail, password: demoPassword);
  }

  /// Mendaftarkan akun lokal baru (hanya menyimpan hash bergaram, bukan plaintext).
  Future<AuthResult> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final nameError = validateDisplayName(displayName);
    if (nameError != null) {
      return AuthResult(success: false, errorMessage: nameError);
    }
    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult(success: false, errorMessage: emailError);
    }
    final passwordError = validatePassword(password);
    if (passwordError != null) {
      return AuthResult(success: false, errorMessage: passwordError);
    }

    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = displayName.trim();
    final trimmedPassword = password.trim();

    try {
      final prefs = await SharedPreferences.getInstance();
      final accounts = await _loadAccounts(prefs);
      if (accounts.any((item) => item.email == normalizedEmail)) {
        return const AuthResult(
          success: false,
          errorMessage: 'Email sudah terdaftar. Silakan masuk.',
        );
      }

      final salt = _generateSalt();
      accounts.add(
        _LocalAccountRecord(
          email: normalizedEmail,
          displayName: trimmedName,
          salt: salt,
          passwordHash: hashPasswordLocal(trimmedPassword, salt),
        ),
      );
      final session = LocalAuthSession(
        email: normalizedEmail,
        displayName: trimmedName,
        loggedInAt: DateTime.now(),
      );
      await _saveAccounts(prefs, accounts);
      await _saveSession(prefs, session);
      return AuthResult(success: true, session: session);
    } on Object {
      return const AuthResult(
        success: false,
        errorMessage: 'Tidak dapat menyimpan akun lokal saat ini.',
      );
    }
  }

  /// Menghapus sesi aktif saja. Data menu, anggaran, dan akun tetap tersimpan.
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(sessionKey);
    } on Object {
      // Abaikan jika plugin tidak tersedia di lingkungan pengujian widget.
    }
  }
}
