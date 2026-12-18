// Owner: Louis | FR: FR-29

import 'dart:convert';

import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/hydration/models/water_record.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Snapshot data lokal SmartBites yang disimpan menggunakan `shared_preferences`
/// (FR-29: budget, air minum, centang belanja, streak, badge, dan rencana).
class PersistedAppState {
  const PersistedAppState({
    required this.profile,
    required this.plan,
    required this.grocery,
    required this.pantry,
    required this.waterRecords,
    required this.wasteRecords,
    required this.dailyLogs,
    required this.allGroceriesMovedToPantry,
    required this.celebratedBadgeIds,
  });

  final UserProfile profile;
  final List<PlannedMeal> plan;
  final List<GroceryItem> grocery;
  final List<PantryItem> pantry;
  final List<WaterRecord> waterRecords;
  final List<WasteRecord> wasteRecords;
  final List<DailyLog> dailyLogs;
  final bool allGroceriesMovedToPantry;
  final Set<String> celebratedBadgeIds;
}

/// Penyimpanan lokal ringan berbasis `shared_preferences` dengan versi skema
/// dan fallback aman ke data mock apabila data belum ada atau rusak (FR-29).
class LocalStorage {
  LocalStorage._();

  static const int schemaVersion = 1;
  static const String _schemaKey = 'smartbites_schema_version';
  static const String _stateKey = 'smartbites_app_state';
  static const String _darkModeKey = 'smartbites_dark_mode';

