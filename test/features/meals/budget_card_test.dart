import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'BudgetCard renders in standard mode, compact mode, and handles budget <= 0',
    (tester) async {
      // 1. Standard mode (spent: 235000, budget: 300000)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: BudgetCard(spent: 235000, budget: 300000)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Budget makan minggu ini'), findsOneWidget);
      expect(find.text('Rp 235.000'), findsOneWidget);
      expect(find.text('/ Rp 300.000'), findsOneWidget);
      expect(find.text('78%'), findsOneWidget);
      expect(find.text('Hemat'), findsOneWidget);
      expect(find.textContaining('Rp 65.000'), findsOneWidget);

      // 2. Compact mode (Perencana Makan)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: BudgetCard(spent: 235000, budget: 300000, compact: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total Rencana Mingguan'), findsOneWidget);
      expect(find.text('Terpakai 78%'), findsOneWidget);
      expect(find.text('Hemat (Di Bawah Target)'), findsOneWidget);

      // 3. Budget <= 0 (Unset budget)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: BudgetCard(spent: 50000, budget: 0)),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Atur budget di Profil untuk memantau pengeluaran.'),
        findsOneWidget,
      );
      expect(find.text('Atur di Profil'), findsOneWidget);

      // 4. External spend caption and remainingDays <= 0
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: BudgetCard(
              spent: 250000,
              budget: 300000,
              remainingDays: 0,
              externalSpend: 15000,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hari terakhir minggu ini'), findsOneWidget);
      expect(
        find.textContaining('Termasuk jajan / makan di luar: Rp 15.000'),
        findsOneWidget,
      );
      expect(find.textContaining('Termasuk belanja bahan:'), findsNothing);

      // 5. Grocery spend caption matches included actual spend
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: BudgetCard(
              spent: 250000,
              budget: 300000,
              grocerySpend: 41500,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp 250.000'), findsOneWidget);
      expect(find.textContaining('Rp 50.000'), findsOneWidget);
      expect(find.text('Termasuk belanja bahan: Rp 41.500'), findsOneWidget);
    },
  );
}
