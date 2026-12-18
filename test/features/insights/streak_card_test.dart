import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/insights/widgets/streak_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'StreakCard renders correctly across active, zero, broken, and not-logged states',
    (tester) async {
      var tapped = false;

      // 1. Active streak with today logged (HTML standard)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StreakCard(
              streak: 5,
              level: 2,
              nextTarget: 7,
              progress: 5,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 Hari Beruntun'), findsOneWidget);
      expect(find.text('Level 2'), findsOneWidget);
      expect(
        find.text('Pertahankan kebiasaan sehat dan hematmu!'),
        findsOneWidget,
      );
      await tester.tap(find.byType(StreakCard));
      expect(tapped, isTrue);

      // 2. Active streak but not logged today
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StreakCard(
              streak: 5,
              level: 2,
              nextTarget: 7,
              progress: 5,
              isLoggedToday: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Catat satu hal hari ini untuk menjaga streak'),
        findsOneWidget,
      );

      // 3. Zero streak (Fresh start)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StreakCard(streak: 0, level: 1, nextTarget: 3, progress: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mulai Beruntun Pertamamu!'), findsOneWidget);
      expect(find.text('Mulai streak pertamamu hari ini!'), findsOneWidget);

      // 4. Broken streak
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StreakCard(
              streak: 0,
              level: 1,
              nextTarget: 3,
              progress: 0,
              isBroken: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Streak-mu istirahat dulu. Yuk mulai lagi!'),
        findsOneWidget,
      );
    },
  );

  testWidgets('FR-40: StreakCard displays grace period status when active', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: StreakCard(
            streak: 4,
            level: 2,
            nextTarget: 7,
            progress: 4,
            isLoggedToday: false,
            isGracePeriodActive: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Freeze aktif'), findsOneWidget);
    expect(
      find.text('Masa tenggang 1 hari aktif. Catat hari ini ya!'),
      findsOneWidget,
    );
  });
}
