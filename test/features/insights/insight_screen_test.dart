// Owner: Gilbert | Tests: InsightScreen (FR-07) & GroceryScreen (FR-14..FR-17)

import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InsightScreen Widget tests (FR-07)', () {
    testWidgets(
      'renders budget overview, 7-day bar chart, categories, and hemat status',
      (tester) async {
        var backCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            home: InsightScreen(
              currentSpent: 140000,
              onBack: () => backCalled = true,
            ),
          ),
        );

        expect(find.text('Insight Mingguan'), findsOneWidget);
        expect(find.text('Ringkasan Anggaran Mingguan'), findsOneWidget);
        expect(find.text('Hemat'), findsOneWidget);
        expect(find.text('Sisa Anggaran'), findsOneWidget);
        expect(find.text('Rp 160.000'), findsOneWidget);
        expect(find.text('Grafik Pengeluaran 7 Hari'), findsOneWidget);

        // Verify all 7 bar chart columns exist
        for (var i = 0; i < 7; i++) {
          expect(find.byKey(Key('insight_bar_$i')), findsOneWidget);
        }

        // Scroll to inspect lower cards on compact screen
        await tester.scrollUntilVisible(
          find.text('Alokasi Kategori Belanja'),
          200,
        );
        expect(find.text('Alokasi Kategori Belanja'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Tips Hemat & Anti-Mubazir'),
          200,
        );
        expect(find.text('Tips Hemat & Anti-Mubazir'), findsOneWidget);

        // Back button triggers callback
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pump();
        expect(backCalled, isTrue);
      },
    );

    testWidgets(
      'handles over-budget, zero budget, and expanded tablet layout cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1024 * 2.0, 768 * 2.0);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: MaterialApp(home: InsightScreen(currentSpent: 370000)),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Perlu Hemat'), findsOneWidget);
        expect(find.text('Selisih Lebih'), findsOneWidget);
        expect(find.text('Rp 70.000'), findsOneWidget);

        // Zero budget & negative input resilience (NFR robustness)
        await tester.pumpWidget(
          const MaterialApp(
            home: InsightScreen(currentSpent: -5000, weeklyBudget: 0),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Belum diatur'), findsOneWidget);
      },
    );
  });
}
