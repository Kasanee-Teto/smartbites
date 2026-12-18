// Owner: Louis | FR: FR-02, FR-29, FR-30

import 'dart:async';

import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/services/local_storage.dart';
import 'package:budget_bites/core/theme/app_colors.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/app_bar.dart';
import 'package:budget_bites/features/achievements/logic/badge_rules.dart';
import 'package:budget_bites/features/achievements/models/achievement.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/achievements/widgets/badge_tile.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/food_waste/screens/food_waste_screen.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/hydration/logic/hydration.dart';
import 'package:budget_bites/features/hydration/models/hydration_reminder.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/hydration/services/hydration_notifications.dart';
import 'package:budget_bites/features/insights/logic/streak_logic.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:budget_bites/features/meals/logic/budget_status.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_collection_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/meal_editor_sheet.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:flutter/material.dart';

/// Single source of truth for all shared application data (FR-02).
class MainNavigation extends StatefulWidget {
  const MainNavigation({
    super.key,
    this.initialIndex = 0,
    this.onThemeModeChanged,
  });

  final int initialIndex;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _selectedIndex;
  int _airWasteTab = 0;

  // Single source of truth parent state variables
  late UserProfile _profile;
  late List<Meal> _meals;
  late List<PlannedMeal> _plan;
  final GlobalKey _homeKey = GlobalKey(debugLabel: 'home-dashboard');
  final GlobalKey _mealPlanKey = GlobalKey(debugLabel: 'meal-planner');
  Map<Nutrient, double> _nutritionGoals = {};
  NutritionFocus _nutritionFocus = NutritionFocus.general;
  late List<GroceryItem> _grocery;
  late List<PantryItem> _pantry;
  late List<WaterRecord> _waterRecords;
  int _drinkSequence = 0;
  HydrationReminder _drinkReminder = const HydrationReminder();
  Timer? _drinkTimer;
  late DateTime _reminderAnchor;
  DateTime? _snoozedUntil;
  late final VoidCallback _stopDrinkSnoozeListener;
  ScaffoldFeatureController<MaterialBanner, MaterialBannerClosedReason>?
  _drinkBanner;
  late List<WasteRecord> _wasteRecords;
  late List<DailyLog> _dailyLogs;
  late List<Achievement> _achievements;
  bool _allGroceriesMovedToPantry = false;
  late Set<String> _celebratedBadgeIds;

