// Owner: Louis | FR: FR-02, FR-29, FR-30, FR-35, FR-36, FR-40

import 'dart:async';

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/quantity_rules.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/app_bar.dart';
import 'package:budget_bites/features/achievements/logic/badge_rules.dart';
import 'package:budget_bites/features/achievements/screens/achievements_screen.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/food_waste/screens/food_waste_screen.dart';
import 'package:budget_bites/features/grocery/logic/recipe_grocery_estimates.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/screens/grocery_screen.dart';
import 'package:budget_bites/features/grocery/widgets/grocery_expiry_sheet.dart';
import 'package:budget_bites/features/home/screens/home_screen.dart';
import 'package:budget_bites/features/home/widgets/quick_log_sheet.dart';
import 'package:budget_bites/features/hydration/logic/hydration.dart';
import 'package:budget_bites/features/hydration/models/hydration_reminder.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/hydration/screens/hydration_settings_screen.dart';
import 'package:budget_bites/features/hydration/screens/water_tracker_screen.dart';
import 'package:budget_bites/features/hydration/services/hydration_notifications.dart';
import 'package:budget_bites/features/insights/logic/streak_logic.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/insights/screens/insight_screen.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/screens/meal_plan_screen.dart';
import 'package:budget_bites/features/meals/widgets/meal_editor_sheet.dart';
import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/logic/pantry_stock_values.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:budget_bites/features/profile/screens/profile_screen.dart';
import 'package:budget_bites/features/profile/widgets/nutrition_goals_sheet.dart';
import 'package:budget_bites/features/scanning/widgets/photo_scan_sheet.dart';
import 'package:budget_bites/navigation/data/mock_data.dart';
import 'package:budget_bites/navigation/data/scan_catalog.dart';
import 'package:budget_bites/navigation/services/local_storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Periode input anggaran numerik (harian atau mingguan) untuk kontrak Profil.
enum BudgetPeriod { daily, weekly }

/// Callback validasi input anggaran numerik. Mengembalikan `true` jika valid.
typedef UpdateBudgetCallback = bool Function(
  int amountRupiah, {
  BudgetPeriod period,
});

/// Input transfer item dari Belanja ke Pantry dengan tanggal kedaluwarsa.
class GroceryTransferInput {
  const GroceryTransferInput({
    required this.item,
    required this.expiryDate,
    this.category = 'Lainnya',
  });

  final GroceryItem item;
  final DateTime expiryDate;
  final String category;
}

typedef MoveGroceriesToPantryCallback = void Function(
  List<GroceryTransferInput> transfers,
);

typedef RestockSuggestionCallback = void Function(
  List<PantryItem> depletedItems,
);

/// Single source of truth for all shared application data (FR-02, FR-29).
class MainNavigation extends StatefulWidget {
  const MainNavigation({
    super.key,
    this.initialIndex = 0,
    this.onThemeModeChanged,
    this.userName = 'Rani',
    this.userEmail = '',
    this.onLogout,
    this.storageService = const LocalStorageService(),
    this.clock,
  });

  static const int maxWeeklyBudget = AppConstants.maxWeeklyBudget;

  final int initialIndex;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final String userName;
  final String userEmail;
  final VoidCallback? onLogout;
  final LocalStorageService storageService;
  final DateTime Function()? clock;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  late int _selectedIndex;
  late String _lastObservedDateKey;
  final ValueNotifier<int> _stateRevision = ValueNotifier<int>(0);

  // Single source of truth parent state variables
  late UserProfile _profile;
  late List<Meal> _meals;
  late List<PlannedMeal> _plan;
  final GlobalKey _homeKey = GlobalKey(debugLabel: 'home-dashboard');
  final GlobalKey _mealPlanKey = GlobalKey(debugLabel: 'meal-planner');
  Map<Nutrient, double> _nutritionGoals = {};
  NutritionFocus _nutritionFocus = NutritionFocus.general;
  late List<GroceryItem> _grocery;
  Map<String, int> _grocerySpending = {};
  late List<PantryItem> _pantry;
  final Map<String, Map<String, double>> _mealStockDeductions = {};
  late List<WaterRecord> _waterRecords;
  int _drinkSequence = 0;
  int _lastWaterMl = 250;
  HydrationReminder _drinkReminder = const HydrationReminder();
  Timer? _drinkTimer;
  late DateTime _reminderAnchor;
  DateTime? _snoozedUntil;
  late final VoidCallback _stopDrinkSnoozeListener;
  ScaffoldFeatureController<MaterialBanner, MaterialBannerClosedReason>?
  _drinkBanner;
  late List<WasteRecord> _wasteRecords;
  late List<DailyLog> _dailyLogs;
  List<ExternalMealLog> _externalMeals = [];
  List<PantryItem> _restockSuggestions = [];
  bool _hasUserMutatedBeforeHydrate = false;

  DateTime _now() => widget.clock?.call() ?? DateTime.now();

  static const List<String> _titles = ['Beranda', 'Menu', 'Belanja', 'Profil'];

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
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: Text('Profil'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedIndex = widget.initialIndex.clamp(0, _destinations.length - 1);
    _lastObservedDateKey = dateOnly(_now());
    _seedInitialState();
    _reminderAnchor = _now();
    _stopDrinkSnoozeListener = listenForDrinkSnooze(_snoozeDrinkReminder);
    unawaited(_hydrateFromStorage());
  }

