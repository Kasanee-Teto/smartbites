import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/widgets/option_icon.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/hydration/screens/hydration_settings_screen.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/nutrition_facts.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/meal_card.dart';
import 'package:budget_bites/features/meals/widgets/meal_catalog.dart';
import 'package:budget_bites/features/meals/widgets/meal_editor_sheet.dart';
import 'package:budget_bites/features/meals/widgets/nutrition_summary.dart';
import 'package:budget_bites/features/meals/widgets/plan_header.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      180,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

void main() {
  testWidgets('planner app-bar and pantry actions open real destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const MainNavigation(initialIndex: 1)));
    await tester.pumpAndSettle();
    final avatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(avatar.assetPath, 'assets/images/pfp/pfp.png');
    await _tap(tester, find.byIcon(Icons.local_fire_department));
    expect(find.byType(AchievementsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(AchievementsScreen))).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.byTooltip('Pengingat hidrasi'));
    expect(find.byType(HydrationSettingsScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(HydrationSettingsScreen))).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Bahan hari ini'));
    expect(find.byType(PantryScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.byTooltip('Buka profil'));
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('planner filters saved entries and offers matching add choices', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final date = DateTime(2030, 12, 18);
    final meals = mockCookMeals.take(3).toList();
    final excluded = meals[1];
    final allergies = excluded.allergens;
    const preferences = MealPreferences(maxPrice: 12000);
    final entries = [
      for (var i = 0; i < meals.length; i++)
        PlannedMeal(
          id: 'item_$i',
          mealId: meals[i].id,
          scheduledAt: DateTime(
            date.year,
            date.month,
            date.day,
            [7, 12, 19][i],
          ),
        ),
    ];
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MealPlanScreen(
            entries: entries,
            meals: meals,
            initialDate: date,
            goals: const {},
            focus: NutritionFocus.general,
            allergies: allergies,
            preferences: preferences,
            onSave: (_) {},
            onDelete: (_) {},
            onGoalsChanged: (_) {},
            nutritionGoalsBuilder: (_) => const SizedBox.shrink(),
            onFocusChanged: (_) {},
            onAddToGrocery: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MealCard), findsWidgets);
    await _tap(tester, find.byTooltip('Urutkan rencana dan tampilan kalender'));
    await _tap(tester, find.text('Harga terendah'));
    final prices = tester
        .widgetList<MealCard>(find.byType(MealCard))
        .map((card) => card.meal.price)
        .toList();
    expect(prices, [...prices]..sort());
    await _tap(tester, find.text('Fokus: Umum'));
    expect(find.text('Hanya menu sesuai profil'), findsNothing);
    expect(find.text('Preferensi makan'), findsNothing);
    expect(find.text('Ganti menu yang tidak sesuai profil'), findsNothing);
    final hemat = find.widgetWithText(ListTile, 'Hemat');
    final protein = find.widgetWithText(ListTile, 'Tinggi Protein');
    expect(tester.widget<ListTile>(hemat).leading, isA<OptionIcon>());
    expect(tester.widget<ListTile>(protein).leading, isA<OptionIcon>());
    await _tap(tester, hemat);
    final expected = meals
        .where(
          (meal) =>
              preferences.matches(meal) && !matchesAllergy(meal, allergies),
        )
        .map((meal) => meal.id)
        .toSet();
    expect(
      tester
          .widgetList<MealCard>(find.byType(MealCard))
          .map((card) => card.meal.id)
          .toSet(),
      expected,
    );
    expect(entries, hasLength(3));
    expect(find.text('3 menu direncanakan'), findsOneWidget);
    await _tap(tester, find.text('Tambah menu'));
    final editor = tester.widget<MealEditorSheet>(find.byType(MealEditorSheet));
    expect(editor.meals.map((meal) => meal.id).toSet(), expected);
    expect(editor.initialTime, const TimeOfDay(hour: 12, minute: 0));
  });

  testWidgets(
    'focus picker reorders the day and weekly slot without moving meals',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 1500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final meals = mockCookMeals.take(3).toList();
      final entries = [
        for (final index in [2, 0, 1])
          PlannedMeal(
            id: 'entry_$index',
            mealId: meals[index].id,
            scheduledAt: DateTime(
              2020,
              1,
              1,
              index == 2
                  ? 7
                  : index == 0
                  ? 8
                  : 9,
            ),
          ),
      ];
      var focus = NutritionFocus.general;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => MealPlanScreen(
                entries: entries,
                meals: meals,
                goals: const {},
                nutritionGoalsBuilder: (goals) =>
                    NutritionGoalsSheet(goals: goals),
                focus: focus,
                initialDate: DateTime(2020),
                onSave: (_) {},
                onDelete: (_) {},
                onGoalsChanged: (_) {},
                onAddToGrocery: (_, _) {},
                onFocusChanged: (value) => setState(() => focus = value),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      List<String> cardIds() => tester
          .widgetList<MealCard>(find.byType(MealCard))
          .map((card) => card.meal.id)
          .toList();
      expect(cardIds(), ['m3', 'm1', 'm2']);
      await _tap(tester, find.text('Fokus: Umum'));
      await _tap(tester, find.text('Kolesterol'));
      expect(cardIds(), ['m1', 'm3', 'm2']);
      await _tap(tester, find.text('Fokus: Kolesterol'));
      await _tap(tester, find.text('Jantung'));
      expect(cardIds(), ['m1', 'm3', 'm2']);
      await _tap(
        tester,
        find.byTooltip('Urutkan rencana dan tampilan kalender'),
      );
      await _tap(tester, find.text('Tampilan minggu'));
      expect(
        tester.getTopLeft(find.text(meals[0].name)).dy,
        lessThan(tester.getTopLeft(find.text(meals[2].name)).dy),
      );
      expect(
        tester.getTopLeft(find.text(meals[2].name)).dy,
        lessThan(tester.getTopLeft(find.text(meals[1].name)).dy),
      );
      await _tap(tester, find.text('Fokus: Jantung'));
      await _tap(tester, find.text('Umum'));
      await _tap(
        tester,
        find.byTooltip('Urutkan rencana dan tampilan kalender'),
      );
      await _tap(tester, find.text('Tampilan hari'));
      expect(cardIds(), ['m3', 'm1', 'm2']);
      expect(entries.map((e) => e.scheduledAt.hour), [7, 8, 9]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'snapshot uses personal goals and never invents unknown progress',
    (tester) async {
      final meal = mockCookMeals.first;
      Widget snapshot({
        required bool missing,
        required Map<Nutrient, double> goals,
      }) => _app(
        Scaffold(
          body: SingleChildScrollView(
            child: NutritionSummary(
              entries: [
                PlannedMeal(
                  id: 'entry',
                  mealId: missing ? 'missing' : meal.id,
                  scheduledAt: DateTime(2020),
                ),
              ],
              meals: [meal],
              goals: goals,
              allNutrients: true,
            ),
          ),
        ),
      );
      await tester.pumpWidget(snapshot(missing: false, goals: {}));
      await tester.pumpAndSettle();
      expect(find.text('Energi & makro'), findsOneWidget);
      expect(
        tester
            .widgetList<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .every((ring) => ring.value == 0),
        isTrue,
      );
      await tester.pumpWidget(
        snapshot(missing: false, goals: {Nutrient.calories: 2000}),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .first
            .value,
        meal.calories / 2000,
      );
      await tester.pumpWidget(
        snapshot(missing: true, goals: {Nutrient.calories: 2000}),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .every((ring) => ring.value == 0),
        isTrue,
      );
      expect(find.text('Data belum lengkap'), findsOneWidget);
      expect(find.text('Belum tersedia'), findsWidgets);
      expect(find.text('0%'), findsNothing);
    },
  );

  testWidgets('nutrition view selection survives a responsive breakpoint', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const MainNavigation(initialIndex: 1)));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('meal_section_button_1')));
    tester.view.physicalSize = const Size(1100, 900);
    await tester.pumpAndSettle();
    expect(find.text('Catatan gizi'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Dimakan'), findsNothing);
    expect(find.byType(NutritionSummary), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'today diary checks actual consumption and clears the due reminder',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1350);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime(2030, 1, 7, 13);
      final meals = mockCookMeals.take(6).toList();
      final breakfast = PlannedMeal(
        id: 'breakfast',
        mealId: meals[0].id,
        scheduledAt: DateTime(2030, 1, 7, 7),
        isEaten: true,
      );
      final lunch = PlannedMeal(
        id: 'lunch',
        mealId: meals[1].id,
        scheduledAt: DateTime(2030, 1, 7, 12),
      );
      final dinner = PlannedMeal(
        id: 'dinner',
        mealId: meals[2].id,
        scheduledAt: DateTime(2030, 1, 7, 19),
      );
      final previous = PlannedMeal(
        id: 'yesterday',
        mealId: meals[0].id,
        scheduledAt: DateTime(2030, 1, 6, 7),
        isEaten: true,
      );
      var entries = [previous, breakfast, lunch, dinner];
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: StatefulBuilder(
              builder: (_, update) => MealPlanScreen(
                entries: entries,
                meals: meals,
                goals: const {},
                focus: NutritionFocus.general,
                initialDate: previous.scheduledAt,
                now: now,
                onSave: (entry) => update(
                  () => entries = [
                    for (final old in entries)
                      if (old.id == entry.id) entry else old,
                  ],
                ),
                onDelete: (_) {},
                onGoalsChanged: (_) {},
                nutritionGoalsBuilder: (_) => const SizedBox.shrink(),
                onFocusChanged: (_) {},
                onAddToGrocery: (_, _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const ValueKey('meal_section_button_1')));
      expect(find.byType(PlanDateStrip), findsNothing);
      expect(find.text('Pengingat makan'), findsOneWidget);
      expect(
        tester
            .widget<NutritionSummary>(find.byType(NutritionSummary))
            .entries
            .map((entry) => entry.id),
        ['breakfast'],
      );
      final lunchCheck = find.descendant(
        of: find.byKey(const ValueKey('plan_lunch')),
        matching: find.byType(CheckboxListTile),
      );
      await _tap(tester, lunchCheck);
      await tester.scrollUntilVisible(
        find.byType(NutritionSummary),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<NutritionSummary>(find.byType(NutritionSummary))
            .entries
            .map((entry) => entry.id),
        ['breakfast', 'lunch'],
      );
      expect(find.text('Pengingat makan'), findsNothing);
    },
  );

  testWidgets('meal editor remains scrollable above a phone keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MealEditorSheet(meals: [mockMeals.first], date: DateTime(2020)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Simpan menu'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Simpan menu').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('planner is usable at compact, medium, expanded and large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final (size, expectedGap) in [
      (const Size(360, 740), 4.0),
      (const Size(700, 900), 4.0),
      (const Size(1280, 900), 8.0),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(const MainNavigation(initialIndex: 1), scale: 1.6),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rencana anggaran minggu ini'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final dayBounds = [
        for (final day in shortDays)
          tester.getRect(find.widgetWithText(InkWell, day)),
      ];
      for (var day = 1; day < dayBounds.length; day++) {
        expect(
          dayBounds[day].left - dayBounds[day - 1].right,
          closeTo(expectedGap, 0.01),
          reason: 'Day spacing at $size',
        );
      }
      await _tap(tester, find.text('Fokus: Umum'));
      final selectedTile = find.widgetWithText(ListTile, 'Umum');
      final nextTile = find.widgetWithText(ListTile, 'Kolesterol');
      expect(tester.widget<ListTile>(selectedTile).selected, isTrue);
      expect(
        tester.getTopLeft(nextTile).dy - tester.getBottomLeft(selectedTile).dy,
        4.0,
        reason: 'Focus tile spacing at $size',
      );
      await _tap(tester, selectedTile);
      final nutritionTab = find.byKey(const ValueKey('meal_section_button_1'));
      await tester.scrollUntilVisible(
        nutritionTab,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, nutritionTab);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byKey(const ValueKey('meal_section_button_0')));
      await _tap(
        tester,
        find.byTooltip('Urutkan rencana dan tampilan kalender'),
      );
      await _tap(tester, find.text('Tampilan minggu'));
      expect(find.byType(Table), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('meal_section_button_2')),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, find.byKey(const ValueKey('meal_section_button_2')));
      await _tap(tester, find.text('Sarapan').first);
      expect(find.text('Hasil pencarian'), findsOneWidget);
      expect(find.text('Camilan'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shared plan edits and meal logging can be undone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const MainNavigation(initialIndex: 1)));
    await tester.pumpAndSettle();
    var screen = tester.widget<MealPlanScreen>(find.byType(MealPlanScreen));
    final previous = screen.entries.first;
    screen.onSave(previous.copyWith(servings: 1.5, isEaten: !previous.isEaten));
    await tester.pumpAndSettle();
    screen = tester.widget<MealPlanScreen>(find.byType(MealPlanScreen));
    expect(screen.entries.firstWhere((e) => e.id == previous.id).servings, 1.5);
    await _tap(tester, find.text('Urungkan'));
    screen = tester.widget<MealPlanScreen>(find.byType(MealPlanScreen));
    final restored = screen.entries.firstWhere((e) => e.id == previous.id);
    expect(restored.servings, previous.servings);
    expect(restored.isEaten, previous.isEaten);
    screen.onDelete(previous.id);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MealPlanScreen>(find.byType(MealPlanScreen))
          .entries
          .any((e) => e.id == previous.id),
      isFalse,
    );
    await _tap(tester, find.text('Urungkan'));
    expect(
      tester
          .widget<MealPlanScreen>(find.byType(MealPlanScreen))
          .entries
          .any((e) => e.id == previous.id),
      isTrue,
    );
  });

  testWidgets('catalog selection validates portions then schedules a meal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const MainNavigation(initialIndex: 1)));
    await tester.pumpAndSettle();
    final before = tester
        .widget<MealPlanScreen>(find.byType(MealPlanScreen))
        .entries
        .length;
    await _tap(tester, find.byKey(const ValueKey('meal_section_button_2')));
    final search = find.widgetWithText(TextField, 'Cari resep atau menu');
    await tester.scrollUntilVisible(
      search,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(search);
    await tester.enterText(search, 'Rawon Daging Sapi dan Nasi');
    await tester.pumpAndSettle();
    await _tap(
      tester,
      find.byTooltip('Tambahkan Rawon Daging Sapi dan Nasi ke rencana'),
    );
    final portions = find.widgetWithText(TextFormField, 'Jumlah porsi');
    await tester.enterText(portions, '0');
    await _tap(tester, find.text('Simpan menu'));
    expect(find.text('Masukkan 0,25 hingga 10 porsi'), findsOneWidget);
    await tester.enterText(portions, '1,5');
    await _tap(tester, find.text('Simpan menu'));
    final entries = tester
        .widget<MealPlanScreen>(find.byType(MealPlanScreen))
        .entries;
    expect(entries.length, before + 1);
    expect(entries.last.servings, 1.5);
    expect(entries.last.mealId, 'm89');
    expect(tester.takeException(), isNull);
  });

  testWidgets('bought menu detail has nutrition without recipe actions', (
    tester,
  ) async {
    final meal = mockBuyMeals.first;
    await tester.pumpWidget(
      _app(
        MealDetailScreen(
          meal: meal,
          onAddToGrocery: (_, _) =>
              fail('Ready-to-eat meals cannot add recipe ingredients'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tambah bahan ke belanja'), findsNothing);
    expect(find.text('Cara memasak'), findsNothing);
    expect(find.text('Informasi alergen'), findsOneWidget);
    expect(find.text(meal.allergens.join(', ')), findsOneWidget);
    final nutrition = tester.widget<NutritionSummary>(
      find.byType(NutritionSummary),
    );
    expect(nutrition.meals.single, same(meal));
    expect(nutrition.entries.single.mealId, meal.id);
    expect(find.text('Beli siap makan'), findsWidgets);
    expect(find.text('• ${meal.ingredients.first}'), findsNothing);
    expect(
      find.text('Tidak ada daftar bahan dan resep pada makanan siap saji'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('partial cholesterol data cannot appear within a chosen limit', (
    tester,
  ) async {
    final known = mockCookMeals.firstWhere(
      (m) => m.nutrition.cholesterolMilligrams != null,
    );
    final unknown = mockBuyMeals.first.copyWith(
      nutrition: const NutritionFacts(
        servingSize: '1 porsi',
        servingSizeGrams: 100,
        totalFatGrams: 5,
        saturatedFatGrams: 1,
        sodiumMilligrams: 20,
        carbohydrateGrams: 10,
        fiberGrams: 1,
        totalSugarsGrams: 2,
        proteinGrams: 5,
      ),
    );
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: NutritionSummary(
              entries: [
                PlannedMeal(
                  id: 'a',
                  mealId: known.id,
                  scheduledAt: DateTime(2020),
                ),
                PlannedMeal(
                  id: 'b',
                  mealId: unknown.id,
                  scheduledAt: DateTime(2020),
                ),
              ],
              meals: [known, unknown],
              goals: const {Nutrient.cholesterol: 300},
              focus: NutritionFocus.cholesterol,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Data belum lengkap'), findsOneWidget);
    expect(find.textContaining('Dalam batas pilihan'), findsNothing);
    expect(find.textContaining('≥ '), findsWidgets);
  });

  testWidgets(
    'cholesterol focus ranks bought meals by recorded saturated fat',
    (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              child: MealCatalog(
                meals: mockBuyMeals,
                allergies: const [],
                focus: NutritionFocus.cholesterol,
                onSelect: (_) {},
                onDetail: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final ranked = rankProfileMeals(
        mockBuyMeals,
        const MealPreferences(),
        focus: NutritionFocus.cholesterol,
      );
      expect(find.text(ranked.first.name), findsWidgets);
    },
  );

  testWidgets('future-dated entries cannot be recorded as eaten', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MealEditorSheet(
            meals: [mockMeals.first],
            date: calendarDay(DateTime.now(), 2),
            initialEaten: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Simpan menu'));
    expect(
      find.text('Tanggal mendatang belum bisa dicatat dimakan'),
      findsOneWidget,
    );
  });
}
