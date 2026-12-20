import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/health_tip_card.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/insights/widgets/streak_card.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<Meal> _meals = [
  for (final id in ['m9', 'm12', 'm15'])
    mockMeals.firstWhere((meal) => meal.id == id),
];
final List<PlannedMeal> _entries = [
  for (var i = 0; i < 3; i++)
    PlannedMeal(
      id: 'today_$i',
      mealId: _meals[i].id,
      scheduledAt: DateTime(2026, 12, 17, [7, 12, 19][i], 30),
    ),
];

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'HomeScreen follows locked-in top-down IA with date header, streak, budget, route cards, and Menu Hari Ini',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final actions = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: HomeScreen(
              profile: mockUserProfile,
              todayMeals: _meals,
              todayEntries: _entries,
              todayExternalMeals: [
                ExternalMealLog(
                  id: 'swap1',
                  name: 'Warteg Pak Budi',
                  cost: 15000,
                  date: DateTime(2026, 12, 17),
                  replacedPlannedMealId: 'today_1',
                ),
                ExternalMealLog(
                  id: 'snack1',
                  name: 'Kopi Susu',
                  cost: 10000,
                  date: DateTime(2026, 12, 17),
                ),
              ],
              pantryItems: mockPantryItems,
              today: DateTime(2026, 12, 17),
              now: DateTime(2026, 12, 17, 10),
              currentSpent: 239500,
              weeklyExternalSpend: 25000,
              todayWaterMl: 500,
              monthlyWasteLoss: 5500,
              streakDays: 5,
              streakLevel: 2,
              streakNextTarget: 7,
              streakProgress: 5,
              streakFreezeAvailable: true,
              onOpenAchievements: () => actions.add('achievements'),
              onOpenMealPlan: () => actions.add('plan'),
              onOpenMealDetail: (meal) => actions.add('detail:${meal.id}'),
              onToggleMealEaten: (entry, {required eaten}) =>
                  actions.add('eaten:${entry.id}:$eaten'),
              onSwapMeal: (entry) => actions.add('swap:${entry.id}'),
              onDeleteExternalMeal: (id) => actions.add('del:$id'),
              onOpenInsight: () => actions.add('insight'),
              onOpenWater: () => actions.add('water'),
              onOpenFoodWaste: () => actions.add('waste'),
              onOpenPantry: () => actions.add('pantry'),
              onOpenNotifications: () => actions.add('notifications'),
              onOpenProfile: () => actions.add('profile'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header has Indonesian date + greeting, no redundant "SmartBites" / "Beranda"
      expect(find.text('Kamis, 17 Des'), findsOneWidget);
      expect(find.text('Halo, Rani!'), findsOneWidget);
      expect(find.text('SmartBites'), findsNothing);
      expect(find.text('Beranda'), findsNothing);
      expect(find.byTooltip('Buka insight'), findsNothing);

      // ProfileAvatar sits to the right of the greeting, matching other tabs
      expect(
        tester.getTopLeft(find.byType(ProfileAvatar)).dx,
        greaterThan(tester.getTopLeft(find.text('Halo, Rani!')).dx),
      );

      // Top-down vertical ordering check
      final streakY = tester.getTopLeft(find.byType(StreakCard)).dy;
      final budgetY = tester.getTopLeft(find.byType(BudgetCard)).dy;
      final waterY = tester.getTopLeft(find.text('Air Minum')).dy;
      final menuY = tester.getTopLeft(find.text('Menu Hari Ini')).dy;
      expect(streakY, lessThan(budgetY));
      expect(budgetY, lessThan(waterY));
      expect(waterY, lessThan(menuY));

      // No flame emojis anywhere in StreakCard
      expect(find.textContaining('🔥'), findsNothing);
      expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);

      // Swap pill & standalone external meal rendered
      expect(find.text('Diganti: Warteg Pak Budi (Rp 15.000)'), findsOneWidget);
      expect(find.text('Jajan / Makan di Luar Hari Ini'), findsOneWidget);
      expect(find.text('Kopi Susu'), findsOneWidget);

      // Summary route cards
      expect(find.text('500 / 2.000 ml'), findsOneWidget);
      expect(find.text('Bulan ini: Rp 5.500'), findsOneWidget);
      expect(find.byType(HealthTipCard), findsOneWidget);

      // Callbacks
      await _tap(tester, find.byType(StreakCard));
      await _tap(tester, find.byType(BudgetCard));
      await _tap(tester, find.byTooltip('Pengingat hidrasi'));
      await _tap(tester, find.byTooltip('Buka profil'));
      await _tap(tester, find.text('Air Minum'));
      await _tap(tester, find.text('Sisa Makanan'));
      await _tap(tester, find.text('Lihat rencana'));
      await _tap(tester, find.text(_meals[0].name));
      await _tap(tester, find.byType(Checkbox).first);
      await _tap(tester, find.text('Ganti').first);
      await _tap(tester, find.byTooltip('Hapus catatan Kopi Susu'));
      await _tap(tester, find.text('Buka pantry'));

      expect(actions, [
        'achievements',
        'insight',
        'notifications',
        'profile',
        'water',
        'waste',
        'plan',
        'detail:m9',
        'eaten:today_0:true',
        'swap:today_0',
        'del:snack1',
        'pantry',
      ]);
    },
  );

  testWidgets('empty plan keeps planning and pantry actions available', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeScreen(
            profile: mockUserProfile,
            today: DateTime(2026, 12, 20),
            onOpenMealPlan: () => opened = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum ada menu terjadwal hari ini'), findsOneWidget);
    expect(
      find.text('Belum ada bahan yang mendekati kedaluwarsa.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Rencanakan menu'));
    expect(opened, isTrue);
  });

  testWidgets(
    'no overflow at 360/600/840/1024 and text scales 1.0/1.3/2.0 (light & dark)',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final size in const [
        Size(360, 640),
        Size(600, 960),
        Size(840, 1024),
        Size(1024, 768),
      ]) {
        for (final scale in const [1.0, 1.3, 2.0]) {
          for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
            tester.view.physicalSize = size;
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: HomeScreen(
                    profile: mockUserProfile,
                    todayMeals: _meals,
                    todayEntries: _entries,
                    today: DateTime(2026, 12, 17),
                    now: DateTime(2026, 12, 17, 10),
                    pantryItems: mockPantryItems,
                    currentSpent: 215000,
                    weeklyExternalSpend: 15000,
                    streakDays: 5,
                    streakLevel: 2,
                    streakNextTarget: 7,
                    streakProgress: 5,
                    streakFreezeAvailable: true,
                    onOpenAchievements: () {},
                    onOpenInsight: () {},
                    onOpenNotifications: () {},
                    onOpenProfile: () {},
                    onOpenWater: () {},
                    onOpenFoodWaste: () {},
                    onOpenMealPlan: () {},
                    onToggleMealEaten: (_, {required eaten}) {},
                    onSwapMeal: (_) {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$size, scale $scale, ${theme.brightness}',
            );
          }
        }
      }
    },
  );

  testWidgets('mobile Home actions keep accessible tap targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainNavigation()),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });
}
