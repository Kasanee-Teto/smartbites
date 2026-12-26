import 'package:budget_bites/app.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/app_bar.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/auth/screens/login_screen.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:budget_bites/navigation/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'SmartBitesApp launches on LoginScreen, demo sign-in opens MainNavigation, and Logout returns to LoginScreen',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SmartBitesApp());
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.ensureVisible(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.tap(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigation), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);

      // Navigate to Profil tab and logout via AppBar icon
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'MainNavigation uses 4 tabs (Beranda, Menu, Belanja, Profil) and state preservation',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SmartBitesAppBar), findsNothing);
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 4);
      expect(find.byType(NavigationRail), findsNothing);

      // Tab 0: Beranda
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Menu Hari Ini'), findsOneWidget);

      // Tab 1: Menu
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanScreen), findsOneWidget);
      expect(find.text('Rencana anggaran minggu ini'), findsOneWidget);

      // Tab 2: Belanja
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Belanja'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GroceryScreen), findsOneWidget);

      // Tab 3: Profil
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Budget mingguan'), findsOneWidget);

      // Switch back to Beranda
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(IndexedStack), findsOneWidget);
    },
  );

  testWidgets(
    'Adaptive navigation layout: NavigationRail at >=600dp and NavigationBar at <600dp',
    (tester) async {
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      tester.view.physicalSize = const Size(400 * 2.0, 800 * 2.0);
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      tester.view.physicalSize = const Size(600 * 2.0, 800 * 2.0);
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .destinations
            .length,
        4,
      );

      tester.view.physicalSize = const Size(1024 * 2.0, 768 * 2.0);
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );

  testWidgets(
    'Smoke test: MainNavigation has no overflow at 360/600/840/1024 and text scales 1.0, 1.3, 2.0',
    (tester) async {
      const sizes = [
        Size(360, 640),
        Size(600, 960),
        Size(840, 1024),
        Size(1024, 768),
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
      try {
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
            expect(find.byType(MainNavigation), findsOneWidget);
          }
        }
      } finally {
        FlutterError.onError = originalOnError;
      }
      expect(
        overflowErrors,
        isEmpty,
        reason: 'MainNavigation overflow errors: $overflowErrors',
      );
    },
  );

  testWidgets(
    'All four navigation destinations fit phone, tablet and laptop layouts',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const sizes = [Size(360, 640), Size(768, 1024), Size(1366, 768)];
      for (final size in sizes) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const MainNavigation(),
          ),
        );
        await tester.pumpAndSettle();
        final navigation = find.byType(
          size.width < 600 ? NavigationBar : NavigationRail,
        );
        for (final tab in ['Beranda', 'Menu', 'Belanja', 'Profil']) {
          await tester.tap(
            find.descendant(of: navigation, matching: find.text(tab)).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$tab at $size');
        }
      }
    },
  );

  testWidgets(
    'QuickLogSheet exposes strictly 2 actions (Jajan / Makan di Luar & Sisa Makanan) with Undo',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      final initialBudget = tester.widget<BudgetCard>(find.byType(BudgetCard));
      final initialSpent = initialBudget.spent;

      // Open QuickLogSheet via FAB
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsOneWidget);

      // Verify duplicate Water and planned Meal tabs were removed
      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Minum'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Makan'),
        ),
        findsNothing,
      );
      expect(find.text('Jajan / Makan di Luar'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Sisa Makanan'),
        ),
        findsOneWidget,
      );

      // Custom-first free-text external meal logging increases weekly spend
      await tester.enterText(
        find.widgetWithText(TextField, 'Nama makanan / jajan'),
        'Nasi Padang',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Biaya'), '18000');
      await tester.ensureVisible(find.text('Catat Pengeluaran'));
      await tester.tap(find.text('Catat Pengeluaran'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsNothing);
      expect(
        find.text('Jajan Nasi Padang (Rp 18.000) dicatat'),
        findsOneWidget,
      );
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        initialSpent + 18000,
      );

      // Undo reverts weekly spend
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        initialSpent,
      );

      // Suggestion chip prefills (does NOT auto-submit) and Undo SnackBar auto-dismisses
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      final presetChip = find.text('Kopi / Es Teh · Rp 10.000');
      await tester.ensureVisible(presetChip);
      await tester.tap(presetChip);
      await tester.pumpAndSettle();
      expect(find.byType(QuickLogSheet), findsOneWidget);
      await tester.ensureVisible(find.text('Catat Pengeluaran'));
      await tester.tap(find.text('Catat Pengeluaran'));
      await tester.pumpAndSettle();
      expect(
        find.text('Jajan Kopi / Es Teh (Rp 10.000) dicatat'),
        findsOneWidget,
      );
      expect(find.text('Urungkan'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Urungkan'), findsNothing);
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        initialSpent + 10000,
      );

      // Mark zero-waste first, then log structured waste (Jumlah + Satuan + Rp) -> clears noWasteMarked
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Sisa Makanan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tanpa sisa makanan'), findsOneWidget);
      await tester.tap(find.byTooltip('Catat tanpa sisa'));
      await tester.pumpAndSettle();
      expect(
        find.text('Hari ini dicatat tanpa sisa makanan. Streak tetap terjaga.'),
        findsOneWidget,
      );
      expect(
        tester.widget<HomeScreen>(find.byType(HomeScreen)).noWasteMarkedToday,
        isTrue,
      );

      // Re-open -> log metric waste (150 g, Rp 4.000)
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Sisa Makanan'),
        ),
      );
      await tester.pumpAndSettle();
      final manualToggle = find.text('Catat makanan di luar pantry');
      await tester.ensureVisible(manualToggle);
      await tester.tap(manualToggle);
      await tester.pumpAndSettle();
      final nameField = find.widgetWithText(TextField, 'Nama makanan / bahan');
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Nasi Putih');
      final qtyField = find.widgetWithText(TextField, 'Jumlah');
      await tester.ensureVisible(qtyField);
      await tester.enterText(qtyField, '150');
      final unitDropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(unitDropdown);
      await tester.tap(unitDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('g').last);
      await tester.pumpAndSettle();
      final lossField = find.widgetWithText(
        TextField,
        'Estimasi kerugian (opsional)',
      );
      await tester.ensureVisible(lossField);
      await tester.enterText(lossField, '4000');
      final submitWaste = find.text('Catat Sisa Makanan');
      await tester.ensureVisible(submitWaste);
      await tester.tap(submitWaste);
      await tester.pumpAndSettle();
      expect(
        find.text('Catatan sisa Nasi Putih (150 g) tersimpan (Rp 4.000)'),
        findsOneWidget,
      );
      expect(
        tester.widget<HomeScreen>(find.byType(HomeScreen)).todayWasteCount,
        1,
      );
      expect(
        tester.widget<HomeScreen>(find.byType(HomeScreen)).noWasteMarkedToday,
        isFalse,
      );

      // Re-open -> zero-waste button is disabled when waste exists today
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(QuickLogSheet),
          matching: find.text('Sisa Makanan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Hari ini sudah ada catatan sisa makanan.'),
        findsOneWidget,
      );
      final noWasteButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Catat tanpa sisa'),
          matching: find.byType(IconButton),
        ),
      );
      expect(noWasteButton.onPressed, isNull);
    },
  );

  testWidgets(
    'Profile, Achievements, and dark mode switch update theme cleanly',
    (tester) async {
      ThemeMode? activeMode;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      tester.view.physicalSize = const Size(360 * 2.0, 640 * 2.0);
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
      expect(find.byType(ProfileScreen), findsOneWidget);

      await tester.ensureVisible(find.text('Pencapaian'));
      await tester.tap(find.text('Pencapaian'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AchievementsScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mode gelap'));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(activeMode, ThemeMode.dark);
    },
  );

  testWidgets(
    'FR-04, FR-13: Profile budget changes synchronize Home BudgetCard and planner with undo',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      final initialCard = tester.widget<BudgetCard>(find.byType(BudgetCard));
      expect(initialCard.budget, 300000);
      expect(initialCard.spent, lessThan(initialCard.budget));

      // Switch to Profil (Tab 3)
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      final budgetField = find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(budgetField);
      await tester.enterText(budgetField, '100000');
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Simpan anggaran');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      // Switch back to Beranda
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(tester.widget<BudgetCard>(find.byType(BudgetCard)).budget, 100000);
      expect(
        find.textContaining('Sisa uang makan: Rp 100.000', findRichText: true),
        findsOneWidget,
      );

      // Switch to Menu
      await tester.tap(find.text('Menu').last);
      await tester.pumpAndSettle();
      expect(find.text('dari Rp 100.000'), findsOneWidget);

      // Switch to Belanja -> reflects updated weeklyBudget & available balance
      await tester.tap(find.text('Belanja').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<GroceryScreen>(find.byType(GroceryScreen)).weeklyBudget,
        100000,
      );
      expect(find.text('Rp 100.000'), findsOneWidget);

      // Undo restores Rp 300.000
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GroceryScreen>(find.byType(GroceryScreen)).weeklyBudget,
        300000,
      );
      expect(find.text('Rp 300.000'), findsOneWidget);

      await tester.tap(find.text('Menu').last);
      await tester.pumpAndSettle();
      expect(find.text('dari Rp 300.000'), findsOneWidget);

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(tester.widget<BudgetCard>(find.byType(BudgetCard)).budget, 300000);
    },
  );

  testWidgets(
    'FR-10, FR-13: Deleting a planned meal updates Meal Planner estimate while Home tracks actual spending with Undo',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigation(initialIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      MealPlanScreen mealPlan() =>
          tester.widget<MealPlanScreen>(find.byType(MealPlanScreen));
      GroceryScreen groceries() => tester.widget<GroceryScreen>(
        find.byType(GroceryScreen, skipOffstage: false),
      );
      final initialPlan = mealPlan();
      final initialCost = plannedCost(initialPlan.entries, {
        for (final m in initialPlan.meals) m.id: m,
      });
      expect(find.text(formatRupiah(initialCost)), findsOneWidget);

      final entryToDelete = initialPlan.entries.first;
      final mealCatalog = {for (final m in initialPlan.meals) m.id: m};
      final deletedMealPrice =
          (mealCatalog[entryToDelete.mealId]?.price ?? 0) *
          entryToDelete.servings;
      initialPlan.onDelete(entryToDelete.id);
      await tester.pumpAndSettle();

      final reducedCost = initialCost - deletedMealPrice.round();
      expect(find.text(formatRupiah(reducedCost)), findsOneWidget);

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(tester.widget<BudgetCard>(find.byType(BudgetCard)).spent, 0);
      expect(groceries().spentThisWeek, 0);

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Menu').last);
      await tester.pumpAndSettle();
      expect(find.text(formatRupiah(initialCost)), findsOneWidget);

      // Eating a bought meal counts as actual spending on both Home & Belanja
      final buyMeal = mockBuyMeals.first;
      final eatenBuyEntry = PlannedMeal(
        id: 'buy_actual_spend_test',
        mealId: buyMeal.id,
        scheduledAt: calendarDay(DateTime.now()),
        isEaten: true,
      );
      mealPlan().onSave(eatenBuyEntry);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        buyMeal.price,
      );
      expect(groceries().spentThisWeek, buyMeal.price);

      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      expect(tester.widget<BudgetCard>(find.byType(BudgetCard)).spent, 0);
      expect(groceries().spentThisWeek, 0);
    },
  );

  testWidgets(
    'AppLifecycleState.resumed updates Home date header after midnight rollover',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var currentNow = DateTime(2026, 12, 20, 23, 59);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MainNavigation(clock: () => currentNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(indonesianDayDate(currentNow)), findsOneWidget);

      // Advance past midnight and resume app
      currentNow = DateTime(2026, 12, 21, 0, 2);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(indonesianDayDate(currentNow)), findsOneWidget);
    },
  );

  testWidgets(
    'Corrupted shared_preferences shows recovery SnackBar and seeded demo data',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        LocalStorageService.stateKey: '{corrupt-json',
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Data tersimpan tidak terbaca dan dipulihkan ke data demo.'),
        findsOneWidget,
      );
      expect(find.text('Menu Hari Ini'), findsOneWidget);
      expect(tester.widget<BudgetCard>(find.byType(BudgetCard)).budget, 300000);
    },
  );

  testWidgets(
    'Logout preserves local app data across re-login, while Reset Data Demo restores mock data without logout',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SmartBitesApp());
      await tester.pumpAndSettle();

      // 1. Demo login
      await tester.ensureVisible(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.tap(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.pumpAndSettle();
      final baselineSpent = tester
          .widget<BudgetCard>(find.byType(BudgetCard))
          .spent;

      // 2. Log external meal (+Rp 10.000) via prefill chip + confirm
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Catat Cepat'),
      );
      await tester.pumpAndSettle();
      final presetChip = find.text('Kopi / Es Teh · Rp 10.000');
      await tester.ensureVisible(presetChip);
      await tester.tap(presetChip);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Catat Pengeluaran'));
      await tester.tap(find.text('Catat Pengeluaran'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        baselineSpent + 10000,
      );

      // 3. Logout (session only)
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      // 4. Re-login: logged external meal persisted!
      await tester.ensureVisible(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.tap(find.text('Masuk dengan Akun Demo (Rani)'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        baselineSpent + 10000,
      );
      expect(find.text('Kopi / Es Teh'), findsOneWidget);

      // 5. Dismiss previous SnackBar, then Reset Data Demo restores mock data WITHOUT logging out
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(tester.element(find.byType(MainNavigation)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(ProfileScreen),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Reset data demo'));
      await tester.tap(find.text('Reset data demo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reset data'));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigation), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BudgetCard>(find.byType(BudgetCard)).spent,
        baselineSpent,
      );
      expect(find.text('Kopi / Es Teh'), findsNothing);
    },
  );

  testWidgets(
    'Marking a cooked meal eaten queues depleted pantry items on Home with Undo-safe Tambah ke Belanja',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2.0, 900 * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigation(initialIndex: 2),
        ),
      );
      await tester.pumpAndSettle();

      final planner = tester.widget<MealPlanScreen>(
        find.byType(MealPlanScreen, skipOffstage: false),
      );
      final groceries = tester.widget<GroceryScreen>(
        find.byType(GroceryScreen),
      );

      // Add Oatmeal recipe (first cook meal) ingredients for 1 portion, move to Pantry
      final meal = mockCookMeals.first;
      planner.onAddToGrocery(meal, 1);
      await tester.pumpAndSettle();
      final added = groceries.items
          .where((item) => item.id.startsWith('recipe_'))
          .toList();
      for (final ingredient in added) {
        groceries.onToggleItem!(ingredient.id);
        await tester.pumpAndSettle();
      }
      groceries.onClearChecked!();
      await tester.pumpAndSettle();

      // Switch to Menu, save & mark that meal as eaten -> consumes added stock to 0
      final entry = PlannedMeal(
        id: 'restock_test_entry',
        mealId: meal.id,
        scheduledAt: calendarDay(DateTime.now()),
        isEaten: true,
      );
      planner.onSave(entry);
      await tester.pumpAndSettle();

      // Undo SnackBar from marking meal eaten is still shown (not clobbered!)
      expect(find.text('Menu dicatat dimakan'), findsOneWidget);
      expect(find.text('Urungkan'), findsOneWidget);

      // Switch to Beranda -> restock suggestion card is visible
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Stok menipis setelah memasak:'),
        findsOneWidget,
      );

      final beforeGroceryCount = tester
          .widget<GroceryScreen>(
            find.byType(GroceryScreen, skipOffstage: false),
          )
          .items
          .length;

      await tester.ensureVisible(find.text('Tambah ke Belanja'));
      await tester.tap(find.text('Tambah ke Belanja'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Stok menipis setelah memasak:'),
        findsNothing,
      );
      final afterGroceryCount = tester
          .widget<GroceryScreen>(
            find.byType(GroceryScreen, skipOffstage: false),
          )
          .items
          .length;
      expect(afterGroceryCount, greaterThan(beforeGroceryCount));
    },
  );
}
