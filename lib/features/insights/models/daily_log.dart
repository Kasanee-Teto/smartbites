// Owner: Louis | FR: FR-05, FR-36, FR-40

import 'package:budget_bites/core/utils/formatters.dart';

/// Catatan jajan atau makan di luar / penggantian menu terjadwal.
class ExternalMealLog {
  ExternalMealLog({
    required this.id,
    required this.name,
    required this.cost,
    required DateTime date,
    this.replacedPlannedMealId,
  }) : date = _normalizeLocalDay(date);

  final String id;
  final String name;
  final int cost;
  final DateTime date;
  final String? replacedPlannedMealId;

  String get dateKey => dateOnly(date);

  static DateTime _normalizeLocalDay(DateTime value) {
    final local = value.isUtc ? value.toLocal() : value;
    return DateTime(local.year, local.month, local.day);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'cost': cost,
    'date': dateKey,
    'replacedPlannedMealId': replacedPlannedMealId,
  };

  static ExternalMealLog? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    final cost = raw['cost'];
    final dateRaw = raw['date'];
    final replaced = raw['replacedPlannedMealId'];
    if (id is! String || id.trim().isEmpty) return null;
    if (name is! String || name.trim().isEmpty) return null;
    if (cost is! int || cost < 0) return null;
    if (dateRaw is! String) return null;
    final parsedDate = tryParseDateOnly(dateRaw);
    if (parsedDate == null) return null;
    if (replaced != null && (replaced is! String || replaced.trim().isEmpty)) {
      return null;
    }
    return ExternalMealLog(
      id: id.trim(),
      name: name.trim(),
      cost: cost,
      date: parsedDate,
      replacedPlannedMealId: replaced as String?,
    );
  }
}

/// Ringkasan aktivitas harian pengguna pada satu tanggal lokal (`YYYY-MM-DD`).
class DailyLog {
  DailyLog({
    required DateTime date,
    required this.waterMl,
    required this.mealsEaten,
    required this.wasteLogged,
    required this.noWasteMarked,
    this.externalMealsCount = 0,
    this.externalSpend = 0,
  }) : date = _normalizeLocalDay(date);

  factory DailyLog.fromDateKey(
    String dateKey, {
    required int waterMl,
    required List<String> mealsEaten,
    required bool wasteLogged,
    required bool noWasteMarked,
    int externalMealsCount = 0,
    int externalSpend = 0,
  }) {
    final parsed = tryParseDateOnly(dateKey);
    if (parsed == null) {
      throw FormatException('Invalid local date key: $dateKey');
    }
    return DailyLog(
      date: parsed,
      waterMl: waterMl,
      mealsEaten: mealsEaten,
      wasteLogged: wasteLogged,
      noWasteMarked: noWasteMarked,
      externalMealsCount: externalMealsCount,
      externalSpend: externalSpend,
    );
  }

  final DateTime date;
  final int waterMl;
  final List<String> mealsEaten;
  final bool wasteLogged;
  final bool noWasteMarked;
  final int externalMealsCount;
  final int externalSpend;

  String get dateKey => dateOnly(date);

  static DateTime _normalizeLocalDay(DateTime value) {
    final local = value.isUtc ? value.toLocal() : value;
    return DateTime(local.year, local.month, local.day);
  }

  DailyLog copyWith({
    DateTime? date,
    int? waterMl,
    List<String>? mealsEaten,
    bool? wasteLogged,
    bool? noWasteMarked,
    int? externalMealsCount,
    int? externalSpend,
  }) {
    return DailyLog(
      date: date ?? this.date,
      waterMl: waterMl ?? this.waterMl,
      mealsEaten: mealsEaten ?? List<String>.from(this.mealsEaten),
      wasteLogged: wasteLogged ?? this.wasteLogged,
      noWasteMarked: noWasteMarked ?? this.noWasteMarked,
      externalMealsCount: externalMealsCount ?? this.externalMealsCount,
      externalSpend: externalSpend ?? this.externalSpend,
    );
  }

  Map<String, Object?> toJson() => {
    'date': dateKey,
    'waterMl': waterMl,
    'mealsEaten': mealsEaten,
    'wasteLogged': wasteLogged,
    'noWasteMarked': noWasteMarked,
    'externalMealsCount': externalMealsCount,
    'externalSpend': externalSpend,
  };

  static DailyLog? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final dateRaw = raw['date'];
    final waterMl = raw['waterMl'];
    final mealsRaw = raw['mealsEaten'];
    final wasteLogged = raw['wasteLogged'];
    final noWasteMarked = raw['noWasteMarked'];
    final externalCountRaw = raw['externalMealsCount'] ?? 0;
    final externalSpendRaw = raw['externalSpend'] ?? 0;

    if (dateRaw is! String) return null;
    final parsedDate = tryParseDateOnly(dateRaw);
    if (parsedDate == null) return null;
    if (waterMl is! int || waterMl < 0) return null;
    if (mealsRaw is! List) return null;
    final meals = <String>[];
    for (final item in mealsRaw) {
      if (item is! String) return null;
      meals.add(item);
    }
    if (wasteLogged is! bool || noWasteMarked is! bool) return null;
    if (externalCountRaw is! int || externalCountRaw < 0) return null;
    if (externalSpendRaw is! int || externalSpendRaw < 0) return null;

    return DailyLog(
      date: parsedDate,
      waterMl: waterMl,
      mealsEaten: meals,
      wasteLogged: wasteLogged,
      noWasteMarked: noWasteMarked,
      externalMealsCount: externalCountRaw,
      externalSpend: externalSpendRaw,
    );
  }
}
