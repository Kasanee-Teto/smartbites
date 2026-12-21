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

class _TestScanner extends PhotoScanService {
  const _TestScanner(this.bytes);
  final Uint8List bytes;

  @override
  bool get supported => true;

  @override
  Future<XFile?> takePhoto(ImageSource source) async => XFile.fromData(bytes);

  @override
  Future<List<String>> recognize(XFile photo) async => ['Egg'];
}

void main() {
  test(
    'labels suggest the matching catalog item and beverage nutrition scales',
    () {
      final candidates = ingredientScanCandidates(mockGroceryItems);
      expect(matchScanLabels(candidates, ['Egg']).map((item) => item.name), [
        'Telur Ayam',
      ]);
      expect(matchScanLabels(candidates, ['unrecognized']), isEmpty);
      expect(
        candidates.firstWhere((item) => item.name == 'Bayam').nutrition,
        isNotNull,
      );
      expect(
        matchScanLabels(candidates, ['Fruit']).map((item) => item.name),
        contains('Pisang'),
      );
      final juice = WaterRecord(
        id: 'juice',
        amountMl: 250,
        time: DateTime(2026),
        category: DrinkCategory.juice,
      );
      expect(juice.energyKcal, 112.5);
      expect(juice.sugarGrams, 22.5);
      expect(juice.caffeineMg, 0);
    },
  );

  testWidgets(
    'photo result requires confirmation and suggests an editable expiry',
    (tester) async {
      final bytes = (await rootBundle.load(
        'assets/images/ingredients/telur_ayam.jpg',
      )).buffer.asUint8List();
      ScanResult? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await showModalBottomSheet<ScanResult>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => PhotoScanSheet(
                      candidates: ingredientScanCandidates(mockGroceryItems),
                      title: 'Pindai bahan pantry',
                      confirmLabel: 'Simpan ke pantry',
                      askExpiry: true,
                      service: _TestScanner(bytes),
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
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Simpan ke pantry'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Ambil foto'));
      await tester.pumpAndSettle();
      expect(find.text('Label terdeteksi: Egg'), findsOneWidget);
      await tester.ensureVisible(find.text('Telur Ayam'));
      await tester.tap(find.text('Telur Ayam'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Perkiraan gizi:'), findsOneWidget);
      expect(find.textContaining('Perkiraan kedaluwarsa:'), findsOneWidget);
      final confirmation = find.widgetWithText(
        FilledButton,
        'Simpan ke pantry',
      );
      await tester.ensureVisible(confirmation);
      await tester.tap(confirmation);
      await tester.pumpAndSettle();
      expect(selected?.candidate.name, 'Telur Ayam');
      expect(selected?.candidate.unit, 'butir');
      expect(selected?.quantity, 1);
      expect(selected?.expiry, isNotNull);
    },
  );
}
