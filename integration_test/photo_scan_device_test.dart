import 'dart:io';

import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/scanning/models/scan_candidate.dart';
import 'package:budget_bites/features/scanning/services/photo_scan_service.dart';
import 'package:budget_bites/features/scanning/widgets/photo_scan_sheet.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/data/scan_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';

class _FixtureScanner extends PhotoScanService {
  const _FixtureScanner(this.path);

  final String path;

  @override
  Future<XFile?> takePhoto(ImageSource source) async => XFile(path);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native scanner recognizes ingredient, meal and drink photos', (
    tester,
  ) async {
    const service = PhotoScanService();
    expect(service.supported, isTrue);
    final cases = [
      (
        asset: 'assets/images/ingredients/pisang.jpg',
        expected: 'Pisang',
        candidates: ingredientScanCandidates(mockGroceryItems),
      ),
      (
        asset: 'assets/scan_test/banana.jpg',
        expected: 'Pisang',
        candidates: ingredientScanCandidates(mockGroceryItems),
      ),
      (
        asset: 'assets/images/meals/meal_soto_ayam.jpg',
        expected: 'Soto Ayam Bening',
        candidates: mealScanCandidates(mockMeals),
      ),
      (
        asset: 'assets/images/meals/meal_pepes_tahu.jpg',
        expected: 'Pepes Tahu Kemangi',
        candidates: mealScanCandidates(mockMeals),
      ),
      (
        asset: 'assets/scan_test/soto.jpg',
        expected: 'Soto Ayam',
        candidates: mealScanCandidates(mockMeals),
      ),
      (
        asset: 'assets/scan_test/coffee.jpg',
        expected: 'Kopi',
        candidates: drinkScanCandidates(),
      ),
      for (final category in DrinkCategory.values)
        (
          asset: 'assets/images/drinks/${category.name}.jpg',
          expected: category.label,
          candidates: drinkScanCandidates(),
        ),
    ];
    final results = await tester.runAsync(() async {
      final directory = await Directory.systemTemp.createTemp(
        'smartbites_scan_',
      );
      try {
        final scanned =
            <
              ({
                String expected,
                List<String> labels,
                List<ScanCandidate> matches,
              })
            >[];
        for (final entry in cases) {
          final data = await rootBundle.load(entry.asset);
          final photo =
              await File(
                '${directory.path}/${entry.asset.split('/').last}',
              ).writeAsBytes(
                data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
              );
          final labels = await service.recognize(XFile(photo.path));
          final matches = await service.suggest(
            XFile(photo.path),
            entry.candidates,
            labels,
          );
          debugPrint(
            'SCAN ${entry.expected}: $labels; candidates=${matches.take(12).map((item) => item.name).join(', ')}',
          );
          scanned.add((
            expected: entry.expected,
            labels: labels,
            matches: matches,
          ));
        }
        return scanned;
      } finally {
        await directory.delete(recursive: true);
      }
    });
    expect(results, isNotNull);
    for (final result in results!) {
      expect(result.labels, isNotEmpty, reason: result.expected);
      final matches = result.matches
          .take(3)
          .where(
            (item) =>
                item.name == result.expected ||
                (result.expected == 'Soto Ayam' &&
                    item.name.startsWith('Soto Ayam')),
          );
      expect(
        matches,
        isNotEmpty,
        reason: 'Native suggestions for ${result.expected}: ${result.labels}',
      );
      final match = matches.first;
      expect(match.nutrition, isNotNull, reason: result.expected);
      expect(match.nutrition!.describe(match.quantity), contains('kkal'));
      if (match.unit != 'ml' ||
          !['Air putih', 'Wine', 'Alkohol'].contains(match.name)) {
        expect(match.expiryDays, isPositive, reason: result.expected);
      } else {
        expect(match.expiryDays, isNull);
      }
    }
  });

  testWidgets(
    'real scan suggestions display nutrition and dates before confirmation',
    (tester) async {
      final directory = await Directory.systemTemp.createTemp(
        'smartbites_scan_ui_',
      );
      try {
        final data = await rootBundle.load('assets/scan_test/banana.jpg');
        final file = await File('${directory.path}/banana.jpg').writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        ScanResult? confirmed;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    confirmed = await showModalBottomSheet<ScanResult>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => PhotoScanSheet(
                        candidates: ingredientScanCandidates(mockGroceryItems),
                        title: 'Pindai bahan pantry',
                        confirmLabel: 'Simpan ke pantry',
                        askExpiry: true,
                        service: _FixtureScanner(file.path),
                      ),
                    );
                  },
                  child: const Text('Pindai'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Pindai'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih foto'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Pisang'));
        await tester.tap(find.text('Pisang'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Perkiraan gizi:'), findsOneWidget);
        expect(find.textContaining('105.0 kkal'), findsOneWidget);
        expect(find.textContaining('Perkiraan kadaluarsa:'), findsOneWidget);
        final save = find.widgetWithText(FilledButton, 'Simpan ke pantry');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(confirmed?.candidate.name, 'Pisang');
        expect(confirmed?.quantity, 1);
        expect(confirmed?.expiry, isNotNull);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );
}
