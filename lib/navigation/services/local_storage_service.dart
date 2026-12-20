// Owner: Louis | FR: FR-29
// Persistensi lokal berbasis shared_preferences dengan versi skema dan
// pemulihan otomatis saat data rusak.

import 'dart:convert';

import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppStateSnapshot {
  const AppStateSnapshot({
    required this.profile,
    required this.plan,
    required this.grocery,
    required this.pantry,
    required this.waterRecords,
    required this.wasteRecords,
    required this.dailyLogs,
    required this.externalMeals,
    required this.lastWaterMl,
    required this.nutritionFocus,
    required this.nutritionGoals,
    this.grocerySpending = const {},
  });

  final UserProfile profile;
  final List<PlannedMeal> plan;
  final List<GroceryItem> grocery;
  final List<PantryItem> pantry;
  final List<WaterRecord> waterRecords;
  final List<WasteRecord> wasteRecords;
  final List<DailyLog> dailyLogs;
  final List<ExternalMealLog> externalMeals;
  final int lastWaterMl;
  final NutritionFocus nutritionFocus;
  final Map<Nutrient, double> nutritionGoals;
  final Map<String, int> grocerySpending;
}

typedef StorageLoadResult = ({
  AppStateSnapshot? snapshot,
  bool recoveredFromCorruption,
});

/// Layanan penyimpanan lokal SmartBites (terpisah dari sesi autentikasi).
///
/// Reset data demo hanya menghapus/menimpa [stateKey], tidak pernah menghapus
/// akun atau sesi login lokal di `LocalAuthService`.
class LocalStorageService {
  const LocalStorageService();

  static const int currentSchemaVersion = 1;
  static const String stateKey = 'smartbites_app_state_v1';

