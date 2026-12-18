import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/hydration/widgets/water_progress_card.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:budget_bites/features/meals/widgets/meal_card.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomeScreen renders all 6 sections and handles water quick log, checkboxes, '
      'and zero-waste commitment', (tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var loggedWater = 0;
    var toggledSlot = -1;
    var toggledValue = false;
    var zeroWasteTapped = false;
    var insightTapped = false;
    var mealPlanTapped = false;
    var streakTapped = false;

    const testProfile = UserProfile(
      weeklyBudget: 300000,
      waterTargetMl: 2000,
      allergies: ['Kacang'],
      preferences: ['Murah'],
    );

    final meals = [mockCookMeals[0], mockCookMeals[1]];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HomeScreen(
          profile: testProfile,
          todayMeals: meals,
          todayEaten: const [true, false],
          currentSpent: 235000,
          todayWaterMl: 750,
          streakDays: 5,
          onQuickWaterAdd: (amount) => loggedWater += amount,
          onToggleMealEaten: (slot, val) {
            toggledSlot = slot;
            toggledValue = val;
          },
          onNoWaste: () => zeroWasteTapped = true,
          onOpenInsight: () => insightTapped = true,
          onOpenMealPlan: () => mealPlanTapped = true,
          onOpenStreak: () => streakTapped = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Header greeting
    expect(find.text('Halo, Rani! 👋'), findsOneWidget);
    expect(find.text('20 thn • Mahasiswa Kost Aktif'), findsOneWidget);
    expect(find.textContaining('Pilihan Bijak Hari Ini'), findsOneWidget);

    // Tap insight button
    await tester.tap(find.byIcon(Icons.tips_and_updates_outlined));
    expect(insightTapped, isTrue);

    // 2. BudgetCard
    expect(find.byType(BudgetCard), findsOneWidget);

    // 3. Streak Card
    expect(find.text('5 Hari Beruntun 🔥'), findsOneWidget);
    expect(find.text('Level 2'), findsOneWidget);
    await tester.tap(find.text('5 Hari Beruntun 🔥'));
    expect(streakTapped, isTrue);

    // 4. Water Card & Quick-log buttons
    expect(find.byType(WaterProgressCard), findsOneWidget);
    expect(find.text('Air Hari Ini'), findsOneWidget);
    expect(find.text('+150 ml'), findsOneWidget);
    expect(find.text('+250 ml'), findsOneWidget);
    expect(find.text('+500 ml'), findsOneWidget);

    await tester.tap(find.text('+250 ml'));
    expect(loggedWater, 250);

    // 5. Today's Menu & Allergy warning
    expect(find.text('Menu Hari Ini'), findsOneWidget);
    // Tap 'Lihat Rencana' while in view
    await tester.tap(find.text('Lihat Rencana'));
    expect(mealPlanTapped, isTrue);

    expect(find.byType(MealCard), findsNWidgets(2));
    expect(find.text(meals[0].name), findsOneWidget);
    expect(find.text(meals[1].name), findsOneWidget);

    // Meal 2 contains 'Kacang' and user profile has 'Kacang'
    if (meals[1].allergens.any((a) => a.toLowerCase().contains('kacang'))) {
      expect(
        find.textContaining('Mengandung alergen profil Anda'),
        findsOneWidget,
      );
    }

    // Checkbox toggling
    final checkboxes = find.byType(Checkbox);
    expect(checkboxes, findsNWidgets(2));
    await tester.scrollUntilVisible(
      checkboxes.at(1),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(checkboxes.at(1));
    await tester.pumpAndSettle();
    expect(toggledSlot, 1);
    expect(toggledValue, isTrue);

    // 6. Zero Waste Commitment Card
    await tester.scrollUntilVisible(
      find.text('Pahlawan Bebas Sampah'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pahlawan Bebas Sampah'), findsOneWidget);
    await tester.tap(find.text('Habis Semua! 🌟'));
    expect(zeroWasteTapped, isTrue);
  });

  testWidgets(
    'HomeScreen renders empty state when todayMeals is empty and allows planning',
    (tester) async {
      var planCalled = false;
      const testProfile = UserProfile(
        weeklyBudget: 300000,
        waterTargetMl: 2000,
        allergies: [],
        preferences: [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            profile: testProfile,
            onOpenMealPlan: () => planCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada menu hari ini'), findsOneWidget);
      expect(
        find.text('Mulai rencanakan menu mingguan hematmu sekarang!'),
        findsOneWidget,
      );
      expect(find.text('Rencanakan Menu'), findsOneWidget);

      await tester.tap(find.text('Rencanakan Menu'));
      expect(planCalled, isTrue);
    },
  );

  testWidgets(
    'Smoke test: HomeScreen has no overflow across phones, tablets, and text scales 1.0, 1.3, 2.0',
    (tester) async {
      const testProfile = UserProfile(
        weeklyBudget: 300000,
        waterTargetMl: 2000,
        allergies: ['Kacang'],
        preferences: ['Murah'],
      );

      const sizes = [
        Size(360, 640),
        Size(411, 891),
        Size(600, 960),
        Size(768, 1024),
        Size(1024, 768),
        Size(1280, 800),
      ];
      const scales = [1.0, 1.3, 2.0];

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      for (final size in sizes) {
        for (final scale in scales) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: HomeScreen(
                  profile: testProfile,
                  todayMeals: [mockCookMeals[0], mockCookMeals[1]],
                  todayEaten: const [true, false],
                  currentSpent: 235000,
                  todayWaterMl: 750,
                  streakDays: 5,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'HomeScreen threw overflow or error at size $size and scale $scale',
          );
          expect(find.byType(HomeScreen), findsOneWidget);
        }
      }
    },
  );
}