  static Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } on Object {
      return null;
    }
  }

  static Future<bool?> loadDarkMode() async {
    final prefs = await _prefs();
    return prefs?.getBool(_darkModeKey);
  }

  static Future<void> saveDarkMode({required bool isDark}) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setBool(_darkModeKey, isDark);
  }

  static Future<void> save(PersistedAppState state) async {
    final prefs = await _prefs();
    if (prefs == null) return;
    final payload = <String, Object?>{
      'profile': _encodeProfile(state.profile),
      'plan': [for (final p in state.plan) _encodePlannedMeal(p)],
      'grocery': [for (final g in state.grocery) _encodeGrocery(g)],
      'pantry': [for (final p in state.pantry) _encodePantry(p)],
      'waterRecords': [for (final w in state.waterRecords) _encodeWater(w)],
      'wasteRecords': [for (final w in state.wasteRecords) _encodeWaste(w)],
      'dailyLogs': [for (final d in state.dailyLogs) _encodeDailyLog(d)],
      'allGroceriesMovedToPantry': state.allGroceriesMovedToPantry,
      'celebratedBadgeIds': state.celebratedBadgeIds.toList(),
    };
    await prefs.setInt(_schemaKey, schemaVersion);
    await prefs.setString(_stateKey, jsonEncode(payload));
    await prefs.setBool(_darkModeKey, state.profile.darkMode);
  }

  static Future<PersistedAppState?> load() async {
    final prefs = await _prefs();
    if (prefs == null) return null;
    if (prefs.getInt(_schemaKey) != schemaVersion) return null;
    final raw = prefs.getString(_stateKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final profileMap = decoded['profile'];
      if (profileMap is! Map<String, dynamic>) return null;

      return PersistedAppState(
        profile: _decodeProfile(profileMap),
        plan: _decodeList(decoded['plan'], _decodePlannedMeal),
        grocery: _decodeList(decoded['grocery'], _decodeGrocery),
        pantry: _decodeList(decoded['pantry'], _decodePantry),
        waterRecords: _decodeList(decoded['waterRecords'], _decodeWater),
        wasteRecords: _decodeList(decoded['wasteRecords'], _decodeWaste),
        dailyLogs: _decodeList(decoded['dailyLogs'], _decodeDailyLog),
        allGroceriesMovedToPantry: decoded['allGroceriesMovedToPantry'] == true,
        celebratedBadgeIds: _decodeStringList(decoded['celebratedBadgeIds'])
            .toSet(),
      );
    } on Object {
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.remove(_schemaKey);
    await prefs.remove(_stateKey);
    await prefs.remove(_darkModeKey);
  }

  static Map<String, Object?> _encodeProfile(UserProfile profile) {
    return {
      'weeklyBudget': profile.weeklyBudget,
      'waterTargetMl': profile.waterTargetMl,
      'allergies': profile.allergies,
      'preferences': profile.preferences,
      'darkMode': profile.darkMode,
      'avatarAsset': profile.avatarAsset,
      'mealPreferences': {
        'diet': profile.mealPreferences.diet?.name,
        'maxPrice': profile.mealPreferences.maxPrice,
        'maxCookMinutes': profile.mealPreferences.maxCookMinutes,
      },
    };
  }

  static UserProfile _decodeProfile(Map<String, dynamic> map) {
    final mealPrefsRaw = map['mealPreferences'];
    var mealPrefs = const MealPreferences();
    if (mealPrefsRaw is Map<String, dynamic>) {
      final dietName = mealPrefsRaw['diet'] as String?;
      MealDiet? diet;
      if (dietName != null) {
        for (final value in MealDiet.values) {
          if (value.name == dietName) {
            diet = value;
            break;
          }
        }
      }
      mealPrefs = MealPreferences(
        diet: diet,
        maxPrice: (mealPrefsRaw['maxPrice'] as num?)?.toInt(),
        maxCookMinutes: (mealPrefsRaw['maxCookMinutes'] as num?)?.toInt(),
      );
    }
    return UserProfile(
      weeklyBudget: (map['weeklyBudget'] as num?)?.toInt() ?? 300000,
      waterTargetMl: (map['waterTargetMl'] as num?)?.toInt() ?? 2000,
      allergies: _decodeStringList(map['allergies']),
      preferences: _decodeStringList(map['preferences']),
      darkMode: map['darkMode'] == true,
      avatarAsset: (map['avatarAsset'] as String?) ?? '',
      mealPreferences: mealPrefs,
    );
  }

  static Map<String, Object?> _encodePlannedMeal(PlannedMeal entry) {
    return {
      'id': entry.id,
      'mealId': entry.mealId,
      'scheduledAt': entry.scheduledAt.toIso8601String(),
      'servings': entry.servings,
      'isEaten': entry.isEaten,
    };
  }

  static PlannedMeal _decodePlannedMeal(Map<String, dynamic> map) {
    return PlannedMeal(
      id: map['id'] as String,
      mealId: map['mealId'] as String,
      scheduledAt: DateTime.parse(map['scheduledAt'] as String),
      servings: (map['servings'] as num?)?.toDouble() ?? 1,
      isEaten: map['isEaten'] == true,
    );
  }

  static Map<String, Object?> _encodeGrocery(GroceryItem item) {
    return {
      'id': item.id,
      'name': item.name,
      'quantity': item.quantity,
      'unit': item.unit,
      'price': item.price,
      'isChecked': item.isChecked,
      'imageAsset': item.imageAsset,
    };
  }

  static GroceryItem _decodeGrocery(Map<String, dynamic> map) {
    return GroceryItem(
      id: map['id'] as String,
      name: map['name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unit: map['unit'] as String,
      price: (map['price'] as num).toInt(),
      isChecked: map['isChecked'] == true,
      imageAsset: (map['imageAsset'] as String?) ?? '',
    );
  }

  static Map<String, Object?> _encodePantry(PantryItem item) {
    return {
      'id': item.id,
      'name': item.name,
      'category': item.category,
      'quantity': item.quantity,
      'minQuantity': item.minQuantity,
      'unit': item.unit,
      'expiryDate': item.expiryDate.toIso8601String(),
      'imageAsset': item.imageAsset,
    };
  }

  static PantryItem _decodePantry(Map<String, dynamic> map) {
    return PantryItem(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      minQuantity: (map['minQuantity'] as num).toDouble(),
      unit: map['unit'] as String,
      expiryDate: DateTime.parse(map['expiryDate'] as String),
      imageAsset: (map['imageAsset'] as String?) ?? '',
    );
  }

  static Map<String, Object?> _encodeWater(WaterRecord record) {
    return {
      'id': record.id,
      'amountMl': record.amountMl,
      'time': record.time.toIso8601String(),
      'category': record.category.name,
      'customLabel': record.customLabel,
    };
  }

  static WaterRecord _decodeWater(Map<String, dynamic> map) {
    final categoryName = map['category'] as String?;
    var category = DrinkCategory.water;
    if (categoryName != null) {
      for (final value in DrinkCategory.values) {
        if (value.name == categoryName) {
          category = value;
          break;
        }
      }
    }
    return WaterRecord(
      id: map['id'] as String,
      amountMl: (map['amountMl'] as num).toInt(),
      time: DateTime.parse(map['time'] as String),
      category: category,
      customLabel: map['customLabel'] as String?,
    );
  }

  static Map<String, Object?> _encodeWaste(WasteRecord record) {
    return {
      'id': record.id,
      'itemName': record.itemName,
      'portion': record.portion,
      'reason': record.reason,
      'estimatedLoss': record.estimatedLoss,
      'date': record.date.toIso8601String(),
    };
  }

  static WasteRecord _decodeWaste(Map<String, dynamic> map) {
    return WasteRecord(
      id: map['id'] as String,
      itemName: map['itemName'] as String,
      portion: map['portion'] as String,
      reason: (map['reason'] as String?) ?? '',
      estimatedLoss: (map['estimatedLoss'] as num).toInt(),
      date: DateTime.parse(map['date'] as String),
    );
  }

  static Map<String, Object?> _encodeDailyLog(DailyLog log) {
    return {
      'date': log.date.toIso8601String(),
      'waterMl': log.waterMl,
      'mealsEaten': log.mealsEaten,
      'wasteLogged': log.wasteLogged,
      'noWasteMarked': log.noWasteMarked,
    };
  }

  static DailyLog _decodeDailyLog(Map<String, dynamic> map) {
    return DailyLog(
      date: DateTime.parse(map['date'] as String),
      waterMl: (map['waterMl'] as num).toInt(),
      mealsEaten: _decodeStringList(map['mealsEaten']),
      wasteLogged: map['wasteLogged'] == true,
      noWasteMarked: map['noWasteMarked'] == true,
    );
  }

  static List<T> _decodeList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) decode,
  ) {
    if (raw is! List) return <T>[];
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) decode(item),
    ];
  }

  static List<String> _decodeStringList(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is String) item,
    ];
  }
}
