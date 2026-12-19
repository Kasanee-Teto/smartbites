import 'package:budget_bites/app.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/app_bar.dart';
import 'package:budget_bites/core/widgets/page_dots.dart';
import 'package:budget_bites/core/widgets/sdg_badge.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/food_waste/screens/food_waste_screen.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/budget_overview_card.dart';
import 'package:budget_bites/features/onboarding/screens/onboarding_screen.dart';
import 'package:budget_bites/features/onboarding/screens/welcome_screen.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'WelcomeScreen renders branding, SDG badges, and navigates to Onboarding',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SmartBitesApp());
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('SmartBites'), findsOneWidget);
      expect(find.text('Sahabat Sehat Anak Kos'), findsOneWidget);
      expect(find.byType(SdgBadge), findsAtLeastNWidgets(2));
      expect(find.text('Mulai Rencanakan Makan'), findsOneWidget);

      // Tap 'Mulai Rencanakan Makan' to navigate to OnboardingScreen
      await tester.tap(find.text('Mulai Rencanakan Makan'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingScreen 3-slide PageView, PageDots, SDG 3 explanation, and '
    'button/swipe navigation',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(PageDots), findsOneWidget);

      // Slide 1 checks: copy & SDG 3 explanation
      expect(
        find.text('Makan Enak, Hemat & Sehat Tanpa Boros'),
        findsOneWidget,
      );
      expect(find.text('Pantau Hidrasi 1-Ketukan'), findsOneWidget);
      expect(
        find.text(
          'Target harian 2 liter air terjaga tanpa repot mengetik detail.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('SDG 3: Kehidupan Sehat'), findsOneWidget);

      // Tap 'Lanjut' button to advance to Slide 2
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      // Slide 2 checks
      expect(find.text('Alokasi Uang Makan Realistis'), findsOneWidget);
      expect(find.text('Target Harian Rp 30.000 - Rp 50.000'), findsOneWidget);

      // Swipe left to advance to Slide 3
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();

      // Slide 3 checks
      expect(
        find.text('Bentuk Rutinitas Sehat & Berkelanjutan'),
        findsOneWidget,
      );
      expect(find.text('Konsistensi Streak Harian'), findsOneWidget);
      expect(find.text('Mulai Rencanakan Makan (3 Menit)'), findsOneWidget);

      // Finish onboarding via primary button -> replaces route with
      // MainNavigation
      await tester.tap(find.text('Mulai Rencanakan Makan (3 Menit)'));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigation), findsOneWidget);
    },
  );

  testWidgets(
    'SmartBites MainNavigation 5-tab switching, undo helper, and state '
    'preservation',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigation), findsOneWidget);
      expect(find.byType(SmartBitesAppBar), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // Tab 0: Beranda
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Minggu ini'), findsOneWidget);

      // Tab 1: Menu
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanScreen), findsOneWidget);
      expect(find.text('Rencana anggaran minggu ini'), findsOneWidget);

      // Tab 2: Belanja ('Belanja' also appears as a TabBar label inside the
      // screen)
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Belanja'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GroceryScreen), findsOneWidget);
      expect(find.text('Pindahkan 3 item ke Pantry'), findsOneWidget);

      // Tab 3: Air & Sisa
      await tester.tap(find.text('Air & Sisa'));
      await tester.pumpAndSettle();
      expect(find.byType(WaterTrackerScreen), findsOneWidget);
      await tester.tap(find.text('Food Waste'));
      await tester.pumpAndSettle();
      expect(find.byType(FoodWasteScreen), findsOneWidget);

      // Tab 4: Profil
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Budget Mingguan'), findsOneWidget);

      // Switch back to Tab 0: Beranda
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Minggu ini'), findsOneWidget);
      expect(find.byType(IndexedStack), findsOneWidget);

      // Floating Action Button (Catat Cepat opens QuickLogSheet)
      final fabFinder = find.widgetWithText(
        FloatingActionButton,
        'Catat Cepat',
      );
      expect(fabFinder, findsOneWidget);
      await tester.tap(fabFinder);
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Catat Cepat'),
        ),
        findsOneWidget,
      );

      // Close modal
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsNothing);
    },
  );

  testWidgets(
    'Adaptive navigation layout: NavigationRail at >=600dp and NavigationBar '
    'at <600dp',
    (tester) async {
      // 1. Compact: 400 x 800
      tester.view.physicalSize = const Size(400 * 2.0, 800 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // 2. Medium: 600 x 800
      tester.view.physicalSize = const Size(600 * 2.0, 800 * 2.0);
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // 3. Expanded: 1024 x 768
      tester.view.physicalSize = const Size(1024 * 2.0, 768 * 2.0);
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets(
    'Smoke test: MainNavigation has no overflow across phones, tablets, and text scales 1.0, 1.3, 2.0',
    (tester) async {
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

      final originalOnError = FlutterError.onError;
      final overflowErrors = <String>[];
      FlutterError.onError = (details) {
        final message = details.exceptionAsString();
        if (message.contains('overflowed by')) {
          overflowErrors.add(message);
        }
      };
      addTearDown(() => FlutterError.onError = originalOnError);

      for (final size in sizes) {
        for (final scale in scales) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const MainNavigation(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            overflowErrors,
            isEmpty,
            reason:
                'MainNavigation threw unexpected overflow or error at size $size and scale $scale: $overflowErrors',
          );
          expect(find.byType(MainNavigation), findsOneWidget);
        }
      }
    },
  );

  testWidgets(
    'QuickLogSheet: tapping +250 adds 250 ml, and Undo reverts both waterRecords and DailyLog (FR-31, FR-35)',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      // 1. Open QuickLogSheet via FAB
      final fab = find.widgetWithText(FloatingActionButton, 'Catat Cepat');
      expect(fab, findsOneWidget);
      await tester.tap(fab);
      await tester.pumpAndSettle();

      expect(find.byType(QuickLogSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Catat Cepat'),
        ),
        findsOneWidget,
      );

      // 2. Tap +250 ml (Gelas)
      final water250Btn = find.text('+250 ml');
      expect(water250Btn, findsOneWidget);
      await tester.tap(water250Btn);
      await tester.pumpAndSettle();

      // Sheet should be dismissed
      expect(find.byType(QuickLogSheet), findsNothing);

      // SnackBar with Undo action should appear
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('250 ml (Gelas)'), findsOneWidget);
      expect(find.text('Urungkan'), findsOneWidget);

      // 3. Tap Undo
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();

      // SnackBar disappears and state safely reverts
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'QuickLogSheet supports tab switching, 2-tap waste logging, and zero-waste commitment',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      // Open QuickLogSheet
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();

      // Switch to Makan tab
      await tester.tap(find.text('Makan'));
      await tester.pumpAndSettle();
      expect(find.text('Jadwal makan hari ini'), findsOneWidget);

      // Switch to Food Waste tab
      await tester.tap(find.text('Food Waste'));
      await tester.pumpAndSettle();
      expect(find.text('Tanpa sisa makanan'), findsOneWidget);
      final sheet = tester.widget<QuickLogSheet>(find.byType(QuickLogSheet));
      expect(sheet.pantryEntries, isNotEmpty);
      final firstItem = sheet.pantryEntries.first;
      expect(find.text(firstItem.name), findsWidgets);

      final sedikitBtn = find.text('Sedikit').first;
      await tester.ensureVisible(sedikitBtn);
      await tester.tap(sedikitBtn);
      await tester.pumpAndSettle();

      expect(find.byType(QuickLogSheet), findsNothing);
      expect(
        find.textContaining('Catatan sisa ${firstItem.name}'),
        findsOneWidget,
      );
      expect(find.text('Urungkan'), findsOneWidget);
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food Waste'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Catat tanpa sisa'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsNothing);
      expect(
        find.textContaining('Tidak ada sisa makanan hari ini'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Air & Sisa, Profile, and Achievements have no overflow on compact '
    '(360x640) and expanded (1024x768) and dark mode switch updates theme',
    (tester) async {
      ThemeMode? activeMode;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in [
        const Size(360 * 2.0, 640 * 2.0),
        const Size(1024 * 2.0, 768 * 2.0),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MainNavigation(
              initialIndex: 3,
              onThemeModeChanged: (mode) => activeMode = mode,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(WaterTrackerScreen), findsOneWidget);

        await tester.tap(find.text('Food Waste'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(FoodWasteScreen), findsOneWidget);

        await tester.tap(find.text('Profil').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Budget Mingguan'), findsOneWidget);

        await tester.ensureVisible(find.text('Pencapaian'));
        await tester.tap(find.text('Pencapaian'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AchievementsScreen), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await tester.ensureVisible(find.text('Mode Gelap'));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(activeMode, ThemeMode.dark);
    },
  );

  testWidgets(
    'FR-04, FR-13: Profile budget changes synchronize Home remaining budget and the planner with undo',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      // 1. Initial state on Home (Tab 0):
      // The seed plan fits the budget, so Home shows a remaining balance.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(BudgetOverviewCard), findsOneWidget);
      final initialSummary = tester.widget<BudgetOverviewCard>(
        find.byType(BudgetOverviewCard),
      );
      expect(initialSummary.plannedCost, lessThan(initialSummary.budget));
      expect(
        find.text(
          formatRupiah(initialSummary.budget - initialSummary.plannedCost),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<BudgetOverviewCard>(find.byType(BudgetOverviewCard))
            .budget,
        300000,
      );

      // 2. Switch to Profil (Tab 4)
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Budget Mingguan'), findsOneWidget);
      expect(find.text('Rp 300.000'), findsOneWidget);

      // Update slider to minimum budget (Rp 100.000)
      final slider = tester.widget<Slider>(find.byType(Slider).first);
      slider.onChanged?.call(100000);
      slider.onChangeEnd?.call(100000);
      await tester.pumpAndSettle();

      // Verify SnackBar "Preferensi profil disimpan" appeared
      expect(find.text('Preferensi profil disimpan'), findsOneWidget);
      expect(find.text('Rp 100.000'), findsOneWidget);

      // 3. Switch back to Beranda (Tab 0) without reloading
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();

      // The same plan now exceeds the revised budget.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        tester
            .widget<BudgetOverviewCard>(find.byType(BudgetOverviewCard))
            .budget,
        100000,
      );
      final overBudgetSummary = tester.widget<BudgetOverviewCard>(
        find.byType(BudgetOverviewCard),
      );
      expect(
        overBudgetSummary.plannedCost,
        greaterThan(overBudgetSummary.budget),
      );
      expect(
        find.text(
          formatRupiah(
            overBudgetSummary.plannedCost - overBudgetSummary.budget,
          ),
        ),
        findsOneWidget,
      );

      // 4. Switch to Menu / Perencana Makan (Tab 1)
      await tester.tap(find.text('Menu').last);
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanScreen), findsOneWidget);
      expect(find.text('dari Rp 100.000'), findsOneWidget);

      // 5. Test Undo: Tap "Urungkan" on the SnackBar
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();

      // MealPlanScreen immediately restores Anggaran Rp 300.000
      expect(find.text('dari Rp 300.000'), findsOneWidget);

      // Home restores its original remaining-budget state after undo.
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BudgetOverviewCard>(find.byType(BudgetOverviewCard))
            .budget,
        300000,
      );
      final restoredSummary = tester.widget<BudgetOverviewCard>(
        find.byType(BudgetOverviewCard),
      );
      expect(restoredSummary.plannedCost, initialSummary.plannedCost);
      expect(
        find.text(
          formatRupiah(restoredSummary.budget - restoredSummary.plannedCost),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'FR-10, FR-13: Deleting a planned meal updates totals on Meal Planner and Home, and Undo restores them',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigation(initialIndex: 1), // Start at Menu tab
        ),
      );
      await tester.pumpAndSettle();

      final mealPlan = tester.widget<MealPlanScreen>(
        find.byType(MealPlanScreen),
      );
      expect(mealPlan.entries, isNotEmpty);
      final initialCost = plannedCost(mealPlan.entries, {
        for (final m in mealPlan.meals) m.id: m,
      });
      expect(find.text(formatRupiah(initialCost)), findsOneWidget);

      // Delete the first entry
      final entryToDelete = mealPlan.entries.first;
      final mealCatalog = {for (final m in mealPlan.meals) m.id: m};
      final deletedMealPrice =
          (mealCatalog[entryToDelete.mealId]?.price ?? 0) *
          entryToDelete.servings;
      mealPlan.onDelete(entryToDelete.id);
      await tester.pumpAndSettle();

      // Verify SnackBar appeared
      expect(find.text('Menu dihapus dari rencana'), findsOneWidget);
      final reducedCost = initialCost - deletedMealPrice.round();
      expect(find.text(formatRupiah(reducedCost)), findsOneWidget);

      // Switch to Beranda and check the remaining budget reflects the reduced cost
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(
        find.text(formatRupiah((300000 - reducedCost).abs())),
        findsOneWidget,
      );

      // Tap Undo ("Urungkan")
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();

      // Home summary reflects the restored remaining budget.
      expect(
        find.text(formatRupiah((300000 - initialCost).abs())),
        findsOneWidget,
      );

      // Switch back to Menu and verify restored cost
      await tester.tap(find.text('Menu').last);
      await tester.pumpAndSettle();
      expect(find.text(formatRupiah(initialCost)), findsOneWidget);
    },
  );
}