  Future<StorageLoadResult> loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(stateKey);
      if (raw == null || raw.trim().isEmpty) {
        return (snapshot: null, recoveredFromCorruption: false);
      }

      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) {
        await prefs.remove(stateKey);
        return (snapshot: null, recoveredFromCorruption: true);
      }

      final version = decoded['schemaVersion'];
      final payload = decoded['data'];
      if (version != currentSchemaVersion || payload is! Map) {
        await prefs.remove(stateKey);
        return (snapshot: null, recoveredFromCorruption: true);
      }

      final snapshot = _decodeSnapshot(payload);
      if (snapshot == null) {
        await prefs.remove(stateKey);
        return (snapshot: null, recoveredFromCorruption: true);
      }

      return (snapshot: snapshot, recoveredFromCorruption: false);
    } on FormatException {
      await clearAppState();
      return (snapshot: null, recoveredFromCorruption: true);
    } on Object catch (error) {
      debugPrint('LocalStorageService.loadState skipped: $error');
      return (snapshot: null, recoveredFromCorruption: false);
    }
  }

  Future<bool> saveState(AppStateSnapshot snapshot) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final envelope = <String, Object?>{
        'schemaVersion': currentSchemaVersion,
        'savedAt': DateTime.now().toIso8601String(),
        'data': _encodeSnapshot(snapshot),
      };
      return await prefs.setString(stateKey, jsonEncode(envelope));
    } on Object catch (error) {
      debugPrint('LocalStorageService.saveState skipped: $error');
      return false;
    }
  }

  /// Menghapus state aplikasi saja (sesi login tetap utuh).
  Future<void> clearAppState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(stateKey);
    } on Object catch (error) {
      debugPrint('LocalStorageService.clearAppState skipped: $error');
    }
  }

  Map<String, Object?> _encodeSnapshot(AppStateSnapshot s) => {
    'profile': _encodeProfile(s.profile),
    'plan': [for (final item in s.plan) _encodePlannedMeal(item)],
    'grocery': [for (final item in s.grocery) _encodeGrocery(item)],
    'grocerySpending': s.grocerySpending,
    'pantry': [for (final item in s.pantry) _encodePantry(item)],
    'waterRecords': [for (final item in s.waterRecords) _encodeWater(item)],
    'wasteRecords': [for (final item in s.wasteRecords) _encodeWaste(item)],
    'dailyLogs': [for (final item in s.dailyLogs) item.toJson()],
    'externalMeals': [for (final item in s.externalMeals) item.toJson()],
    'lastWaterMl': s.lastWaterMl,
    'nutritionFocus': s.nutritionFocus.name,
    'nutritionGoals': {
      for (final entry in s.nutritionGoals.entries) entry.key.name: entry.value,
    },
  };

  AppStateSnapshot? _decodeSnapshot(Map<Object?, Object?> data) {
    final profile = _decodeProfile(data['profile']);
    final plan = _decodeList(data['plan'], _decodePlannedMeal);
    final grocery = _decodeList(data['grocery'], _decodeGrocery);
    final pantry = _decodeList(data['pantry'], _decodePantry);
    final waterRecords = _decodeList(data['waterRecords'], _decodeWater);
    final wasteRecords = _decodeList(data['wasteRecords'], _decodeWaste);
    final dailyLogs = _decodeList(data['dailyLogs'], DailyLog.tryFromJson);
    final externalMeals = data['externalMeals'] == null
        ? <ExternalMealLog>[]
        : _decodeList(data['externalMeals'], ExternalMealLog.tryFromJson);

    final lastWaterRaw = data['lastWaterMl'] ?? 250;
    final focusRaw = data['nutritionFocus'];
    final goalsRaw = data['nutritionGoals'];
    final spendingRaw = data['grocerySpending'] ?? <String, int>{};
    if (spendingRaw is! Map) return null;
    final grocerySpending = <String, int>{};
    for (final entry in spendingRaw.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is! String || value is! int || value < 0) return null;
      grocerySpending[key] = value;
    }

    if (profile == null ||
        plan == null ||
        grocery == null ||
        pantry == null ||
        waterRecords == null ||
        wasteRecords == null ||
        dailyLogs == null ||
        externalMeals == null ||
        lastWaterRaw is! int ||
        lastWaterRaw <= 0) {
      return null;
    }

    var focus = NutritionFocus.general;
    if (focusRaw is String) {
      focus =
          NutritionFocus.values
              .where((value) => value.name == focusRaw)
              .firstOrNull ??
          NutritionFocus.general;
    }

    final goals = <Nutrient, double>{};
    if (goalsRaw is Map) {
      for (final entry in goalsRaw.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is! String || value is! num || !value.isFinite || value < 0) {
          return null;
        }
        final nutrient = Nutrient.values
            .where((item) => item.name == key)
            .firstOrNull;
        if (nutrient != null) {
          goals[nutrient] = value.toDouble();
        }
      }
    }

    return AppStateSnapshot(
      profile: profile,
      plan: plan,
      grocery: grocery,
      grocerySpending: grocerySpending,
      pantry: pantry,
      waterRecords: waterRecords,
      wasteRecords: wasteRecords,
      dailyLogs: dailyLogs,
      externalMeals: externalMeals,
      lastWaterMl: lastWaterRaw,
      nutritionFocus: focus,
      nutritionGoals: goals,
    );
  }

  List<T>? _decodeList<T>(Object? raw, T? Function(Object? item) itemDecoder) {
    if (raw is! List) return null;
    final result = <T>[];
    for (final item in raw) {
      final decoded = itemDecoder(item);
      if (decoded == null) return null;
      result.add(decoded);
    }
    return result;
  }

  List<String>? _decodeStringList(Object? raw) {
    if (raw is! List) return null;
    final result = <String>[];
    for (final item in raw) {
      if (item is! String) return null;
      result.add(item);
    }
    return result;
  }

  DateTime? _decodeLocalDateTime(Object? raw) {
    if (raw is! String) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }

  Map<String, Object?> _encodeProfile(UserProfile p) => {
    'weeklyBudget': p.weeklyBudget,
    'waterTargetMl': p.waterTargetMl,
    'allergies': p.allergies,
    'preferences': p.preferences,
    'darkMode': p.darkMode,
    'avatarAsset': p.avatarAsset,
    'mealPreferences': {
      'diet': p.mealPreferences.diet?.name,
      'maxPrice': p.mealPreferences.maxPrice,
      'maxCookMinutes': p.mealPreferences.maxCookMinutes,
      'preferLowPrice': p.mealPreferences.preferLowPrice,
      'preferHighProtein': p.mealPreferences.preferHighProtein,
      'preferLowCalories': p.mealPreferences.preferLowCalories,
    },
  };

  UserProfile? _decodeProfile(Object? raw) {
    if (raw is! Map) return null;
    final weeklyBudget = raw['weeklyBudget'];
    final waterTargetMl = raw['waterTargetMl'];
    final allergies = _decodeStringList(raw['allergies']);
    final preferences = _decodeStringList(raw['preferences']);
    final darkMode = raw['darkMode'] ?? false;
    final avatarAsset = raw['avatarAsset'] ?? '';
    final mpRaw = raw['mealPreferences'];

    if (weeklyBudget is! int || weeklyBudget < 0) return null;
    if (waterTargetMl is! int || waterTargetMl < 0) return null;
    if (allergies == null || preferences == null) return null;
    if (darkMode is! bool || avatarAsset is! String) return null;

    var mealPreferences = const MealPreferences();
    if (mpRaw is Map) {
      final dietRaw = mpRaw['diet'];
      MealDiet? diet;
      if (dietRaw != null) {
        if (dietRaw is! String) return null;
        diet = MealDiet.values
            .where((item) => item.name == dietRaw)
            .firstOrNull;
      }
      final maxPrice = mpRaw['maxPrice'];
      final maxCookMinutes = mpRaw['maxCookMinutes'];
      if (maxPrice != null && (maxPrice is! int || maxPrice < 0)) return null;
      if (maxCookMinutes != null &&
          (maxCookMinutes is! int || maxCookMinutes < 0)) {
        return null;
      }
      final preferLowPrice = mpRaw['preferLowPrice'] ?? false;
      final preferHighProtein = mpRaw['preferHighProtein'] ?? false;
      final preferLowCalories = mpRaw['preferLowCalories'] ?? false;
      if (preferLowPrice is! bool ||
          preferHighProtein is! bool ||
          preferLowCalories is! bool) {
        return null;
      }
      mealPreferences = MealPreferences(
        diet: diet,
        maxPrice: maxPrice as int?,
        maxCookMinutes: maxCookMinutes as int?,
        preferLowPrice: preferLowPrice,
        preferHighProtein: preferHighProtein,
        preferLowCalories: preferLowCalories,
      );
    }

    return UserProfile(
      weeklyBudget: weeklyBudget,
      waterTargetMl: waterTargetMl,
      allergies: allergies,
      preferences: preferences,
      darkMode: darkMode,
      avatarAsset: avatarAsset,
      mealPreferences: mealPreferences,
    );
  }

  Map<String, Object?> _encodePlannedMeal(PlannedMeal m) => {
    'id': m.id,
    'mealId': m.mealId,
    'scheduledAt': m.scheduledAt.toIso8601String(),
    'servings': m.servings,
    'isEaten': m.isEaten,
  };

  PlannedMeal? _decodePlannedMeal(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final mealId = raw['mealId'];
    final scheduledAt = _decodeLocalDateTime(raw['scheduledAt']);
    final servings = raw['servings'];
    final isEaten = raw['isEaten'];
    if (id is! String ||
        mealId is! String ||
        scheduledAt == null ||
        servings is! num ||
        !servings.isFinite ||
        servings <= 0 ||
        isEaten is! bool) {
      return null;
    }
    return PlannedMeal(
      id: id,
      mealId: mealId,
      scheduledAt: scheduledAt,
      servings: servings.toDouble(),
      isEaten: isEaten,
    );
  }

  Map<String, Object?> _encodeGrocery(GroceryItem g) => {
    'packCount': g.packCount,
    'id': g.id,
    'name': g.name,
    'quantity': g.quantity,
    'unit': g.unit,
    'price': g.price,
    'isChecked': g.isChecked,
    'imageAsset': g.imageAsset,
  };

  GroceryItem? _decodeGrocery(Object? raw) {
    if (raw is! Map) return null;
    final packCount = raw['packCount'] ?? 1;
    if (packCount is! int || packCount < 1) return null;
    final id = raw['id'];
    final name = raw['name'];
    final quantity = raw['quantity'];
    final unit = raw['unit'];
    final price = raw['price'];
    final isChecked = raw['isChecked'];
    final imageAsset = raw['imageAsset'] ?? '';
    if (id is! String ||
        name is! String ||
        quantity is! num ||
        !quantity.isFinite ||
        quantity < 0 ||
        unit is! String ||
        price is! int ||
        price < 0 ||
        isChecked is! bool ||
        imageAsset is! String) {
      return null;
    }
    return GroceryItem(
      id: id,
      name: name,
      quantity: quantity.toDouble(),
      unit: unit,
      price: price,
      packCount: packCount,
      isChecked: isChecked,
      imageAsset: imageAsset,
    );
  }

  Map<String, Object?> _encodePantry(PantryItem p) => {
    'unitPrice': p.unitPrice,
    'id': p.id,
    'name': p.name,
    'category': p.category,
    'quantity': p.quantity,
    'minQuantity': p.minQuantity,
    'unit': p.unit,
    'expiryDate': p.expiryDate.toIso8601String(),
    'imageAsset': p.imageAsset,
  };

  PantryItem? _decodePantry(Object? raw) {
    if (raw is! Map) return null;
    final unitPrice = raw['unitPrice'] ?? 0;
    if (unitPrice is! num || !unitPrice.isFinite || unitPrice < 0) return null;
    final id = raw['id'];
    final name = raw['name'];
    final category = raw['category'];
    final quantity = raw['quantity'];
    final minQuantity = raw['minQuantity'];
    final unit = raw['unit'];
    final expiryDate = _decodeLocalDateTime(raw['expiryDate']);
    final imageAsset = raw['imageAsset'] ?? '';
    if (id is! String ||
        name is! String ||
        category is! String ||
        quantity is! num ||
        !quantity.isFinite ||
        quantity < 0 ||
        minQuantity is! num ||
        !minQuantity.isFinite ||
        minQuantity < 0 ||
        unit is! String ||
        expiryDate == null ||
        imageAsset is! String) {
      return null;
    }
    return PantryItem(
      id: id,
      name: name,
      category: category,
      quantity: quantity.toDouble(),
      minQuantity: minQuantity.toDouble(),
      unit: unit,
      expiryDate: expiryDate,
      imageAsset: imageAsset,
      unitPrice: unitPrice.toDouble(),
    );
  }

  Map<String, Object?> _encodeWater(WaterRecord w) => {
    'id': w.id,
    'amountMl': w.amountMl,
    'time': w.time.toIso8601String(),
    'category': w.category.name,
  };

  WaterRecord? _decodeWater(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final amountMl = raw['amountMl'];
    final time = _decodeLocalDateTime(raw['time']);
    final categoryRaw = raw['category'] ?? DrinkCategory.water.name;
    if (id is! String ||
        amountMl is! int ||
        amountMl <= 0 ||
        time == null ||
        categoryRaw is! String) {
      return null;
    }
    final category =
        DrinkCategory.values
            .where((item) => item.name == categoryRaw)
            .firstOrNull ??
        DrinkCategory.water;
    return WaterRecord(
      id: id,
      amountMl: amountMl,
      time: time,
      category: category,
    );
  }

  Map<String, Object?> _encodeWaste(WasteRecord w) => {
    'id': w.id,
    'itemName': w.itemName,
    'portion': w.portion,
    'reason': w.reason,
    'estimatedLoss': w.estimatedLoss,
    'date': w.date.toIso8601String(),
  };

  WasteRecord? _decodeWaste(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final itemName = raw['itemName'];
    final portion = raw['portion'];
    final reason = raw['reason'] ?? '';
    final estimatedLoss = raw['estimatedLoss'];
    final date = _decodeLocalDateTime(raw['date']);
    if (id is! String ||
        itemName is! String ||
        portion is! String ||
        reason is! String ||
        estimatedLoss is! int ||
        estimatedLoss < 0 ||
        date == null) {
      return null;
    }
    return WasteRecord(
      id: id,
      itemName: itemName,
      portion: portion,
      reason: reason,
      estimatedLoss: estimatedLoss,
      date: date,
    );
  }
}
