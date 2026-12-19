import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/hydration/widgets/water_overview_card.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/next_meal_card.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final List<Meal> _meals = [
  for (final id in ['m9', 'm12', 'm15'])
    mockMeals.firstWhere((meal) => meal.id == id),
];
final List<PlannedMeal> _entries = [
  for (var i = 0; i < 3; i++)
    PlannedMeal(
      id: 'today_$i',
      mealId: _meals[i].id,
      scheduledAt: DateTime(2026, 12, 18, [7, 12, 19][i], 30),
    ),
];

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'reference sections use current meals, portions, budget and pantry',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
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
              pantryItems: mockPantryItems,
              today: DateTime(2026, 12, 18),
              now: DateTime(2026, 12, 18, 10),
              currentSpent: 239500,
              onOpenCollection: () => actions.add('collection'),
              onOpenMealPlan: () => actions.add('plan'),
              onOpenMealDetail: (meal) => actions.add(meal.id),
              onOpenInsight: () => actions.add('insight'),
              onOpenWater: () => actions.add('water'),
              onOpenPantry: () => actions.add('pantry'),
              onOpenGrocery: () => actions.add('grocery'),
              onOpenProfile: () => actions.add('profile'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final heading in [
        'Halo, Rani!',
        'Menu Pilihan',
        'Ringkasan',
        'Menu berikutnya',
        'Pakai dulu',
        'Pilihan Bijak',
      ]) {
        expect(find.text(heading), findsOneWidget);
      }
      expect(find.text('Rp 60.500'), findsOneWidget);
      expect(find.text('80% terpakai'), findsOneWidget);
      expect(find.text('0 / 2.000 ml'), findsOneWidget);
      expect(find.byType(NextMealCard), findsOneWidget);
      expect(find.text('12:30 · Makan Siang'), findsOneWidget);
      expect(find.text('${_meals[1].calories} kkal · 1 porsi'), findsOneWidget);
      expect(find.text(_meals[0].name), findsNothing);
      expect(find.text(_meals[2].name), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('Bayam Segar'), findsOneWidget);
      expect(find.text('12 Okt 2026'), findsOneWidget);
      await _tap(tester, find.byTooltip('Buka insight'));
      await _tap(tester, find.text('Lihat koleksi'));
      await _tap(tester, find.text('Lihat rencana'));
      await _tap(tester, find.byType(NextMealCard).first);
      await _tap(tester, find.byType(WaterOverviewCard));
      await _tap(tester, find.text('Buka pantry'));
      await _tap(tester, find.text('Masak sesuai porsi'));
      await _tap(tester, find.text('Belanja sesuai daftar'));
      expect(actions, [
        'insight',
        'collection',
        'plan',
        'm12',
        'water',
        'pantry',
        'plan',
        'grocery',
      ]);
    },
  );

  testWidgets('next meal advances past eaten and elapsed entries', (
    tester,
  ) async {
    Future<void> show(DateTime now, {bool lunchEaten = false}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: HomeScreen(
                profile: mockUserProfile,
                todayMeals: _meals,
                now: now,
                todayEntries: [
                  for (var i = 0; i < _entries.length; i++)
                    if (i == 1)
                      _entries[i].copyWith(isEaten: lunchEaten)
                    else
                      _entries[i],
                ],
              ),
            ),
          ),
        );
    await show(DateTime(2026, 12, 18, 10));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NextMealCard>(find.byType(NextMealCard)).meal.id,
      'm12',
    );
    await show(DateTime(2026, 12, 18, 10), lunchEaten: true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<NextMealCard>(find.byType(NextMealCard)).meal.id,
      'm15',
    );
    await show(DateTime(2026, 12, 18, 20));
    await tester.pumpAndSettle();
    expect(find.byType(NextMealCard), findsNothing);
    expect(find.text('Tidak ada menu berikutnya hari ini'), findsOneWidget);
  });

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
            onOpenMealPlan: () => opened = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada menu berikutnya hari ini'), findsOneWidget);
    expect(
      find.text('Belum ada bahan yang perlu diprioritaskan'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Rencanakan menu'));
    expect(opened, isTrue);
  });

  testWidgets(
    'phone, tablet, desktop and large text retain a scrollable layout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(600, 960),
        const Size(840, 1024),
        const Size(1280, 900),
      ]) {
        for (final scale in [1.0, 1.3, 2.0]) {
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
                    now: DateTime(2026, 12, 18, 10),
                    pantryItems: mockPantryItems,
                    onOpenCollection: () {},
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
            await tester.ensureVisible(find.text('Belanja sesuai daftar'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );
  testWidgets('mobile actions keep accessible tap targets', (tester) async {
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
      await tester.ensureVisible(find.text('Belanja sesuai daftar'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });
}
