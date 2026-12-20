import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/insights/widgets/streak_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'StreakCard uses one Material flame icon, zero emojis, and renders all states',
    (tester) async {
      var tapped = false;

      // 1. Active streak with today logged
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StreakCard(
              streak: 5,
              level: 2,
              nextTarget: 7,
              progress: 5,
              freezeAvailable: true,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 Hari Beruntun'), findsOneWidget);
      expect(find.textContaining('🔥'), findsNothing);
      expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
      expect(find.text('Level 2'), findsOneWidget);
      expect(find.text('1x Jeda aman'), findsOneWidget);
      expect(
        find.text('Pertahankan kebiasaan sehat dan hematmu!'),
        findsOneWidget,
      );
      await tester.tap(find.byType(StreakCard));
      expect(tapped, isTrue);

      // 2. Freeze active & not logged today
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
              freezeActive: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Jeda aman aktif'), findsOneWidget);
      expect(
        find.text('Jeda aman aktif. Catat 1 aktivitas hari ini agar lanjut!'),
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
}
