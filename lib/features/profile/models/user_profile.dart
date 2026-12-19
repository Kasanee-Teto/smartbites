// Owner: Edbert | FR: FR-26, FR-27, FR-28

import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';

class UserProfile {
  const UserProfile({
    required this.weeklyBudget,
    required this.waterTargetMl,
    required this.allergies,
    required this.preferences,
    this.darkMode = false,
    this.avatarAsset = '',
    this.mealPreferences = const MealPreferences(),
  });
  final int weeklyBudget;
  final int waterTargetMl;
  final List<String> allergies;
  final List<String> preferences;
  final bool darkMode;
  final String avatarAsset;
  final MealPreferences mealPreferences;

  MealPreferences get planningPreferences => MealPreferences(
    diet:
        mealPreferences.diet ??
        (preferences.contains('Vegetarian') ? MealDiet.vegetarian : null),
    maxPrice: mealPreferences.maxPrice,
    maxCookMinutes: mealPreferences.maxCookMinutes,
    preferLowPrice: preferences.contains('Hemat'),
    preferHighProtein: preferences.contains('Tinggi Protein'),
    preferLowCalories: preferences.contains('Rendah Kalori'),
  );

  UserProfile copyWith({
    int? weeklyBudget,
    int? waterTargetMl,
    List<String>? allergies,
    List<String>? preferences,
    bool? darkMode,
    String? avatarAsset,
    MealPreferences? mealPreferences,
  }) {
    return UserProfile(
      weeklyBudget: weeklyBudget ?? this.weeklyBudget,
      waterTargetMl: waterTargetMl ?? this.waterTargetMl,
      allergies: allergies ?? this.allergies,
      preferences: preferences ?? this.preferences,
      darkMode: darkMode ?? this.darkMode,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      mealPreferences: mealPreferences ?? this.mealPreferences,
    );
  }
}