  void _seedInitialState() {
    final now = _now();
    _profile = mockUserProfile;
    _nutritionFocus = NutritionFocus.general;
    _nutritionGoals = {};
    _meals = List<Meal>.from(mockMeals);
    _pantry = List<PantryItem>.from(mockPantryItems);
    _plan = adaptPlanToProfile(
      seedMealPlan(now, mockWeekPlan, mockEaten),
      _meals,
      _profile.allergies,
      _profile.planningPreferences,
      pantry: _pantry,
      pantryAsOf: now,
      focus: _nutritionFocus,
    );
    _plan = _completeCurrentWeek(_plan, _profile);
    _mealStockDeductions.clear();
    _restockSuggestions = [];
    _grocery = List<GroceryItem>.from(mockGroceryItems);
    _grocerySpending = {};
    _waterRecords = List<WaterRecord>.from(mockWaterRecords);
    _wasteRecords = List<WasteRecord>.from(mockWasteRecords);
    _externalMeals = [];
    _dailyLogs = buildMockDailyLogs(now);
    _lastWaterMl = 250;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final currentKey = dateOnly(_now());
      if (currentKey != _lastObservedDateKey) {
        setState(() {
          _lastObservedDateKey = currentKey;
          _recompute();
        });
        _notifyStateChanged();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _drinkTimer?.cancel();
    _stopDrinkSnoozeListener();
    _stateRevision.dispose();
    if (_drinkReminder.enabled) clearDrinkNotification();
    super.dispose();
  }

  AppStateSnapshot _snapshot() => AppStateSnapshot(
    profile: _profile,
    plan: _plan,
    grocery: _grocery,
    grocerySpending: _grocerySpending,
    pantry: _pantry,
    waterRecords: _waterRecords,
    wasteRecords: _wasteRecords,
    dailyLogs: _dailyLogs,
    externalMeals: _externalMeals,
    lastWaterMl: _lastWaterMl,
    nutritionFocus: _nutritionFocus,
    nutritionGoals: _nutritionGoals,
  );

  void _notifyStateChanged({bool persist = true}) {
    _stateRevision.value++;
    if (persist) {
      _hasUserMutatedBeforeHydrate = true;
      unawaited(widget.storageService.saveState(_snapshot()));
    }
  }

  Future<void> _hydrateFromStorage() async {
    final result = await widget.storageService.loadState();
    if (!mounted) return;

    if (result.recoveredFromCorruption) {
      unawaited(widget.storageService.saveState(_snapshot()));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Data tersimpan tidak terbaca dan dipulihkan ke data demo.',
          ),
        ),
      );
      return;
    }

    final snapshot = result.snapshot;
    if (snapshot == null || _hasUserMutatedBeforeHydrate) return;

    final previousDarkMode = _profile.darkMode;
    setState(() {
      _profile = snapshot.profile;
      _plan = List<PlannedMeal>.from(snapshot.plan);
      _grocery = [
        for (final item in snapshot.grocery)
          if (item.id.startsWith('recipe_'))
            estimateRecipeGrocery(item, mockGroceryItems)
          else
            item,
      ];
      _grocerySpending = Map<String, int>.from(snapshot.grocerySpending);
      _pantry = [
        for (final item in snapshot.pantry)
          item.copyWith(unitPrice: _pantryUnitPrice(item)),
      ];
      _waterRecords = List<WaterRecord>.from(snapshot.waterRecords);
      _wasteRecords = List<WasteRecord>.from(snapshot.wasteRecords);
      _dailyLogs = List<DailyLog>.from(snapshot.dailyLogs);
      _externalMeals = List<ExternalMealLog>.from(snapshot.externalMeals);
      _lastWaterMl = snapshot.lastWaterMl;
      _nutritionFocus = snapshot.nutritionFocus;
      _nutritionGoals = Map<Nutrient, double>.from(snapshot.nutritionGoals);
      _recompute();
    });
    _stateRevision.value++;

    if (snapshot.profile.darkMode != previousDarkMode) {
      widget.onThemeModeChanged?.call(
        snapshot.profile.darkMode ? ThemeMode.dark : ThemeMode.light,
      );
    }
  }

  void _syncMealLog(DateTime date) {
    final day = calendarDay(date);
    final eatenIds = mealsOnDay(
      _plan,
      day,
    ).where((e) => e.isEaten).map((e) => e.mealId).toList();
    final dayExternal = _externalMeals
        .where((e) => sameDay(e.date, day))
        .toList();
    final index = _dailyLogs.indexWhere((log) => sameDay(log.date, day));
    if (index < 0) {
      if (eatenIds.isNotEmpty || dayExternal.isNotEmpty) {
        _dailyLogs.add(
          DailyLog(
            date: day,
            waterMl: 0,
            mealsEaten: eatenIds,
            wasteLogged: false,
            noWasteMarked: false,
            externalMealsCount: dayExternal.length,
            externalSpend: dayExternal.fold<int>(0, (s, e) => s + e.cost),
          ),
        );
      }
      return;
    }
    final updated = _dailyLogs[index].copyWith(
      mealsEaten: eatenIds,
      externalMealsCount: dayExternal.length,
      externalSpend: dayExternal.fold<int>(0, (s, e) => s + e.cost),
    );
    if (!hasActivity(updated)) {
      _dailyLogs.removeAt(index);
    } else {
      _dailyLogs[index] = updated;
    }
  }

  /// Memperbarui catatan [DailyLog] hari ini dari sumber data utama.
  void _recompute() {
    final today = calendarDay(_now());
    final todayWater = plainWaterMl(drinksOn(_waterRecords, today));
    final todayEatenIds = mealsOnDay(
      _plan,
      today,
    ).where((m) => m.isEaten).map((m) => m.mealId).toList();
    final todayWaste = _wasteRecords.any((w) => sameDay(w.date, today));
    final todayExternal = _externalMeals
        .where((e) => sameDay(e.date, today))
        .toList();
    final externalCount = todayExternal.length;
    final externalSpend = todayExternal.fold<int>(0, (s, e) => s + e.cost);

    final idx = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
    final noWaste = idx >= 0 && _dailyLogs[idx].noWasteMarked;

    final updatedLog = DailyLog(
      date: today,
      waterMl: todayWater,
      mealsEaten: todayEatenIds,
      wasteLogged: todayWaste,
      noWasteMarked: !todayWaste && noWaste,
      externalMealsCount: externalCount,
      externalSpend: externalSpend,
    );

    if (hasActivity(updatedLog)) {
      if (idx >= 0) {
        _dailyLogs[idx] = updatedLog;
      } else {
        _dailyLogs.add(updatedLog);
      }
    } else if (idx >= 0) {
      _dailyLogs.removeAt(idx);
    }
  }

  void _savePlannedMeal(PlannedMeal entry) {
    if (!_meals.any((meal) => meal.id == entry.mealId) ||
        !entry.servings.isFinite ||
        entry.servings < AppConstants.minMealServings ||
        entry.servings > AppConstants.maxMealServings ||
        (entry.isEaten &&
            calendarDay(entry.scheduledAt).isAfter(calendarDay(_now())))) {
      return;
    }
    final index = _plan.indexWhere((item) => item.id == entry.id);
    final previous = index < 0 ? null : _plan[index];
    if (previous != null &&
        previous.mealId == entry.mealId &&
        previous.scheduledAt == entry.scheduledAt &&
        previous.servings == entry.servings &&
        previous.isEaten == entry.isEaten) {
      return;
    }
    final meal = _meals.firstWhere((meal) => meal.id == entry.mealId);
    if (!entry.isEaten &&
        (!_profile.planningPreferences.matches(meal) ||
            matchesAllergy(meal, _profile.allergies))) {
      if (previous?.isEaten == true && previous!.mealId == entry.mealId) {
        final replacement = adaptPlanToProfile(
          [entry],
          _meals,
          _profile.allergies,
          _profile.planningPreferences,
          pantry: _pantry,
          pantryAsOf: _now(),
          focus: _nutritionFocus,
        );
        _changeMealEntry(
          previous,
          replacement.firstOrNull,
          'Catatan makan dibatalkan',
        );
      }
      return;
    }
    _changeMealEntry(
      previous,
      entry,
      entry.isEaten ? 'Menu dicatat dimakan' : 'Rencana menu disimpan',
    );
  }

  void _changeMealEntry(
    PlannedMeal? previous,
    PlannedMeal? next,
    String message,
  ) {
    final id = (next ?? previous!).id;
    final previousPlan = List<PlannedMeal>.of(_plan);
    final previousPantry = List<PantryItem>.of(_pantry);
    final previousSuggestions = List<PantryItem>.of(_restockSuggestions);
    final previousReceipt = _mealStockDeductions[id];
    final changed =
        previous?.isEaten != next?.isEaten ||
        previous?.mealId != next?.mealId ||
        previous?.servings != next?.servings;
    var updatedPantry = previousPantry;
    var updatedReceipt = previousReceipt;
    var newlyDepleted = const <PantryItem>[];
    if (changed) {
      if (previousReceipt != null) {
        updatedPantry = restoreMealStock(updatedPantry, previousReceipt);
      }
      updatedReceipt = null;
      if (next?.isEaten == true &&
          (previous?.isEaten != true || previousReceipt != null)) {
        final meal = _meals.firstWhere((meal) => meal.id == next!.mealId);
        final consumed = consumeMealStock(
          meal,
          next!.servings,
          updatedPantry,
          _now(),
        );
        updatedPantry = consumed.pantry;
        updatedReceipt = consumed.deductions;
        if (updatedReceipt.isNotEmpty) {
          final previousById = {for (final p in previousPantry) p.id: p};
          newlyDepleted = [
            for (final item in updatedPantry)
              if (updatedReceipt.containsKey(item.id) &&
                  (previousById[item.id]?.quantity ?? 0) >
                      (item.minQuantity > 0 ? item.minQuantity : 0) &&
                  item.quantity <=
                      (item.minQuantity > 0 ? item.minQuantity : 0))
                item,
          ];
        }
      }
    }
    final stockChanged =
        changed &&
        ((previousReceipt?.isNotEmpty ?? false) ||
            (updatedReceipt?.isNotEmpty ?? false));
    void setReceipt(Map<String, double>? receipt) {
      if (receipt == null) {
        _mealStockDeductions.remove(id);
      } else {
        _mealStockDeductions[id] = receipt;
      }
    }

    void syncLogs() {
      if (previous != null) _syncMealLog(previous.scheduledAt);
      if (next != null &&
          (previous == null ||
              !sameDay(previous.scheduledAt, next.scheduledAt))) {
        _syncMealLog(next.scheduledAt);
      }
      _recompute();
    }

    _applyWithUndo(
      message,
      () {
        setState(() {
          _plan.removeWhere((item) => item.id == id);
          if (next != null) _plan.add(next);
          _pantry = updatedPantry;
          if (newlyDepleted.isNotEmpty) {
            final existingIds = _restockSuggestions.map((e) => e.id).toSet();
            _restockSuggestions = [
              ..._restockSuggestions,
              for (final item in newlyDepleted)
                if (!existingIds.contains(item.id)) item,
            ];
          }
          setReceipt(updatedReceipt);
          if (stockChanged) {
            _refreshPlanFromPantry(fillMissing: false, preserveEntryId: id);
          }
          syncLogs();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _plan = previousPlan;
          _pantry = previousPantry;
          _restockSuggestions = previousSuggestions;
          setReceipt(previousReceipt);
          syncLogs();
        });
        _notifyStateChanged();
      },
    );
  }

  /// Menambahkan bahan pantry yang menipis/habis ke daftar belanja (Undo-safe).
  void _addRestockItemsToGrocery(List<PantryItem> depletedItems) {
    if (depletedItems.isEmpty) return;
    final existingUncheckedNames = _grocery
        .where((g) => !g.isChecked)
        .map((g) => g.name.trim().toLowerCase())
        .toSet();
    final now = _now();
    final newItems = <GroceryItem>[];
    for (var i = 0; i < depletedItems.length; i++) {
      final item = depletedItems[i];
      if (existingUncheckedNames.contains(item.name.trim().toLowerCase())) {
        continue;
      }
      newItems.add(
        GroceryItem(
          id: 'restock_${item.id}_${now.microsecondsSinceEpoch}_$i',
          name: item.name,
          quantity: item.minQuantity > 0 ? item.minQuantity : 1,
          unit: item.unit,
          price:
              (_pantryUnitPrice(item) *
                      (item.minQuantity > 0 ? item.minQuantity : 1))
                  .round(),
          imageAsset: item.imageAsset,
        ),
      );
    }
    final clearedIds = depletedItems.map((e) => e.id).toSet();
    final prevSuggestions = List<PantryItem>.from(_restockSuggestions);
    final addedIds = newItems.map((g) => g.id).toSet();

    if (newItems.isEmpty) {
      setState(() {
        _restockSuggestions = _restockSuggestions
            .where((e) => !clearedIds.contains(e.id))
            .toList();
      });
      return;
    }

    _applyWithUndo(
      '${newItems.length} bahan menipis ditambahkan ke belanja',
      () {
        setState(() {
          _grocery.addAll(newItems);
          _restockSuggestions = _restockSuggestions
              .where((e) => !clearedIds.contains(e.id))
              .toList();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _grocery.removeWhere((g) => addedIds.contains(g.id));
          _restockSuggestions = prevSuggestions;
        });
        _notifyStateChanged();
      },
    );
  }

  void _dismissRestockSuggestions() {
    if (_restockSuggestions.isEmpty) return;
    setState(() => _restockSuggestions = []);
  }

  DateTime _defaultExpiryForGrocery(GroceryItem item) {
    final today = calendarDay(_now());
    final days = suggestedExpiryDaysForIngredient(item.name);
    return DateTime(today.year, today.month, today.day + days);
  }

  Future<void> _handleConfirmGroceryCheckout(List<GroceryItem> checked) async {
    if (checked.isEmpty) return;
    final today = calendarDay(_now());
    final selectedExpiries = await showGroceryExpirySheet(
      context,
      items: checked,
      today: today,
      initialExpiryFor: _defaultExpiryForGrocery,
    );
    if (!mounted || selectedExpiries == null) return;
    _moveGroceriesToPantry([
      for (final g in checked)
        GroceryTransferInput(
          item: g,
          expiryDate: selectedExpiries[g.id] ?? _defaultExpiryForGrocery(g),
          category: scanIngredientCategory(g.name),
        ),
    ]);
  }

  /// Kontrak upgrade Belanja -> Pantry dengan `expiryDate` dan `category`.
  void _moveGroceriesToPantry(List<GroceryTransferInput> transfers) {
    if (transfers.isEmpty) return;
    final prevGrocery = List<GroceryItem>.from(_grocery);
    final prevPantry = List<PantryItem>.from(_pantry);
    final prevPlan = List<PlannedMeal>.from(_plan);
    final transferIds = transfers.map((t) => t.item.id).toSet();
    final now = _now();
    final weekKey = dateOnly(mondayOf(now));
    final previousSpend = _grocerySpending[weekKey] ?? 0;
    final cost = transfers.fold<int>(0, (sum, t) => sum + t.item.price);
    final pantryIds = _pantry.map((item) => item.id).toSet();
    final additions = <PantryItem>[];
    for (final transfer in transfers) {
      final item = transfer.item;
      final baseId = 'p_${item.id}_${now.millisecondsSinceEpoch}';
      var id = baseId;
      var suffix = 1;
      while (!pantryIds.add(id)) {
        id = '${baseId}_${suffix++}';
      }
      additions.add(
        PantryItem(
          id: id,
          name: item.name,
          imageAsset: item.imageAsset,
          category: transfer.category,
          quantity: item.quantity,
          minQuantity: 0,
          unit: item.unit,
          unitPrice: item.quantity > 0 ? item.price / item.quantity : 0,
          expiryDate: transfer.expiryDate,
        ),
      );
    }
    _applyWithUndo(
      '${transfers.length} item dipindahkan ke Pantry',
      () {
        setState(() {
          _grocery.removeWhere((g) => transferIds.contains(g.id));
          _grocerySpending[weekKey] = previousSpend + cost;
          _pantry.addAll(additions);
          _refreshPlanFromPantry();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _grocery
            ..clear()
            ..addAll(prevGrocery);
          _pantry
            ..clear()
            ..addAll(prevPantry);
          _plan = prevPlan;
          _grocerySpending[weekKey] = previousSpend;
        });
        _notifyStateChanged();
      },
    );
  }

  void _deletePlannedMeal(String id) {
    final index = _plan.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final previous = _plan[index];
    _changeMealEntry(previous, null, 'Menu dihapus dari rencana');
  }

  void _addRecipeGroceries(Meal meal, double servings) {
    final prefix = 'recipe_${_now().microsecondsSinceEpoch}';
    final items = recipeGroceries(
      meal,
      servings,
      prefix,
    ).map((item) => estimateRecipeGrocery(item, mockGroceryItems)).toList();
    if (items.isEmpty) return;
    final ids = items.map((item) => item.id).toSet();
    _applyWithUndo(
      'Bahan ditambahkan ke belanja',
      () {
        setState(() => _grocery.addAll(items));
        _notifyStateChanged();
      },
      () {
        setState(() => _grocery.removeWhere((item) => ids.contains(item.id)));
        _notifyStateChanged();
      },
    );
  }

  bool _sameFoodProfile(UserProfile a, UserProfile b) =>
      listEquals(a.allergies, b.allergies) &&
      listEquals(a.preferences, b.preferences) &&
      a.mealPreferences.diet == b.mealPreferences.diet &&
      a.mealPreferences.maxPrice == b.mealPreferences.maxPrice &&
      a.mealPreferences.maxCookMinutes == b.mealPreferences.maxCookMinutes;

  List<PlannedMeal> _completeCurrentWeek(
    List<PlannedMeal> entries,
    UserProfile profile, {
    DateTime? fromDate,
  }) => completeWeeklyPlan(
    entries,
    _meals,
    profile.allergies,
    profile.planningPreferences,
    _now(),
    pantry: _pantry,
    fromDate: fromDate,
    focus: _nutritionFocus,
  );

  /// Kontrak validasi input anggaran numerik (harian atau mingguan).
  // ignore: unused_element
  bool _updateBudget(
    int amountRupiah, {
    BudgetPeriod period = BudgetPeriod.weekly,
  }) {
    if (amountRupiah <= 0) return false;
    final weekly = period == BudgetPeriod.daily
        ? amountRupiah * AppConstants.daysPerWeek
        : amountRupiah;
    if (weekly <= 0 || weekly > MainNavigation.maxWeeklyBudget) return false;
    _updateProfile(_profile.copyWith(weeklyBudget: weekly));
    return true;
  }

  void _updateProfile(UserProfile profile) {
    final sanitizedBudget = profile.weeklyBudget.clamp(
      0,
      MainNavigation.maxWeeklyBudget,
    );
    final sanitizedProfile = sanitizedBudget == profile.weeklyBudget
        ? profile
        : profile.copyWith(weeklyBudget: sanitizedBudget);
    final previous = _profile;
    final previousPlan = List<PlannedMeal>.of(_plan);
    final foodChanged = !_sameFoodProfile(previous, sanitizedProfile);
    final updatedPlan = foodChanged
        ? _completeCurrentWeek(
            adaptPlanToProfile(
              _plan,
              _meals,
              sanitizedProfile.allergies,
              sanitizedProfile.planningPreferences,
              pantry: _pantry,
              pantryAsOf: _now(),
              focus: _nutritionFocus,
            ),
            sanitizedProfile,
          )
        : _plan;
    _applyWithUndo(
      'Preferensi profil disimpan',
      () {
        setState(() {
          _profile = sanitizedProfile;
          if (foodChanged) _plan = updatedPlan;
          _recompute();
        });
        _notifyStateChanged();
        if (sanitizedProfile.darkMode != previous.darkMode) {
          widget.onThemeModeChanged?.call(
            sanitizedProfile.darkMode ? ThemeMode.dark : ThemeMode.light,
          );
        }
      },
      () {
        setState(() {
          _profile = previous;
          if (foodChanged) _plan = previousPlan;
          _recompute();
        });
        _notifyStateChanged();
        if (sanitizedProfile.darkMode != previous.darkMode) {
          widget.onThemeModeChanged?.call(
            previous.darkMode ? ThemeMode.dark : ThemeMode.light,
          );
        }
      },
    );
  }

  void _handleLogExternalMeal(
    String name,
    int cost, {
    String? replacedPlannedMealId,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || cost <= 0) return;

    final today = calendarDay(_now());
    final previousExternal = List<ExternalMealLog>.from(_externalMeals);
    final previousLogs = List<DailyLog>.from(_dailyLogs);
    final entry = ExternalMealLog(
      id: 'ext_${_now().microsecondsSinceEpoch}',
      name: trimmedName,
      cost: cost,
      date: today,
      replacedPlannedMealId: replacedPlannedMealId,
    );

    final message = replacedPlannedMealId != null
        ? 'Menu diganti dengan $trimmedName (${formatRupiah(cost)})'
        : 'Jajan $trimmedName (${formatRupiah(cost)}) dicatat';

    _applyWithUndo(
      message,
      () {
        setState(() {
          if (replacedPlannedMealId != null) {
            _externalMeals.removeWhere(
              (item) =>
                  sameDay(item.date, today) &&
                  item.replacedPlannedMealId == replacedPlannedMealId,
            );
          }
          _externalMeals.add(entry);
          _recompute();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _externalMeals = previousExternal;
          _dailyLogs = previousLogs;
        });
        _notifyStateChanged();
      },
    );
  }

  void _deleteExternalMeal(String id) {
    final index = _externalMeals.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final removed = _externalMeals[index];
    final previousLogs = List<DailyLog>.from(_dailyLogs);
    _applyWithUndo(
      'Catatan ${removed.name} dihapus',
      () {
        setState(() {
          _externalMeals.removeAt(index);
          _recompute();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _externalMeals.insert(index.clamp(0, _externalMeals.length), removed);
          _dailyLogs = previousLogs;
        });
        _notifyStateChanged();
      },
    );
  }

  void _addWasteRecord(
    WasteRecord record, {
    String? pantryName,
    String? pantryItemId,
    double? quantity,
    String? message,
  }) {
    final now = _now();
    final previousPantry = List<PantryItem>.of(_pantry);
    final previousWaste = List<WasteRecord>.of(_wasteRecords);
    final previousPlan = List<PlannedMeal>.of(_plan);
    final previousLogs = List<DailyLog>.of(_dailyLogs);
    final previousRestock = List<PantryItem>.of(_restockSuggestions);

    PantryItem? currentItem;
    double? remainingQuantity;

    if (pantryItemId != null) {
      currentItem = _pantry
          .where((item) => item.id == pantryItemId)
          .firstOrNull;

      if (currentItem == null) {
        throw StateError('Bahan pantry tidak ditemukan');
      }

      if (quantity == null ||
          !QuantityRules.isValid(
            currentItem.unit,
            quantity,
            maximum: currentItem.quantity,
          )) {
        throw ArgumentError('Jumlah bahan terbuang tidak valid');
      }

      remainingQuantity = double.parse(
        (currentItem.quantity - quantity).toStringAsFixed(3),
      );
    }

    // Jangan menggunakan estimasi kerugian untuk
    // menentukan kuantitas bahan yang dibuang.
    final item = currentItem;
    final remaining = remainingQuantity;

    final notificationMessage =
        message ?? '${record.itemName} berhasil dicatat';

    _applyWithUndo(
      notificationMessage,
      () {
        setState(() {
          var pantryChanged = false;
          if (item != null && remaining != null) {
            final index = _pantry.indexWhere(
              (ingredient) => ingredient.id == item.id,
            );

            if (index == -1) {
              throw StateError('Bahan pantry tidak ditemukan');
            }

            if (remaining <= 0) {
              _pantry.removeAt(index);

              _restockSuggestions.removeWhere(
                (ingredient) => ingredient.id == item.id,
              );
            } else {
              _pantry[index] = item.copyWith(
                quantity: remaining,
                unitPrice: _pantryUnitPrice(item),
              );
            }
            pantryChanged = true;
          } else if (pantryName != null) {
            final key = pantryName.trim().toLowerCase();
            if (WastePortions.all.contains(record.portion)) {
              final fraction = WastePortions.fractionOf(record.portion);
              _pantry = [
                for (final stock in _pantry)
                  if (stock.name.trim().toLowerCase() != key)
                    stock
                  else if (fraction < 1)
                    stock.copyWith(quantity: stock.quantity * (1 - fraction)),
              ];
            } else {
              final metric = _parseWasteMetric(record.portion);
              var remainingToDeduct = metric?.qty ?? 0;
              final nextPantry = <PantryItem>[];
              for (final stock in _pantry) {
                if (metric != null &&
                    remainingToDeduct > 0 &&
                    stock.name.trim().toLowerCase() == key &&
                    stock.unit.trim().toLowerCase() == metric.unit &&
                    stock.quantity.isFinite &&
                    stock.quantity > 0) {
                  if (stock.quantity > remainingToDeduct) {
                    nextPantry.add(
                      stock.copyWith(
                        quantity: double.parse(
                          (stock.quantity - remainingToDeduct).toStringAsFixed(
                            3,
                          ),
                        ),
                      ),
                    );
                    remainingToDeduct = 0;
                  } else {
                    remainingToDeduct = double.parse(
                      (remainingToDeduct - stock.quantity).toStringAsFixed(3),
                    );
                  }
                } else {
                  nextPantry.add(stock);
                }
              }
              _pantry = nextPantry;
            }
            pantryChanged = true;
          }
          _wasteRecords.add(record);
          final logIndex = _dailyLogs.indexWhere(
            (log) => sameDay(log.date, now),
          );

          if (logIndex >= 0) {
            _dailyLogs[logIndex] = _dailyLogs[logIndex].copyWith(
              noWasteMarked: false,
            );
          }
          if (pantryChanged) {
            _refreshPlanFromPantry(fillMissing: false);
          }
          _recompute();
        });

        _notifyStateChanged();
      },
      () {
        setState(() {
          _pantry = previousPantry;
          _wasteRecords = previousWaste;
          _plan = previousPlan;
          _dailyLogs = previousLogs;
          _restockSuggestions = previousRestock;
        });

        _notifyStateChanged();
      },
    );
  }

  void _deleteWasteRecord(String id) {
    final index = _wasteRecords.indexWhere((record) => record.id == id);
    if (index < 0) return;
    final removed = _wasteRecords[index];
    _applyWithUndo(
      'Catatan sisa makanan dihapus',
      () {
        setState(() {
          _wasteRecords.removeAt(index);
          _recompute();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _wasteRecords.insert(index.clamp(0, _wasteRecords.length), removed);
          _recompute();
        });
        _notifyStateChanged();
      },
    );
  }

  void _resetData() {
    final previousDarkMode = _profile.darkMode;
    _setDrinkReminder(const HydrationReminder());
    setState(_seedInitialState);
    _notifyStateChanged();
    if (previousDarkMode != mockUserProfile.darkMode) {
      widget.onThemeModeChanged?.call(
        mockUserProfile.darkMode ? ThemeMode.dark : ThemeMode.light,
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data demo berhasil dikembalikan.')),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final onLogout = widget.onLogout;
    if (onLogout == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Data menu, budget, dan catatanmu akan tetap tersimpan '
          'di perangkat ini',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      onLogout();
    }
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

  void _openAchievements() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (navContext) => ValueListenableBuilder<int>(
          valueListenable: _stateRevision,
          builder: (_, _, _) {
            final today = calendarDay(_now());
            final achievements = BadgeRules.evaluate(
              logs: _dailyLogs,
              waterTargetMl: _profile.waterTargetMl,
              weekPlan: _currentWeekPlan(today),
              meals: _meals,
              weeklyBudget: _profile.weeklyBudget,
              grocery: _grocery,
            );
            return AchievementsScreen(
              achievements: achievements,
              currentStreak: evaluateStreak(_dailyLogs, today).streak,
              onBack: () => Navigator.of(navContext).pop(),
            );
          },
        ),
      ),
    );
  }

  void _openWaterTracker() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.waterTracker),
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Air Minum')),
          body: SafeArea(
            top: false,
            child: ValueListenableBuilder<int>(
              valueListenable: _stateRevision,
              builder: (_, _, _) => WaterTrackerScreen(
                dailyTargetMl: _profile.waterTargetMl,
                records: _waterRecords,
                onAddDrink: _addDrink,
                onScan: _scanDrink,
                onEditDrink: _editDrink,
                onDeleteRecord: _deleteDrink,
                reminder: _drinkReminder,
                onReminderChanged: _setDrinkReminder,
                onGoalChanged: (goal) =>
                    _updateProfile(_profile.copyWith(waterTargetMl: goal)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openFoodWaste() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.foodWaste),
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Sisa Makanan')),
          body: SafeArea(
            top: false,
            child: ValueListenableBuilder<int>(
              valueListenable: _stateRevision,
              builder: (_, _, _) {
                final today = calendarDay(_now());
                final mealMap = {for (final meal in _meals) meal.id: meal};
                final todayMeals = mealsOnDay(_plan, today)
                    .where((entry) => mealMap.containsKey(entry.mealId))
                    .map((entry) => mealMap[entry.mealId]!)
                    .toList();
                return FoodWasteScreen(
                  records: _wasteRecords,
                  onAddRecord: _addWasteRecord,
                  onAddPantryRecord: (record, name) =>
                      _addWasteRecord(record, pantryName: name),
                  onManagePantry: () =>
                      _openPantry(expiryFilter: PantryExpiryFilter.expired),
                  onScan: _scanWaste,
                  onDeleteRecord: _deleteWasteRecord,
                  pantryItems: _pantryWithPrices(),
                  recentMeals: todayMeals,
                  now: _now(),
                  noWasteMarked: _dailyLogs.any(
                    (log) => sameDay(log.date, today) && log.noWasteMarked,
                  ),
                  onMarkNoWaste: _handleQuickNoWaste,
                  onAddPantryQuantityRecord:
                      (record, pantryItemId, quantity) async {
                        _addWasteRecord(
                          record,
                          pantryItemId: pantryItemId,
                          quantity: quantity,
                        );
                      },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleDiscardItem(
    PantryItem item, {
    required bool buyAgain,
  }) async {
    final now = _now();

    final currentItem = _pantry
        .where((ingredient) => ingredient.id == item.id)
        .firstOrNull;

    if (currentItem == null ||
        currentItem.quantity <= 0 ||
        expiryDays(currentItem.expiryDate, now) >= 0) {
      throw StateError('Bahan tidak tersedia atau belum kedaluwarsa.');
    }

    final previousPantry = List<PantryItem>.of(_pantry);
    final previousGrocery = List<GroceryItem>.of(_grocery);
    final previousWaste = List<WasteRecord>.of(_wasteRecords);
    final previousPlan = List<PlannedMeal>.of(_plan);
    final previousLogs = List<DailyLog>.of(_dailyLogs);
    final previousRestock = List<PantryItem>.of(_restockSuggestions);

    final unitPrice = _pantryUnitPrice(currentItem);

    final estimatedLoss = (unitPrice * currentItem.quantity).round();

    final quantityText =
        currentItem.quantity == currentItem.quantity.roundToDouble()
        ? currentItem.quantity.toInt().toString()
        : currentItem.quantity.toStringAsFixed(2);

    final wasteRecord = WasteRecord(
      id: 'waste_expired_${currentItem.id}_${now.microsecondsSinceEpoch}',
      itemName: currentItem.name,
      portion: '$quantityText ${currentItem.unit}',
      reason: 'Bahan kedaluwarsa',
      estimatedLoss: estimatedLoss,
      date: now,
    );

    final alreadyInGrocery = _grocery.any(
      (grocery) =>
          !grocery.isChecked &&
          grocery.name.trim().toLowerCase() ==
              currentItem.name.trim().toLowerCase() &&
          grocery.unit == currentItem.unit,
    );

    final shouldRestock = buyAgain && !alreadyInGrocery;

    final replacement = shouldRestock
        ? GroceryItem(
            id: 'replace_${currentItem.id}_${now.microsecondsSinceEpoch}',
            name: currentItem.name,
            quantity: currentItem.quantity,
            unit: currentItem.unit,
            price: estimatedLoss,
            imageAsset: currentItem.imageAsset,
          )
        : null;

    final message = shouldRestock
        ? '${currentItem.name} dibuang dan ditambahkan ke belanja'
        : buyAgain && alreadyInGrocery
        ? '${currentItem.name} dibuang. Bahan sudah ada di belanja.'
        : '${currentItem.name} dibuang dan dicatat';

    _applyWithUndo(
      message,
      () {
        setState(() {
          _pantry.removeWhere((ingredient) => ingredient.id == currentItem.id);
          _wasteRecords.add(wasteRecord);
          _restockSuggestions.removeWhere(
            (ingredient) => ingredient.id == currentItem.id,
          );
          if (replacement != null) {
            _grocery.add(replacement);
          }
          final logIndex = _dailyLogs.indexWhere(
            (log) => sameDay(log.date, now),
          );

          if (logIndex >= 0) {
            _dailyLogs[logIndex] = _dailyLogs[logIndex].copyWith(
              noWasteMarked: false,
            );
          }
          _refreshPlanFromPantry(fillMissing: false);
          _recompute();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _pantry = previousPantry;
          _grocery = previousGrocery;
          _wasteRecords = previousWaste;
          _plan = previousPlan;
          _dailyLogs = previousLogs;
          _restockSuggestions = previousRestock;
        });

        _notifyStateChanged();
      },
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

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          persist: false,
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () {
              if (mounted) {
                revert();
              }
            },
          ),
        ),
      );
  }

  void _addDrink(DrinkCategory category, int amount, {String? message}) {
    if (amount <= 0) return;
    if (category == DrinkCategory.water) _lastWaterMl = amount;
    final now = _now();
    final drink = WaterRecord(
      id: 'drink_${now.microsecondsSinceEpoch}_${_drinkSequence++}',
      amountMl: amount,
      time: now,
      category: category,
    );
    _changeDrink(
      previous: null,
      next: drink,
      message: message ?? '${category.label} $amount ml dicatat',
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
      _notifyStateChanged();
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
    final now = _now();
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
    final now = _now();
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
    _snoozedUntil = _now().add(Duration(minutes: minutes));
    _clearDrinkReminder();
  }

  void _clearDrinkReminder() {
    _drinkBanner?.close();
    _drinkBanner = null;
    clearDrinkNotification();
  }

  void _handleQuickLogWaste(
    String itemName,
    String portion,
    int estimatedLoss,
  ) {
    final now = _now();
    final wasteRecord = WasteRecord(
      id: 'waste_${now.millisecondsSinceEpoch}',
      itemName: itemName,
      portion: portion,
      reason: 'Sisa makanan tak habis',
      estimatedLoss: estimatedLoss,
      date: now,
    );

    _addWasteRecord(
      wasteRecord,
      pantryName: itemName,
      message:
          'Catatan sisa $itemName ($portion) tersimpan '
          '(${formatRupiah(estimatedLoss)})',
    );
  }

  ({double qty, String unit})? _parseWasteMetric(String portion) {
    final match = RegExp(r'^([0-9]+(?:[.,][0-9]+)?)\s+(.+)$')
        .firstMatch(portion.trim());
    if (match == null) return null;
    final qty = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    final unit = match.group(2)!.trim().toLowerCase();
    if (qty == null || !qty.isFinite || qty <= 0 || unit.isEmpty) return null;
    return (qty: qty, unit: unit);
  }

  void _handleQuickNoWaste() {
    final today = calendarDay(_now());
    final hasWasteToday = _wasteRecords.any(
      (record) => sameDay(record.date, today),
    );
    if (hasWasteToday) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Sudah ada catatan sisa makanan hari ini.'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
        );
      return;
    }
    final index = _dailyLogs.indexWhere((log) => sameDay(log.date, today));
    final prevLog = index >= 0 ? _dailyLogs[index] : null;

    _applyWithUndo(
      'Hari ini dicatat tanpa sisa makanan. Streak tetap terjaga.',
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
        _notifyStateChanged();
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
          } else if (currentIdx >= 0) {
            _dailyLogs[currentIdx] = _dailyLogs[currentIdx].copyWith(
              noWasteMarked: false,
            );
          }
          _recompute();
        });
        _notifyStateChanged();
      },
    );
  }

  void _openQuickLog({int initialTab = 0, PlannedMeal? swapEntry}) {
    final today = calendarDay(_now());
    final mealName = swapEntry == null
        ? null
        : _meals.where((m) => m.id == swapEntry.mealId).firstOrNull?.name;
    final pantry = _pantryWithPrices();
    final hasWasteToday = _wasteRecords.any((w) => sameDay(w.date, today));
    final seenExternal = <String>{};
    final recentExternalMeals = <({String name, int cost})>[];
    for (final log in _externalMeals.reversed) {
      final key = log.name.trim().toLowerCase();
      if (key.isEmpty || !seenExternal.add(key)) continue;
      recentExternalMeals.add((name: log.name.trim(), cost: log.cost));
      if (recentExternalMeals.length >= 4) break;
    }

    unawaited(
      showQuickLogSheet(
        context,
        initialTab: initialTab,
        replacingPlannedMealId: swapEntry?.id,
        replacingMealName: mealName,
        onLogExternalMeal: _handleLogExternalMeal,
        onLogWaste: _handleQuickLogWaste,
        onNoWaste: _handleQuickNoWaste,
        pantryItems: pantry,
        pantryEntries: [
          for (final item in pantryStockValues(pantry))
            (name: item.name, basePrice: item.price ?? 0),
        ],
        recentExternalMeals: recentExternalMeals,
        hasWasteToday: hasWasteToday,
        onOpenWasteForm: _openFoodWaste,
      ),
    );
  }

  List<PantryItem> _pantryWithPrices() => [
    for (final item in _pantry)
      item.copyWith(unitPrice: _pantryUnitPrice(item)),
  ];

  double _pantryUnitPrice(PantryItem item) {
    if (item.unitPrice > 0) return item.unitPrice;
    for (final seed in mockPantryItems) {
      if (seed.name == item.name && seed.unit == item.unit) {
        return seed.unitPrice;
      }
    }
    for (final grocery in [..._grocery, ...mockGroceryItems]) {
      if (grocery.name.trim().toLowerCase() == item.name.trim().toLowerCase() &&
          grocery.unit == item.unit &&
          grocery.quantity.isFinite &&
          grocery.quantity > 0 &&
          grocery.price > 0) {
        return grocery.price / grocery.quantity;
      }
    }
    return 0;
  }

  void _openTab(String route) {
    switch (route) {
      case AppRoutes.home:
        setState(() => _selectedIndex = 0);
      case AppRoutes.mealPlan:
        setState(() => _selectedIndex = 1);
      case AppRoutes.grocery:
        setState(() => _selectedIndex = 2);
      case AppRoutes.profile:
        setState(() => _selectedIndex = 3);
      case AppRoutes.waterTracker:
        _openWaterTracker();
      case AppRoutes.foodWaste:
        _openFoodWaste();
      default:
        throw ArgumentError.value(route, 'route');
    }
  }

  Future<void> _openHydrationSettings() async {
    final result = await Navigator.of(context)
        .push<({int goal, HydrationReminder settings})>(
          MaterialPageRoute(
            settings: const RouteSettings(name: AppRoutes.hydrationSettings),
            builder: (_) => HydrationSettingsScreen(
              goal: _profile.waterTargetMl,
              settings: _drinkReminder,
            ),
          ),
        );
    if (!mounted || result == null) return;
    _setDrinkReminder(result.settings);
    if (result.goal != _profile.waterTargetMl) {
      _updateProfile(_profile.copyWith(waterTargetMl: result.goal));
    }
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
            final choices = rankProfileMeals(
              _meals.where(
                (meal) =>
                    _profile.planningPreferences.matches(meal) &&
                    !matchesAllergy(meal, _profile.allergies),
              ),
              _profile.planningPreferences,
              pantry: _pantry,
              date: _now(),
              servings: servings,
              focus: _nutritionFocus,
            );
            if (choices.isEmpty) {
              ScaffoldMessenger.of(detailContext).showSnackBar(
                const SnackBar(
                  content: Text('Tidak ada menu sesuai profil saat ini.'),
                ),
              );
              return;
            }
            final result = await showModalBottomSheet<PlannedMeal>(
              context: detailContext,
              isScrollControlled: true,
              showDragHandle: true,
              useSafeArea: true,
              builder: (_) => MealEditorSheet(
                meals: choices,
                date: calendarDay(_now()),
                initialMeal: choices.contains(selected) ? selected : null,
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

  void _refreshPlanFromPantry({
    bool fillMissing = true,
    String? preserveEntryId,
  }) {
    final today = calendarDay(_now());
    final upcoming = _plan
        .where(
          (entry) =>
              !calendarDay(entry.scheduledAt).isBefore(today) &&
              entry.id != preserveEntryId,
        )
        .toList();
    final adapted = adaptPlanToProfile(
      upcoming,
      _meals,
      _profile.allergies,
      _profile.planningPreferences,
      pantry: _pantry,
      pantryAsOf: today,
      focus: _nutritionFocus,
      history: _plan
          .where(
            (entry) =>
                calendarDay(entry.scheduledAt).isBefore(today) ||
                entry.id == preserveEntryId,
          )
          .toList(),
    );
    final replacements = {for (final entry in adapted) entry.id: entry};
    _plan = [
      for (final entry in _plan)
        if (calendarDay(entry.scheduledAt).isBefore(today) ||
            entry.id == preserveEntryId)
          entry
        else if (replacements.containsKey(entry.id))
          replacements[entry.id]!,
    ];
    if (fillMissing) {
      _plan = _completeCurrentWeek(_plan, _profile, fromDate: today);
    }
  }

  void _updateNutritionFocus(NutritionFocus focus) {
    if (_nutritionFocus == focus) return;
    final previousFocus = _nutritionFocus;
    final previousPlan = List<PlannedMeal>.of(_plan);
    _applyWithUndo(
      'Fokus rencana diperbarui',
      () {
        setState(() {
          _nutritionFocus = focus;
          _refreshPlanFromPantry();
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _nutritionFocus = previousFocus;
          _plan = previousPlan;
        });
        _notifyStateChanged();
      },
    );
  }

  void _saveNutritionGoals(Map<Nutrient, double> goals) {
    final previous = _nutritionGoals;
    _applyWithUndo(
      'Target gizi disimpan',
      () {
        setState(() => _nutritionGoals = Map.of(goals));
        _notifyStateChanged();
      },
      () {
        setState(() => _nutritionGoals = previous);
        _notifyStateChanged();
      },
    );
  }

  void _openPantry({PantryExpiryFilter expiryFilter = PantryExpiryFilter.all}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.pantry),
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Pantry')),
          body: ValueListenableBuilder<int>(
            valueListenable: _stateRevision,
            builder: (_, _, _) =>
                _buildPantryView(initialExpiryFilter: expiryFilter),
          ),
        ),
      ),
    );
  }

  Future<void> _scanIngredient() async {
    final result = await PhotoScanSheet.show(
      context,
      candidates: ingredientScanCandidates(mockGroceryItems),
      title: 'Pindai bahan pantry',
      confirmLabel: 'Simpan ke pantry',
      askExpiry: true,
    );
    if (!mounted || result == null || result.expiry == null) return;
    final product = mockGroceryItems.firstWhere(
      (item) => item.id == result.candidate.id,
    );
    final valued = estimateRecipeGrocery(
      product.copyWith(
        quantity: result.quantity,
        unit: result.candidate.unit,
        price: 0,
      ),
      mockGroceryItems,
    );
    final previousPantry = List<PantryItem>.of(_pantry);
    final previousPlan = List<PlannedMeal>.of(_plan);
    final item = PantryItem(
      id: 'scan_${_now().microsecondsSinceEpoch}',
      name: product.name,
      category: scanIngredientCategory(product.name),
      quantity: result.quantity,
      minQuantity: 0,
      unit: result.candidate.unit,
      expiryDate: result.expiry!,
      imageAsset: product.imageAsset,
      unitPrice: valued.price / result.quantity,
    );
    _applyWithUndo(
      'Bahan disimpan ke pantry',
      () {
        setState(() {
          _pantry.add(item);
          _refreshPlanFromPantry(fillMissing: false);
        });
        _notifyStateChanged();
      },
      () {
        setState(() {
          _pantry = previousPantry;
          _plan = previousPlan;
        });
        _notifyStateChanged();
      },
    );
  }

  Future<void> _scanMeal() async {
    final result = await PhotoScanSheet.show(
      context,
      candidates: mealScanCandidates(_meals),
      title: 'Pindai makanan',
      confirmLabel: 'Catat dimakan',
    );
    if (!mounted || result == null) return;
    final now = _now();
    final planned = _plan
        .where(
          (entry) =>
              entry.mealId == result.candidate.id &&
              sameDay(entry.scheduledAt, now) &&
              !entry.isEaten,
        )
        .firstOrNull;
    _savePlannedMeal(
      planned?.copyWith(servings: result.quantity, isEaten: true) ??
          PlannedMeal(
            id: 'scan_meal_${now.microsecondsSinceEpoch}',
            mealId: result.candidate.id,
            scheduledAt: now,
            servings: result.quantity,
            isEaten: true,
          ),
    );
  }

  Future<void> _scanDrink() async {
    final result = await PhotoScanSheet.show(
      context,
      candidates: drinkScanCandidates(),
      title: 'Pindai minuman',
      confirmLabel: 'Catat minuman',
    );
    if (!mounted || result == null) return;
    final category = DrinkCategory.values.firstWhere(
      (category) => 'drink_${category.name}' == result.candidate.id,
    );
    _addDrink(category, result.quantity.round());
  }

  Future<({String name, int? price})?> _scanWaste() async {
    final result = await PhotoScanSheet.show(
      context,
      candidates: [
        ...ingredientScanCandidates(mockGroceryItems),
        ...mealScanCandidates(_meals),
        ...drinkScanCandidates(),
      ],
      title: 'Pindai sisa makanan atau minuman',
      confirmLabel: 'Gunakan item',
    );
    if (!mounted || result == null) return null;
    final product = mockGroceryItems
        .where((item) => item.id == result.candidate.id)
        .firstOrNull;
    final meal = _meals
        .where((item) => item.id == result.candidate.id)
        .firstOrNull;
    final price = product != null
        ? estimateRecipeGrocery(
            product.copyWith(
              quantity: result.quantity,
              unit: result.candidate.unit,
              price: 0,
            ),
            mockGroceryItems,
          ).price
        : meal != null
        ? (meal.price * result.quantity).round()
        : null;
    return (name: result.candidate.name, price: price == 0 ? null : price);
  }

  PantryScreen _buildPantryView({
    PantryExpiryFilter initialExpiryFilter = PantryExpiryFilter.all,
  }) {
    final today = _now();
    final usable = stockedPantryItems(_pantry)
        .where((item) => expiryDays(item.expiryDate, today) >= 0)
        .toList();
    if (usable.isEmpty) {
      return PantryScreen(
        items: _pantry,
        today: today,
        initialExpiryFilter: initialExpiryFilter,
        onOpenWaste: _openFoodWaste,
        onDiscardItem: _handleDiscardItem,
        onScan: _scanIngredient,
      );
    }
    final priority = usable
        .where((item) => isPantryItemExpiringSoon(item, today))
        .toList();
    final preferences = _profile.planningPreferences;
    final ranked = rankProfileMeals(
      _meals.where(
        (meal) =>
            meal.source == MealSource.cook &&
            preferences.matches(meal) &&
            !matchesAllergy(meal, _profile.allergies),
      ),
      preferences,
      pantry: usable,
      date: today,
      focus: _nutritionFocus,
    );
    final candidates =
        <({Meal meal, double coverage, double priority, int rank})>[];
    for (final (rank, meal) in ranked.indexed) {
      final coverage = pantryCoverage(meal, 1, usable, today);
      if (coverage <= 0) continue;
      candidates.add((
        meal: meal,
        coverage: coverage,
        priority: pantryCoverage(meal, 1, priority, today),
        rank: rank,
      ));
    }
    // Prefer recipes using stock recorded near its expiry date, then coverage.
    candidates.sort((a, b) {
      final compare = b.priority.compareTo(a.priority);
      return compare != 0 ? compare : a.rank.compareTo(b.rank);
    });
    return PantryScreen(
      items: _pantry,
      today: today,
      initialExpiryFilter: initialExpiryFilter,
      suggestions: [
        for (final item in candidates.take(3))
          (
            name: item.meal.name,
            imageAsset: item.meal.imageAsset,
            coverage: item.coverage,
            onOpen: () => _openMealDetail(item.meal),
          ),
      ],
      onOpenWaste: _openFoodWaste,
      onDiscardItem: _handleDiscardItem,
      onScan: _scanIngredient,
    );
  }

  Widget _buildFab() {
    final colorScheme = Theme.of(context).colorScheme;
    return FloatingActionButton.extended(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 2,
      shape: const StadiumBorder(),
      icon: const Icon(Icons.add_rounded),
      label: const Text(
        'Catat Cepat',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      onPressed: _openQuickLog,
    );
  }

  List<Widget> _buildScreens(StreakSummary streak) {
    final today = calendarDay(_now());
    final todayWater = plainWaterMl(drinksOn(_waterRecords, today));
    final monday = mondayOf(today);
    final nextMonday = calendarDay(monday, 7);
    final weekEntries = _plan.where(
      (e) =>
          !e.scheduledAt.isBefore(monday) && e.scheduledAt.isBefore(nextMonday),
    );
    final weekExternalMeals = _externalMeals.where(
      (e) => !e.date.isBefore(monday) && e.date.isBefore(nextMonday),
    );
    final replacedIds = weekExternalMeals
        .map((e) => e.replacedPlannedMealId)
        .whereType<String>()
        .toSet();
    final effectivePlanEntries = weekEntries.where(
      (e) => !replacedIds.contains(e.id),
    );
    final mealMap = {for (final meal in _meals) meal.id: meal};
    final weeklyExternalSpend = weekExternalMeals.fold<int>(
      0,
      (sum, e) => sum + e.cost,
    );
    final weeklyGrocerySpend = _grocerySpending[dateOnly(monday)] ?? 0;
    final weeklyEatenBuySpend = effectivePlanEntries
        .where((e) => e.isEaten && mealMap[e.mealId]?.source == MealSource.buy)
        .fold<int>(
          0,
          (sum, e) =>
              sum + ((mealMap[e.mealId]?.price ?? 0) * e.servings).round(),
        );
    final actualWeeklySpent =
        weeklyGrocerySpend + weeklyExternalSpend + weeklyEatenBuySpend;
    final remainingDays = 7 - today.weekday;
    final todayEntries = mealsOnDay(
      _plan,
      today,
    ).where((entry) => mealMap.containsKey(entry.mealId)).toList();
    final todayMeals = todayEntries
        .map((entry) => mealMap[entry.mealId]!)
        .toList();
    final todayExternalMeals = _externalMeals
        .where((e) => sameDay(e.date, today))
        .toList();

    final todayWasteCount = _wasteRecords
        .where((record) => sameDay(record.date, today))
        .length;
    final monthlyWasteLoss = _wasteRecords
        .where(
          (record) =>
              record.date.year == today.year &&
              record.date.month == today.month,
        )
        .fold<int>(0, (sum, record) => sum + record.estimatedLoss);
    final noWasteMarkedToday = _dailyLogs.any(
      (log) => sameDay(log.date, today) && log.noWasteMarked,
    );

    return [
      HomeScreen(
        key: _homeKey,
        profile: _profile,
        userName: widget.userName,
        todayMeals: todayMeals,
        todayEntries: todayEntries,
        todayExternalMeals: todayExternalMeals,
        pantryItems: _pantry,
        restockSuggestions: _restockSuggestions,
        onAddRestockToGrocery: _addRestockItemsToGrocery,
        onDismissRestockSuggestions: _dismissRestockSuggestions,
        today: today,
        totalWeeklyBudget: _profile.weeklyBudget,
        currentSpent: actualWeeklySpent,
        weeklyExternalSpend: weeklyExternalSpend,
        weeklyGrocerySpend: weeklyGrocerySpend,
        remainingDays: remainingDays,
        todayWaterMl: todayWater,
        todayWasteCount: todayWasteCount,
        monthlyWasteLoss: monthlyWasteLoss,
        noWasteMarkedToday: noWasteMarkedToday,
        streakDays: streak.streak,
        streakLevel: streak.level,
        streakNextTarget: streak.nextTarget,
        streakProgress: streak.progress,
        isLoggedToday: streak.isLoggedToday,
        isStreakBroken: streak.isBroken,
        streakFreezeActive: streak.freezeActive,
        streakFreezeAvailable: streak.freezeAvailable,
        onOpenAchievements: _openAchievements,
        onOpenMealPlan: () => _openTab(AppRoutes.mealPlan),
        onOpenMealDetail: _openMealDetail,
        onToggleMealEaten: (entry, {required eaten}) =>
            _savePlannedMeal(entry.copyWith(isEaten: eaten)),
        onSwapMeal: (entry) => _openQuickLog(swapEntry: entry),
        onDeleteExternalMeal: _deleteExternalMeal,
        onOpenWater: _openWaterTracker,
        onOpenFoodWaste: _openFoodWaste,
        onOpenPantry: _openPantry,
        onOpenNotifications: _openHydrationSettings,
        onOpenProfile: () => _openTab(AppRoutes.profile),
        onOpenInsight: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: AppRoutes.insight),
            builder: (navContext) => InsightScreen(
              currentSpent: actualWeeklySpent,
              weeklyBudget: _profile.weeklyBudget,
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
        preferences: _profile.planningPreferences,
        pantry: _pantry,
        onOpenPantry: _openPantry,
        onScanMeal: _scanMeal,
        goals: _nutritionGoals,
        nutritionGoalsBuilder: (goals) => NutritionGoalsSheet(goals: goals),
        focus: _nutritionFocus,
        weeklyBudget: _profile.weeklyBudget,
        onSave: _savePlannedMeal,
        onDelete: _deletePlannedMeal,
        onFocusChanged: _updateNutritionFocus,
        onGoalsChanged: _saveNutritionGoals,
        onAddToGrocery: _addRecipeGroceries,
      ),
      GroceryScreen(
        items: _grocery,
        catalog: mockGroceryItems,
        weeklyBudget: _profile.weeklyBudget,
        spentThisWeek: actualWeeklySpent,
        onUpdateItem: (updated) {
          final index = _grocery.indexWhere((item) => item.id == updated.id);
          if (index < 0) return;
          final previous = _grocery[index];
          _applyWithUndo(
            'Jumlah atau harga belanja diperbarui',
            () {
              setState(() => _grocery[index] = updated);
              _notifyStateChanged();
            },
            () {
              setState(() => _grocery[index] = previous);
              _notifyStateChanged();
            },
          );
        },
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
                _notifyStateChanged();
              },
              () {
                setState(() {
                  _grocery[index] = _grocery[index].copyWith(isChecked: prev);
                });
                _notifyStateChanged();
              },
            );
          }
        },
        onAddItem: (item) {
          _applyWithUndo(
            '${item.name} ditambahkan ke daftar belanja',
            () {
              setState(() => _grocery.add(item));
              _notifyStateChanged();
            },
            () {
              setState(() => _grocery.removeWhere((g) => g.id == item.id));
              _notifyStateChanged();
            },
          );
        },
        onDeleteItem: (id) {
          final index = _grocery.indexWhere((item) => item.id == id);
          if (index == -1) return;
          final removed = _grocery[index];
          _applyWithUndo(
            '${removed.name} dihapus',
            () {
              setState(() => _grocery.removeAt(index));
              _notifyStateChanged();
            },
            () {
              setState(
                () => _grocery.insert(index.clamp(0, _grocery.length), removed),
              );
              _notifyStateChanged();
            },
          );
        },
        onConfirmCheckout: _handleConfirmGroceryCheckout,
        onClearChecked: () {
          final checked = _grocery.where((g) => g.isChecked).toList();
          if (checked.isEmpty) return;
          _moveGroceriesToPantry([
            for (final g in checked)
              GroceryTransferInput(
                item: g,
                expiryDate: _defaultExpiryForGrocery(g),
                category: scanIngredientCategory(g.name),
              ),
          ]);
        },
        pantryView: _buildPantryView(),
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
    final today = calendarDay(_now());
    final streak = evaluateStreak(_dailyLogs, today);
    final screens = _buildScreens(streak);
    final extraTextHeight = MediaQuery.textScalerOf(context).scale(28) - 28;
    final appBarHeight = 64 + (extraTextHeight > 0 ? extraTextHeight : 0.0);

    final colors = EditorialTheme.of(context);
    final isHome = _selectedIndex == 0;
    final isProfile = _selectedIndex == 3;
    final hideFab = _selectedIndex == 1 || _selectedIndex == 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            windowSizeFor(constraints.maxWidth) == WindowSize.compact;
        final content = IndexedStack(index: _selectedIndex, children: screens);
        return Scaffold(
          backgroundColor: isHome || _selectedIndex == 1
              ? colors.background
              : null,
          appBar: isHome
              ? null
              : SmartBitesAppBar(
                  height: appBarHeight,
                  subtitle: _titles[_selectedIndex],
                  streakDays: streak.streak,
                  avatarAsset: _profile.avatarAsset,
                  onProfileTap: isProfile
                      ? null
                      : () => _openTab(AppRoutes.profile),
                  onStreakTap: _openAchievements,
                  onNotificationTap: _openHydrationSettings,
                  onLogout: isProfile && widget.onLogout != null
                      ? _confirmLogout
                      : null,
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
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: hideFab ? null : _buildFab(),
        );
      },
    );
  }
}
