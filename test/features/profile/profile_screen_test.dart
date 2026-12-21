import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _profile = UserProfile(
  weeklyBudget: 300000,
  waterTargetMl: 2000,
  allergies: ['Kacang'],
  preferences: ['Hemat'],
);

Widget _wrap(ProfileScreen screen) {
  return MaterialApp(
    home: Scaffold(body: screen),
  );
}

void main() {
  group('Alergi makanan', () {
    testWidgets(
      'memilih alergi menambah item tanpa menghapus yang lama',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        await tester.ensureVisible(find.text('Telur'));
        await tester.tap(find.text('Telur'));
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(
          updated!.allergies,
          containsAll(['Kacang', 'Telur']),
        );
      },
    );

    testWidgets(
      'menghapus pilihan alergi',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        await tester.ensureVisible(find.text('Kacang'));
        await tester.tap(find.text('Kacang'));
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.allergies, isEmpty);
      },
    );
  });

  group('Budget mingguan', () {
    testWidgets(
      'menampilkan budget awal dengan format Rupiah',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (_) {},
            ),
          ),
        );

        final field = tester.widget<TextField>(
          find.byType(TextField),
        );

        expect(field.controller!.text, '300.000');
        expect(
          find.text('Anggaran tersimpan'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'input budget mengirim nilai baru setelah disimpan',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final budgetField = find.byType(TextField);

        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, '500000');
        await tester.pumpAndSettle();

        // Belum mengirim perubahan sebelum disimpan.
        expect(updated, isNull);

        final saveButton = find.widgetWithText(
          FilledButton,
          'Simpan anggaran',
        );

        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.weeklyBudget, 500000);

        // Pengaturan lain tidak ikut berubah.
        expect(updated!.waterTargetMl, 2000);
        expect(updated!.allergies, ['Kacang']);
        expect(updated!.preferences, ['Hemat']);
      },
    );

    testWidgets(
      'menerima budget melebihi satu juta Rupiah',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final budgetField = find.byType(TextField);

        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, '2500000');
        await tester.pumpAndSettle();

        final field = tester.widget<TextField>(
          budgetField,
        );

        expect(field.controller!.text, '2.500.000');

        final saveButton = find.widgetWithText(
          FilledButton,
          'Simpan anggaran',
        );

        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.weeklyBudget, 2500000);
      },
    );

    testWidgets(
      'budget di bawah batas minimum tidak dapat disimpan',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final budgetField = find.byType(TextField);

        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, '10000');
        await tester.pumpAndSettle();

        final field = tester.widget<TextField>(
          budgetField,
        );

        expect(field.decoration!.errorText, isNotNull);
        expect(
          field.decoration!.errorText,
          contains('Minimal'),
        );

        final saveButton = tester.widget<FilledButton>(
          find.widgetWithText(
            FilledButton,
            'Simpan anggaran',
          ),
        );

        expect(saveButton.onPressed, isNull);
        expect(updated, isNull);
      },
    );

    testWidgets(
      'budget kosong tidak dapat disimpan',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final budgetField = find.byType(TextField);

        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, '');
        await tester.pumpAndSettle();

        expect(
          find.text('Masukkan anggaran mingguan'),
          findsOneWidget,
        );

        final saveButton = tester.widget<FilledButton>(
          find.widgetWithText(
            FilledButton,
            'Simpan anggaran',
          ),
        );

        expect(saveButton.onPressed, isNull);
        expect(updated, isNull);
      },
    );

    testWidgets(
      'budget yang tidak berubah tidak dapat disimpan ulang',
      (tester) async {
        var updateCount = 0;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (_) => updateCount++,
            ),
          ),
        );

        final saveButton = tester.widget<FilledButton>(
          find.widgetWithText(
            FilledButton,
            'Anggaran tersimpan',
          ),
        );

        expect(saveButton.onPressed, isNull);
        expect(updateCount, 0);
      },
    );

    testWidgets(
      'format Rupiah menambahkan pemisah ribuan otomatis',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (_) {},
            ),
          ),
        );

        final budgetField = find.byType(TextField);

        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, '1234567');
        await tester.pumpAndSettle();

        final field = tester.widget<TextField>(
          budgetField,
        );

        expect(field.controller!.text, '1.234.567');
      },
    );

    testWidgets(
      'budget tersimpan di atas satu juta tidak dibatasi',
      (tester) async {
        final highBudgetProfile = _profile.copyWith(
          weeklyBudget: 3500000,
        );

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: highBudgetProfile,
              onUpdateProfile: (_) {},
            ),
          ),
        );

        final field = tester.widget<TextField>(
          find.byType(TextField),
        );

        expect(field.controller!.text, '3.500.000');
        expect(
          find.text('Anggaran tersimpan'),
          findsOneWidget,
        );
      },
    );
  });

  group('Target air harian', () {
    testWidgets(
      'geser slider air mengirim target baru saat dilepas',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final slider = find.byType(Slider);

        // Hanya slider target air yang tersisa.
        expect(slider, findsOneWidget);

        await tester.ensureVisible(slider);
        await tester.pumpAndSettle();

        final rect = tester.getRect(slider);

        await tester.tapAt(
          Offset(
            rect.left + rect.width * 0.75,
            rect.center.dy,
          ),
        );

        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.waterTargetMl, greaterThan(2000));

        expect(
          updated!.waterTargetMl %
              ProfileScreen.waterStepMl,
          0,
        );

        expect(
          updated!.weeklyBudget,
          _profile.weeklyBudget,
        );
      },
    );
  });

  group('Tujuan pola makan', () {
    testWidgets(
      'menambah preferensi tanpa menghapus pilihan lama',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final preference = find.text('Tinggi Protein');

        await tester.ensureVisible(preference);
        await tester.tap(preference);
        await tester.pumpAndSettle();

        expect(updated, isNotNull);

        expect(
          updated!.preferences,
          containsAll(['Hemat', 'Tinggi Protein']),
        );
      },
    );

    testWidgets(
      'menghapus preferensi yang telah dipilih',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final preference = find.text('Hemat');

        await tester.ensureVisible(preference);
        await tester.tap(preference);
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.preferences, isEmpty);
      },
    );
  });

  group('Pengaturan aplikasi', () {
    testWidgets(
      'sakelar mode gelap mengirim darkMode true',
      (tester) async {
        UserProfile? updated;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onUpdateProfile: (p) => updated = p,
            ),
          ),
        );

        final darkModeSwitch = find.byType(Switch);

        await tester.ensureVisible(darkModeSwitch);
        await tester.tap(darkModeSwitch);
        await tester.pumpAndSettle();

        expect(updated, isNotNull);
        expect(updated!.darkMode, isTrue);
      },
    );

    testWidgets(
      'pencapaian memanggil callback yang sesuai',
      (tester) async {
        var openCount = 0;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onOpenAchievements: () => openCount++,
            ),
          ),
        );

        final achievementTile = find.text('Pencapaian');

        await tester.ensureVisible(achievementTile);
        await tester.tap(achievementTile);
        await tester.pumpAndSettle();

        expect(openCount, 1);
      },
    );
  });

  group('Pengelolaan data', () {
    testWidgets(
      'reset data demo meminta konfirmasi lalu memanggil callback',
      (tester) async {
        var resetCount = 0;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onResetData: () => resetCount++,
            ),
          ),
        );

        final resetTile = find.text('Reset data demo');

        await tester.ensureVisible(resetTile);
        await tester.tap(resetTile);
        await tester.pumpAndSettle();

        expect(
          find.text('Reset data demo?'),
          findsOneWidget,
        );

        expect(resetCount, 0);

        await tester.tap(
          find.widgetWithText(
            FilledButton,
            'Reset data',
          ),
        );

        await tester.pumpAndSettle();

        expect(resetCount, 1);
      },
    );

    testWidgets(
      'membatalkan reset tidak memanggil callback',
      (tester) async {
        var resetCount = 0;

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              profile: _profile,
              onResetData: () => resetCount++,
            ),
          ),
        );

        final resetTile = find.text('Reset data demo');

        await tester.ensureVisible(resetTile);
        await tester.tap(resetTile);
        await tester.pumpAndSettle();

        expect(
          find.text('Reset data demo?'),
          findsOneWidget,
        );

        await tester.tap(
          find.widgetWithText(
            TextButton,
            'Batal',
          ),
        );

        await tester.pumpAndSettle();

        expect(resetCount, 0);
        expect(
          find.text('Reset data demo?'),
          findsNothing,
        );
      },
    );
  });
}