  static const List<String> _titles = [
    'Beranda',
    'Menu',
    'Belanja',
    'Air & Sisa',
    'Profil',
  ];

  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Beranda',
    ),
    NavigationDestination(
      icon: Icon(Icons.restaurant_menu_outlined),
      selectedIcon: Icon(Icons.restaurant_menu),
      label: 'Menu',
    ),
    NavigationDestination(
      icon: Icon(Icons.shopping_bag_outlined),
      selectedIcon: Icon(Icons.shopping_bag),
      label: 'Belanja',
    ),
    NavigationDestination(
      icon: Icon(Icons.water_drop_outlined),
      selectedIcon: Icon(Icons.water_drop),
      label: 'Air & Sisa',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profil',
    ),
  ];

  static const List<NavigationRailDestination> _railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: Text('Beranda'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.restaurant_menu_outlined),
      selectedIcon: Icon(Icons.restaurant_menu),
      label: Text('Menu'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.shopping_bag_outlined),
      selectedIcon: Icon(Icons.shopping_bag),
      label: Text('Belanja'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.water_drop_outlined),
      selectedIcon: Icon(Icons.water_drop),
      label: Text('Air & Sisa'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: Text('Profil'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _profile = mockUserProfile;
    _meals = List<Meal>.from(mockMeals);
    _plan = seedMealPlan(DateTime.now(), mockWeekPlan, mockEaten);
    _grocery = List<GroceryItem>.from(mockGroceryItems);
    _pantry = List<PantryItem>.from(mockPantryItems);
    _waterRecords = List<WaterRecord>.from(mockWaterRecords);
    _wasteRecords = List<WasteRecord>.from(mockWasteRecords);
    _dailyLogs = List<DailyLog>.from(mockDailyLogs);
    _achievements = List<Achievement>.from(mockAchievements);
    _allGroceriesMovedToPantry = false;
    _celebratedBadgeIds = _evaluateBadges(calendarDay(DateTime.now()))
        .where((b) => b.isUnlocked)
        .map((b) => b.id)
        .toSet();
    _stopDrinkSnoozeListener = listenForDrinkSnooze(_snoozeDrinkReminder);
    unawaited(_restorePersistedState());
  }

  Future<void> _restorePersistedState() async {
    final saved = await LocalStorage.load();
    if (!mounted || saved == null) return;
    final previousDarkMode = _profile.darkMode;
    setState(() {
      _profile = saved.profile;
      _plan = List<PlannedMeal>.from(saved.plan);
      _grocery = List<GroceryItem>.from(saved.grocery);
      _pantry = List<PantryItem>.from(saved.pantry);
      _waterRecords = List<WaterRecord>.from(saved.waterRecords);
      _wasteRecords = List<WasteRecord>.from(saved.wasteRecords);
      _dailyLogs = List<DailyLog>.from(saved.dailyLogs);
      _allGroceriesMovedToPantry = saved.allGroceriesMovedToPantry;
      _celebratedBadgeIds = Set<String>.from(saved.celebratedBadgeIds);
    });
    if (saved.profile.darkMode != previousDarkMode) {
      widget.onThemeModeChanged?.call(
        saved.profile.darkMode ? ThemeMode.dark : ThemeMode.light,
      );
    }
  }

  Future<void> _persistState() {
    return LocalStorage.save(
      PersistedAppState(
        profile: _profile,
        plan: _plan,
        grocery: _grocery,
        pantry: _pantry,
        waterRecords: _waterRecords,
        wasteRecords: _wasteRecords,
        dailyLogs: _dailyLogs,
        allGroceriesMovedToPantry: _allGroceriesMovedToPantry,
        celebratedBadgeIds: _celebratedBadgeIds,
      ),
    );
  }

  @override
  void dispose() {
    _drinkTimer?.cancel();
    _stopDrinkSnoozeListener();
    if (_drinkReminder.enabled) clearDrinkNotification();
    super.dispose();
  }

  void _syncMealLog(DateTime date) {
    final day = calendarDay(date);
    final eatenIds = mealsOnDay(
      _plan,
      day,
    ).where((e) => e.isEaten).map((e) => e.mealId).toList();
    final index = _dailyLogs.indexWhere((log) => sameDay(log.date, day));
    if (index < 0) {
      if (eatenIds.isNotEmpty) {
        _dailyLogs.add(
          DailyLog(
            date: day,
            waterMl: 0,
            mealsEaten: eatenIds,
            wasteLogged: false,
            noWasteMarked: false,
          ),
        );
      }
      return;
    }
    final previous = _dailyLogs[index];
    if (eatenIds.isEmpty &&
        previous.waterMl == 0 &&
        !previous.wasteLogged &&
        !previous.noWasteMarked) {
      _dailyLogs.removeAt(index);
    } else {
      _dailyLogs[index] = previous.copyWith(mealsEaten: eatenIds);
    }
  }

  /// Memperbarui catatan [DailyLog] untuk hari ini berdasarkan data
  /// air minum (_waterRecords), makanan selesai (_plan), dan sisa makanan
  /// (_wasteRecords).
  void _recompute() {
    final today = calendarDay(DateTime.now());
    final todayWater = plainWaterMl(drinksOn(_waterRecords, today));
    final todayEatenIds = mealsOnDay(
      _plan,
      today,
    ).where((m) => m.isEaten).map((m) => m.mealId).toList();
    final todayWaste = _wasteRecords.any((w) => sameDay(w.date, today));

    final idx = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
    final noWaste = idx >= 0 && _dailyLogs[idx].noWasteMarked;

    final updatedLog = DailyLog(
      date: today,
      waterMl: todayWater,
      mealsEaten: todayEatenIds,
      wasteLogged: todayWaste,
      noWasteMarked: noWaste,
    );

    if (hasActivity(updatedLog)) {
      if (idx >= 0) {
        _dailyLogs[idx] = updatedLog;
      } else {
        _dailyLogs.add(updatedLog);
      }
    } else {
      if (idx >= 0) {
        _dailyLogs.removeAt(idx);
      }
    }
  }

  void _savePlannedMeal(PlannedMeal entry) {
    if (!_meals.any((meal) => meal.id == entry.mealId) ||
        !entry.servings.isFinite ||
        entry.servings < 0.25 ||
        entry.servings > 10 ||
        (entry.isEaten &&
            calendarDay(entry.scheduledAt)
                .isAfter(calendarDay(DateTime.now())))) {
      return;
    }
    final index = _plan.indexWhere((item) => item.id == entry.id);
    final previous = index < 0 ? null : _plan[index];
    void apply(PlannedMeal? value) {
      setState(() {
        _plan.removeWhere((item) => item.id == entry.id);
        if (value != null) _plan.add(value);
        _syncMealLog(entry.scheduledAt);
        if (previous != null &&
            !sameDay(previous.scheduledAt, entry.scheduledAt)) {
          _syncMealLog(previous.scheduledAt);
        }
        _recompute();
      });
    }

    _applyWithUndo(
      entry.isEaten ? 'Menu dicatat dimakan' : 'Rencana menu disimpan',
      () {
        apply(entry);
      },
      () {
        apply(previous);
      },
    );
  }

  void _deletePlannedMeal(String id) {
    final index = _plan.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final previous = _plan[index];
    _applyWithUndo(
      'Menu dihapus dari rencana',
      () => setState(() {
        _plan.removeWhere((entry) => entry.id == id);
        _syncMealLog(previous.scheduledAt);
        _recompute();
      }),
      () => setState(() {
        _plan.add(previous);
        _syncMealLog(previous.scheduledAt);
        _recompute();
      }),
    );
  }

  void _addRecipeGroceries(Meal meal, double servings) {
    final prefix = 'recipe_${DateTime.now().microsecondsSinceEpoch}';
    final items = recipeGroceries(meal, servings, prefix);
    if (items.isEmpty) return;
    final ids = items.map((item) => item.id).toSet();
    _applyWithUndo(
      'Bahan ditambahkan ke belanja',
      () => setState(() => _grocery.addAll(items)),
      () =>
          setState(() => _grocery.removeWhere((item) => ids.contains(item.id))),
    );
  }

  void _updateProfile(UserProfile profile) {
    final previous = _profile;
    _applyWithUndo(
      'Preferensi profil disimpan',
      () {
        setState(() => _profile = profile);
        if (profile.darkMode != previous.darkMode) {
          widget.onThemeModeChanged?.call(
            profile.darkMode ? ThemeMode.dark : ThemeMode.light,
          );
        }
      },
      () {
        setState(() => _profile = previous);
        if (profile.darkMode != previous.darkMode) {
          widget.onThemeModeChanged?.call(
            previous.darkMode ? ThemeMode.dark : ThemeMode.light,
          );
        }
      },
    );
  }

  void _saveMealPreferences(
    List<String> allergies,
    MealPreferences preferences,
  ) {
    if ((preferences.maxPrice != null &&
            (preferences.maxPrice! < 0 || preferences.maxPrice! > 10000000)) ||
        (preferences.maxCookMinutes != null &&
            (preferences.maxCookMinutes! < 0 ||
                preferences.maxCookMinutes! > 1440))) {
      return;
    }
    _updateProfile(
      _profile.copyWith(
        allergies: List.of(allergies),
        mealPreferences: preferences,
      ),
    );
  }

  void _addWasteRecord(WasteRecord record) {
    final previousRecords = List<WasteRecord>.from(_wasteRecords);
    final previousLogs = List<DailyLog>.from(_dailyLogs);
    final today = calendarDay(DateTime.now());
    _applyWithUndo(
      'Food waste dicatat',
      () => setState(() {
        _wasteRecords.add(record);
        final index = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
        if (index >= 0) {
          _dailyLogs[index] = _dailyLogs[index].copyWith(wasteLogged: true);
        } else {
          _dailyLogs.add(
            DailyLog(
              date: today,
              waterMl: 0,
              mealsEaten: const [],
              wasteLogged: true,
              noWasteMarked: false,
            ),
          );
        }
        _recompute();
      }),
      () => setState(() {
        _wasteRecords
          ..clear()
          ..addAll(previousRecords);
        _dailyLogs
          ..clear()
          ..addAll(previousLogs);
      }),
    );
  }

  void _deleteWasteRecord(String id) {
    final index = _wasteRecords.indexWhere((record) => record.id == id);
    if (index < 0) return;
    final removed = _wasteRecords[index];
    _applyWithUndo(
      'Catatan food waste dihapus',
      () => setState(() {
        _wasteRecords.removeAt(index);
        _recompute();
      }),
      () => setState(() {
        _wasteRecords.insert(index.clamp(0, _wasteRecords.length), removed);
        _recompute();
      }),
    );
  }

  void _resetData() {
    final previousDarkMode = _profile.darkMode;
    _setDrinkReminder(const HydrationReminder());
    setState(() {
      _profile = mockUserProfile;
      _meals = List<Meal>.from(mockMeals);
      _plan = seedMealPlan(DateTime.now(), mockWeekPlan, mockEaten);
      _nutritionGoals = {};
      _nutritionFocus = NutritionFocus.general;
      _grocery = List<GroceryItem>.from(mockGroceryItems);
      _pantry = List<PantryItem>.from(mockPantryItems);
      _waterRecords = List<WaterRecord>.from(mockWaterRecords);
      _wasteRecords = List<WasteRecord>.from(mockWasteRecords);
      _dailyLogs = List<DailyLog>.from(mockDailyLogs);
      _achievements = List<Achievement>.from(mockAchievements);
      _allGroceriesMovedToPantry = false;
      _celebratedBadgeIds = _evaluateBadges(calendarDay(DateTime.now()))
          .where((b) => b.isUnlocked)
          .map((b) => b.id)
          .toSet();
    });
    if (previousDarkMode != mockUserProfile.darkMode) {
      widget.onThemeModeChanged?.call(
        mockUserProfile.darkMode ? ThemeMode.dark : ThemeMode.light,
      );
    }
    unawaited(LocalStorage.clear());
  }

  List<List<String>> _currentWeekPlan(DateTime today) {
    final monday = mondayOf(today);
    return [
      for (var day = 0; day < 7; day++)
        mealsOnDay(
          _plan,
          calendarDay(monday, day),
        ).map((entry) => entry.mealId).toList(),
    ];
  }

  int _weeklyPlanCost(DateTime today) {
    final monday = mondayOf(today);
    final weekEntries = _plan.where(
      (e) =>
          !e.scheduledAt.isBefore(monday) &&
          e.scheduledAt.isBefore(calendarDay(monday, 7)),
    );
    return weeklyTotal(weekEntries, _meals);
  }

  List<int> _dailyPlanCosts(DateTime today) {
    final monday = mondayOf(today);
    return [
      for (var day = 0; day < 7; day++)
        weeklyTotal(mealsOnDay(_plan, calendarDay(monday, day)), _meals),
    ];
  }

  List<Achievement> _evaluateBadges(DateTime today) {
    final streakStatus = evaluateStreak(_dailyLogs, today);
    return BadgeRules.evaluate(
      logs: _dailyLogs,
      waterTargetMl: _profile.waterTargetMl,
      weekPlan: _currentWeekPlan(today),
      meals: _meals,
      weeklyBudget: _profile.weeklyBudget,
      grocery: _grocery,
      planTotal: _weeklyPlanCost(today),
      allGroceriesMovedToPantry: _allGroceriesMovedToPantry,
      currentStreak: streakStatus.streak,
    );
  }

  void _checkNewlyUnlockedBadges() {
    final evaluated = _evaluateBadges(calendarDay(DateTime.now()));
    final newlyUnlocked = evaluated
        .where((b) => b.isUnlocked && !_celebratedBadgeIds.contains(b.id))
        .toList();
    if (newlyUnlocked.isEmpty) return;
    _celebratedBadgeIds.addAll(newlyUnlocked.map((b) => b.id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        showBadgeCelebrationDialog(
          context,
          newlyUnlocked,
          onViewAchievements: _openAchievements,
        ),
      );
    });
  }

  void _openAchievements() {
    final today = calendarDay(DateTime.now());
    final achievements = _evaluateBadges(today);
    final streakStatus = evaluateStreak(_dailyLogs, today);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (navContext) => AchievementsScreen(
          achievements: achievements,
          currentStreak: streakStatus.streak,
          onBack: () => Navigator.of(navContext).pop(),
        ),
      ),
    );
  }

  Widget _buildAirWaste({required Widget water, required Widget waste}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment<int>(
                value: 0,
                icon: Icon(Icons.water_drop_outlined),
                label: Text('Air'),
              ),
              ButtonSegment<int>(
                value: 1,
                icon: Icon(Icons.delete_outline),
                label: Text('Food Waste'),
              ),
            ],
            selected: {_airWasteTab},
            onSelectionChanged: (selection) =>
                setState(() => _airWasteTab = selection.first),
          ),
        ),
        Expanded(
          child: IndexedStack(index: _airWasteTab, children: [water, waste]),
        ),
      ],
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _applyWithUndo(String message, VoidCallback apply, VoidCallback revert) {
    apply();
    if (!mounted) return;
    _checkNewlyUnlockedBadges();
    unawaited(_persistState());

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              if (mounted) {
                revert();
                unawaited(_persistState());
              }
            },
          ),
        ),
      );
  }

  int _lastWaterMl = 250;

  void _handleLogWater(int amount) {
    if (amount <= 0) return;
    _lastWaterMl = amount;
    final label = amount == 150
        ? 'Cangkir'
        : (amount == 250 ? 'Gelas' : 'Botol');
    _addDrink(
      DrinkCategory.water,
      amount,
      message: '✓ Minum $amount ml ($label) berhasil dicatat!',
    );
  }

  void _addDrink(
    DrinkCategory category,
    int amount, {
    String? message,
    String? customLabel,
  }) {
    if (amount <= 0) return;
    final now = DateTime.now();
    final drink = WaterRecord(
      id: 'drink_${now.microsecondsSinceEpoch}_${_drinkSequence++}',
      amountMl: amount,
      time: now,
      category: category,
      customLabel: customLabel,
    );
    _changeDrink(
      previous: null,
      next: drink,
      message: message ?? '${drink.displayLabel} $amount ml dicatat',
    );
  }

  void _editDrink(WaterRecord updated) {
    final previous = _waterRecords.where((r) => r.id == updated.id).firstOrNull;
    if (previous == null || updated.amountMl <= 0) return;
    _changeDrink(previous: previous, next: updated, message: 'Catatan diubah');
  }

  void _deleteDrink(String id) {
    final previous = _waterRecords.where((r) => r.id == id).firstOrNull;
    if (previous == null) return;
    _changeDrink(previous: previous, next: null, message: 'Catatan dihapus');
  }

  void _changeDrink({
    required WaterRecord? previous,
    required WaterRecord? next,
    required String message,
  }) {
    final drink = (next ?? previous)!;
    final changesWater =
        previous?.category == DrinkCategory.water ||
        next?.category == DrinkCategory.water;
    void apply(WaterRecord? record) {
      setState(() {
        _waterRecords.removeWhere((r) => r.id == drink.id);
        if (record != null) _waterRecords.add(record);
        if (changesWater) _syncPlainWaterLog(drink.time);
      });
      if (previous == null && record != null) {
        _snoozedUntil = null;
        _clearDrinkReminder();
      }
    }

    _applyWithUndo(message, () => apply(next), () => apply(previous));
  }

  void _syncPlainWaterLog(DateTime day) {
    final index = _dailyLogs.indexWhere((log) => sameDay(log.date, day));
    final amount = plainWaterMl(drinksOn(_waterRecords, day));
    if (index >= 0) {
      final log = _dailyLogs[index].copyWith(waterMl: amount);
      if (hasActivity(log)) {
        _dailyLogs[index] = log;
      } else {
        _dailyLogs.removeAt(index);
      }
    } else if (amount > 0) {
      _dailyLogs.add(
        DailyLog(
          date: day,
          waterMl: amount,
          mealsEaten: const [],
          wasteLogged: false,
          noWasteMarked: false,
        ),
      );
    }
  }

  void _setDrinkReminder(HydrationReminder settings) {
    setState(() => _drinkReminder = settings);
    _drinkTimer?.cancel();
    final now = DateTime.now();
    _reminderAnchor =
        drinksOn(_waterRecords, now)
            .where((record) => !record.time.isAfter(now))
            .fold<DateTime?>(null, (latest, record) {
              return latest == null || record.time.isAfter(latest)
                  ? record.time
                  : latest;
            }) ??
        now;
    _snoozedUntil = null;
    _clearDrinkReminder();
    if (settings.enabled) {
      _drinkTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        _checkDrinkReminder();
      });
    }
  }

  void _checkDrinkReminder() {
    final now = DateTime.now();
    final settings = _drinkReminder;
    final score = hydrationScore(drinksOn(_waterRecords, now));
    final goal = _profile.waterTargetMl;
    if (_drinkBanner != null &&
        (!settings.isActiveAt(now) || (settings.smart && score >= goal))) {
      _clearDrinkReminder();
    }
    final anchor = _waterRecords.fold(_reminderAnchor, (latest, drink) {
      return drink.time.isAfter(latest) && !drink.time.isAfter(now)
          ? drink.time
          : latest;
    });
    if (!settings.isDue(
      now: now,
      anchor: anchor,
      score: score,
      goal: goal,
      snoozedUntil: _snoozedUntil,
    )) {
      return;
    }
    _snoozedUntil = null;
    _reminderAnchor = now;
    _clearDrinkReminder();
    if (settings.browser) showDrinkNotification();
    if (settings.sound || settings.alarm) playDrinkSound(alarm: settings.alarm);
    _drinkBanner = ScaffoldMessenger.of(context).showMaterialBanner(
      MaterialBanner(
        leading: const Icon(Icons.notifications_active_outlined),
        content: const Text('Sudah waktunya mencatat minuman.'),
        actions: [
          for (final minutes in [5, 15, 30])
            TextButton(
              onPressed: () => _snoozeDrinkReminder(minutes),
              child: Text('Tunda $minutes mnt'),
            ),
          IconButton(
            onPressed: _clearDrinkReminder,
            icon: const Icon(Icons.close),
            tooltip: 'Tutup pengingat',
          ),
        ],
      ),
    );
  }

  void _snoozeDrinkReminder(int minutes) {
    if (!_drinkReminder.enabled) return;
    _snoozedUntil = DateTime.now().add(Duration(minutes: minutes));
    _clearDrinkReminder();
  }

  void _clearDrinkReminder() {
    _drinkBanner?.close();
    _drinkBanner = null;
    clearDrinkNotification();
  }

  void _handleQuickMarkMealEaten(PlannedMeal plannedMeal) {
    _savePlannedMeal(plannedMeal.copyWith(isEaten: true));
  }

  void _handleQuickLogWaste(
    String itemName,
    String portion,
    int estimatedLoss,
  ) {
    final now = DateTime.now();
    final wasteRecord = WasteRecord(
      id: 'waste_${now.millisecondsSinceEpoch}',
      itemName: itemName,
      portion: portion,
      reason: 'Sisa makanan tak habis',
      estimatedLoss: estimatedLoss,
      date: now,
    );

    _applyWithUndo(
      '✓ Catatan sisa $itemName ($portion) tersimpan! '
      '(-${formatRupiah(estimatedLoss)})',
      () {
        setState(() {
          _wasteRecords.add(wasteRecord);
          _recompute();
        });
      },
      () {
        setState(() {
          _wasteRecords.removeWhere((w) => w.id == wasteRecord.id);
          _recompute();
        });
      },
    );
  }

  void _handleQuickNoWaste() {
    final today = calendarDay(DateTime.now());
    final index = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
    final prevLog = index >= 0 ? _dailyLogs[index] : null;

    _applyWithUndo(
      '🌟 Hebat! Tidak ada sisa makanan hari ini (+1 Streak SDG 12.3)',
      () {
        setState(() {
          final idx = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
          if (idx >= 0) {
            _dailyLogs[idx] = _dailyLogs[idx].copyWith(noWasteMarked: true);
          } else {
            _dailyLogs.add(
              DailyLog(
                date: today,
                waterMl: 0,
                mealsEaten: const [],
                wasteLogged: false,
                noWasteMarked: true,
              ),
            );
          }
          _recompute();
        });
      },
      () {
        setState(() {
          final currentIdx = _dailyLogs.indexWhere(
            (log) => sameDay(log.date, today),
          );
          if (prevLog != null) {
            if (currentIdx >= 0) {
              _dailyLogs[currentIdx] = prevLog;
            }
          } else {
            if (currentIdx >= 0) {
              _dailyLogs[currentIdx] = _dailyLogs[currentIdx].copyWith(
                noWasteMarked: false,
              );
            }
          }
          _recompute();
        });
      },
    );
  }

  void _openQuickLog() {
    final now = DateTime.now();
    final today = calendarDay(now);
    final todayEntries = mealsOnDay(_plan, today);
    final todayWater = plainWaterMl(drinksOn(_waterRecords, today));

    unawaited(
      showQuickLogSheet(
        context,
        dailyWaterTargetMl: _profile.waterTargetMl,
        currentWaterMl: todayWater,
        todayPlannedMeals: todayEntries,
        mealCatalog: _meals,
        onLogWater: _handleLogWater,
        onMarkMealEaten: _handleQuickMarkMealEaten,
        onLogWaste: _handleQuickLogWaste,
        onNoWaste: _handleQuickNoWaste,
        lastWaterMl: _lastWaterMl,
        pantryItems: _pantry,
        onOpenWasteForm: () => setState(() {
          _selectedIndex = 3;
          _airWasteTab = 1;
        }),
      ),
    );
  }

  void _openTab(String route) {
    final index = switch (route) {
      AppRoutes.home => 0,
      AppRoutes.mealPlan => 1,
      AppRoutes.grocery => 2,
      AppRoutes.waterTracker => 3,
      AppRoutes.profile => 4,
      _ => throw ArgumentError.value(route, 'route'),
    };
    setState(() {
      _selectedIndex = index;
      if (route == AppRoutes.waterTracker) _airWasteTab = 0;
    });
  }

  void _openMealDetail(Meal meal) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: AppRoutes.mealDetail, arguments: meal.id),
        builder: (detailContext) => MealDetailScreen(
          meal: meal,
          userAllergies: _profile.allergies,
          onAddToGrocery: _addRecipeGroceries,
          onPlan: (selected, servings) async {
            final result = await showModalBottomSheet<PlannedMeal>(
              context: detailContext,
              isScrollControlled: true,
              showDragHandle: true,
              useSafeArea: true,
              builder: (_) => MealEditorSheet(
                meals: _meals,
                date: calendarDay(DateTime.now()),
                initialMeal: selected,
                initialServings: servings,
                allergies: _profile.allergies,
              ),
            );
            if (result != null && mounted) _savePlannedMeal(result);
          },
        ),
      ),
    );
  }

  void _openCollection() {
    final entries = mealsOnDay(_plan, DateTime.now());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.mealCollection),
        builder: (collectionContext) => MealCollectionScreen(
          entries: entries,
          meals: _meals,
          onOpenMealDetail: _openMealDetail,
          onOpenMealPlan: () {
            Navigator.of(collectionContext).pop();
            _openTab(AppRoutes.mealPlan);
          },
        ),
      ),
    );
  }

  void _updatePantryItem(PantryItem updated, {VoidCallback? onAfterChange}) {
    final index = _pantry.indexWhere((item) => item.id == updated.id);
    if (index < 0) return;
    final previous = _pantry[index];
    _applyWithUndo(
      'Stok ${updated.name} diperbarui',
      () {
        setState(() => _pantry[index] = updated);
        onAfterChange?.call();
      },
      () {
        setState(() {
          final currentIndex = _pantry.indexWhere((p) => p.id == previous.id);
          if (currentIndex != -1) {
            _pantry[currentIndex] = previous;
          }
        });
        onAfterChange?.call();
      },
    );
  }

  void _deletePantryItem(String id, {VoidCallback? onAfterChange}) {
    final index = _pantry.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final removed = _pantry[index];
    _applyWithUndo(
      '${removed.name} dihapus dari Pantry',
      () {
        setState(() => _pantry.removeAt(index));
        onAfterChange?.call();
      },
      () {
        setState(() => _pantry.insert(index.clamp(0, _pantry.length), removed));
        onAfterChange?.call();
      },
    );
  }

  void _openPantry() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.pantry),
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Pantry')),
          body: StatefulBuilder(
            builder: (context, refresh) => PantryScreen(
              items: _pantry,
              onUpdateItem: (updated) => _updatePantryItem(
                updated,
                onAfterChange: () {
                  if (context.mounted) refresh(() {});
                },
              ),
              onDeleteItem: (id) => _deletePantryItem(
                id,
                onAfterChange: () {
                  if (context.mounted) refresh(() {});
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFab() {
    final colors = EditorialTheme.of(context);
    final home = _selectedIndex == 0;
    return FloatingActionButton.extended(
      backgroundColor: home
          ? (colors.dark ? colors.sage : AppColors.quickAction)
          : colors.green,
      foregroundColor: home ? colors.green : colors.background,
      elevation: home ? 0 : 2,
      shape: StadiumBorder(
        side: home
            ? BorderSide(color: colors.green.withAlpha(170))
            : BorderSide.none,
      ),
      icon: Icon(home ? Icons.add : Icons.bolt),
      label: const Text(
        'Catat Cepat',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      onPressed: _openQuickLog,
    );
  }

  List<Widget> _buildScreens() {
    final today = calendarDay(DateTime.now());
    // Current water total for today
    final todayWater = plainWaterMl(drinksOn(_waterRecords, today));

    // Derive weekly plan cost dynamically from single source of truth (_plan & _meals) (FR-04, FR-13)
    final weeklyPlanCost = _weeklyPlanCost(today);

    final mealMap = {for (final meal in _meals) meal.id: meal};
    final todayEntries = mealsOnDay(
      _plan,
      today,
    ).where((entry) => mealMap.containsKey(entry.mealId)).toList();
    final todayMeals = todayEntries
        .map((entry) => mealMap[entry.mealId]!)
        .toList();

    // Reference pantry, waste records, and achievements for child screen
    // integration
    debugPrint(
      'State audit: ${_pantry.length} pantry items, '
      '${_wasteRecords.length} waste records, '
      '${_achievements.length} achievements loaded.',
    );

    return [
      HomeScreen(
        key: _homeKey,
        profile: _profile,
        todayMeals: todayMeals,
        todayEntries: todayEntries,
        pantryItems: _pantry,
        today: today,
        totalWeeklyBudget: _profile.weeklyBudget,
        currentSpent: weeklyPlanCost,
        todayWaterMl: todayWater,
        onOpenCollection: _openCollection,
        onOpenMealPlan: () => _openTab(AppRoutes.mealPlan),
        onOpenMealDetail: _openMealDetail,
        onOpenWater: () => _openTab(AppRoutes.waterTracker),
        onOpenPantry: _openPantry,
        onOpenGrocery: () => _openTab(AppRoutes.grocery),
        onOpenProfile: () => _openTab(AppRoutes.profile),
        onOpenInsight: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: AppRoutes.insight),
            builder: (navContext) => InsightScreen(
              currentSpent: weeklyPlanCost,
              weeklyBudget: _profile.weeklyBudget,
              dailySpent: _dailyPlanCosts(today),
              onBack: () => Navigator.of(navContext).pop(),
            ),
          ),
        ),
      ),
      MealPlanScreen(
        key: _mealPlanKey,
        entries: _plan,
        meals: _meals,
        allergies: _profile.allergies,
        preferences: _profile.mealPreferences,
        onPreferencesChanged: _saveMealPreferences,
        goals: _nutritionGoals,
        nutritionGoalsBuilder: (goals) => NutritionGoalsSheet(goals: goals),
        focus: _nutritionFocus,
        weeklyBudget: _profile.weeklyBudget,
        onSave: _savePlannedMeal,
        onDelete: _deletePlannedMeal,
        onFocusChanged: (focus) => setState(() => _nutritionFocus = focus),
        onGoalsChanged: (goals) {
          final previous = _nutritionGoals;
          _applyWithUndo(
            'Target gizi disimpan',
            () => setState(() => _nutritionGoals = Map.of(goals)),
            () => setState(() => _nutritionGoals = previous),
          );
        },
        onAddToGrocery: _addRecipeGroceries,
      ),
      GroceryScreen(
        items: _grocery,
        weeklyBudget: _profile.weeklyBudget,
        onToggleItem: (id) {
          final index = _grocery.indexWhere((item) => item.id == id);
          if (index != -1) {
            final prev = _grocery[index].isChecked;
            _applyWithUndo(
              !prev ? 'Item belanja dicentang' : 'Item belanja batal dicentang',
              () {
                setState(() {
                  _grocery[index] = _grocery[index].copyWith(isChecked: !prev);
                });
              },
              () {
                setState(() {
                  _grocery[index] = _grocery[index].copyWith(isChecked: prev);
                });
              },
            );
          }
        },
        onAddItem: (item) {
          _applyWithUndo(
            '${item.name} ditambahkan ke daftar belanja',
            () => setState(() => _grocery.add(item)),
            () => setState(() => _grocery.removeWhere((g) => g.id == item.id)),
          );
        },
        onDeleteItem: (id) {
          final index = _grocery.indexWhere((item) => item.id == id);
          if (index == -1) return;
          final removed = _grocery[index];
          _applyWithUndo(
            '${removed.name} dihapus',
            () => setState(() => _grocery.removeAt(index)),
            () => setState(
              () => _grocery.insert(index.clamp(0, _grocery.length), removed),
            ),
          );
        },
        // FR-17: move checked grocery items into the pantry.
        onClearChecked: () {
          final prevGrocery = List<GroceryItem>.from(_grocery);
          final prevPantry = List<PantryItem>.from(_pantry);
          final prevMovedAll = _allGroceriesMovedToPantry;
          final checked = _grocery.where((g) => g.isChecked).toList();
          if (checked.isEmpty) return;
          final movedAllNow =
              prevGrocery.isNotEmpty && checked.length == prevGrocery.length;
          final now = DateTime.now();
          _applyWithUndo(
            '${checked.length} item dipindahkan ke Pantry',
            () => setState(() {
              _grocery.removeWhere((g) => g.isChecked);
              _pantry.addAll(
                checked.map(
                  (g) => PantryItem(
                    id: 'p_${g.id}_${now.millisecondsSinceEpoch}',
                    name: g.name,
                    imageAsset: g.imageAsset,
                    category: 'Lainnya',
                    quantity: g.quantity,
                    minQuantity: 0,
                    unit: g.unit,
                    expiryDate: now.add(const Duration(days: 7)),
                  ),
                ),
              );
              if (movedAllNow) {
                _allGroceriesMovedToPantry = true;
              }
            }),
            () => setState(() {
              _grocery
                ..clear()
                ..addAll(prevGrocery);
              _pantry
                ..clear()
                ..addAll(prevPantry);
              _allGroceriesMovedToPantry = prevMovedAll;
            }),
          );
        },
        pantryView: PantryScreen(
          items: _pantry,
          onUpdateItem: _updatePantryItem,
          onDeleteItem: _deletePantryItem,
        ),
      ),
      _buildAirWaste(
        water: WaterTrackerScreen(
          dailyTargetMl: _profile.waterTargetMl,
          records: _waterRecords,
          onAddDrink: _addDrink,
          onAddCustomDrink: (category, amount, customLabel) =>
              _addDrink(category, amount, customLabel: customLabel),
          onEditDrink: _editDrink,
          onDeleteRecord: _deleteDrink,
          reminder: _drinkReminder,
          onReminderChanged: _setDrinkReminder,
          onGoalChanged: (goal) =>
              _updateProfile(_profile.copyWith(waterTargetMl: goal)),
        ),
        waste: FoodWasteScreen(
          records: _wasteRecords,
          onAddRecord: _addWasteRecord,
          onDeleteRecord: _deleteWasteRecord,
          pantryItems: _pantry,
          recentMeals: todayMeals,
          noWasteMarked: _dailyLogs.any(
            (log) => sameDay(log.date, DateTime.now()) && log.noWasteMarked,
          ),
          onMarkNoWaste: _handleQuickNoWaste,
        ),
      ),
      ProfileScreen(
        profile: _profile,
        onUpdateProfile: _updateProfile,
        onResetData: _resetData,
        onOpenAchievements: _openAchievements,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final today = calendarDay(DateTime.now());
    final currentStreak = evaluateStreak(_dailyLogs, today).streak;
    final screens = _buildScreens();
    final extraTextHeight = MediaQuery.textScalerOf(context).scale(28) - 28;
    final appBarHeight = 64 + (extraTextHeight > 0 ? extraTextHeight : 0.0);

    final colors = EditorialTheme.of(context);
    final isHome = _selectedIndex == 0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            windowSizeFor(constraints.maxWidth) == WindowSize.compact;
        final content = IndexedStack(index: _selectedIndex, children: screens);
        return Scaffold(
          backgroundColor: isHome ? colors.background : null,
          appBar: isHome
              ? null
              : SmartBitesAppBar(
                  height: appBarHeight,
                  subtitle: _titles[_selectedIndex],
                  streakDays: currentStreak,
                  avatarAsset: _profile.avatarAsset,
                  onStreakTap: _openAchievements,
                  onProfileTap: () => _openTab(AppRoutes.profile),
                ),
          body: SafeArea(
            top: !isHome,
            bottom: false,
            child: isCompact
                ? content
                : Row(
                    children: [
                      SafeArea(
                        child: NavigationRail(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: _onItemTapped,
                          labelType: NavigationRailLabelType.all,
                          destinations: _railDestinations,
                        ),
                      ),
                      const VerticalDivider(thickness: 1, width: 1),
                      Expanded(child: content),
                    ],
                  ),
          ),
          bottomNavigationBar: isCompact
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: NavigationBarTheme(
                    data: NavigationBarThemeData(
                      height: 72 + extraTextHeight,
                      backgroundColor: colors.surface,
                      indicatorColor: colors.sage,
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => TextStyle(
                          fontSize: 11,
                          fontWeight: states.contains(WidgetState.selected)
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: states.contains(WidgetState.selected)
                              ? colors.green
                              : colors.muted,
                        ),
                      ),
                      iconTheme: WidgetStateProperty.resolveWith(
                        (states) => IconThemeData(
                          color: states.contains(WidgetState.selected)
                              ? colors.green
                              : colors.muted,
                        ),
                      ),
                    ),
                    child: NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: _onItemTapped,
                      destinations: _destinations,
                    ),
                  ),
                )
              : null,
          floatingActionButtonLocation: isHome
              ? FloatingActionButtonLocation.centerFloat
              : FloatingActionButtonLocation.endFloat,
          floatingActionButton: (_selectedIndex == 1 || _selectedIndex == 2)
              ? null
              : _buildFab(),
        );
      },
    );
  }
}
