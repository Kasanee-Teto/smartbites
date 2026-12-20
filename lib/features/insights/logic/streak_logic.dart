// Owner: Louis | FR: FR-36, FR-40 (Addition to PRD 9.1)

import 'package:budget_bites/features/insights/models/daily_log.dart';

/// Representasi kemajuan menuju badge pencapaian streak berikutnya.
typedef StreakProgress = ({int target, int progress});

/// Ringkasan lengkap status streak harian termasuk masa jeda aman (FR-40).
typedef StreakSummary = ({
  int streak,
  int level,
  int nextTarget,
  int progress,
  bool isLoggedToday,
  bool isBroken,
  bool freezeActive,
  bool freezeAvailable,
  DateTime? frozenDate,
});

/// Menentukan apakah [DailyLog] memiliki setidaknya satu aktivitas yang tercatat
/// (aturan streak komitmen rendah: air minum, makan terjadwal, tukar/jajan di
/// luar, sisa makanan, atau konfirmasi tanpa sisa makanan).
bool hasActivity(DailyLog log) {
  return log.waterMl > 0 ||
      log.mealsEaten.isNotEmpty ||
      log.externalMealsCount > 0 ||
      log.wasteLogged ||
      log.noWasteMarked;
}

/// Menghitung jumlah hari beruntun (streak) aktivitas pengguna.
///
/// Aturan perhitungan:
/// - Menggunakan tanggal lokal saja (tahun, bulan, tanggal; UTC dinormalisasi).
/// - Mengabaikan tanggal di masa depan (`isAfter(today)`).
/// - Streak berakhir pada [today] jika hari ini terdapat aktivitas.
/// - Jika [allowFreeze] `false` (bawaan untuk kompatibilitas lencana), celah
///   1 hari selain hari ini mereset hitungan streak.
/// - Jika [allowFreeze] `true` (FR-40), 1 hari terlewat dijembatani tanpa
///   menambah angka streak; 2 hari berturut-turut terlewat mereset ke 0.
int calculateStreak(
  List<DailyLog> logs,
  DateTime today, {
  bool allowFreeze = false,
}) {
  if (allowFreeze) {
    return evaluateStreak(logs, today).streak;
  }

  final normalizedToday = _day(today);
  final days = _validActiveDays(logs, normalizedToday);
  if (days.isEmpty) {
    return 0;
  }

  final yesterday = _prevDay(normalizedToday);
  DateTime currentCheck;
  if (days.contains(normalizedToday)) {
    currentCheck = normalizedToday;
  } else if (days.contains(yesterday)) {
    currentCheck = yesterday;
  } else {
    return 0;
  }

  var streak = 0;
  while (days.contains(currentCheck)) {
    streak++;
    currentCheck = _prevDay(currentCheck);
  }

  return streak;
}

/// Mengevaluasi ringkasan streak harian termasuk dukungan 1-hari jeda aman
/// (streak freeze / FR-40). Hari yang dibekukan tidak menaikkan jumlah streak.
StreakSummary evaluateStreak(
  List<DailyLog> logs,
  DateTime today, {
  bool freezeEnabled = true,
}) {
  final normalizedToday = _day(today);
  final days = _validActiveDays(logs, normalizedToday);
  final hasAnyHistory = logs.any(
    (log) => !_day(log.date).isAfter(normalizedToday) && hasActivity(log),
  );

  if (days.isEmpty) {
    final badge = nextBadgeProgress(0);
    return (
      streak: 0,
      level: streakLevel(0),
      nextTarget: badge.target,
      progress: badge.progress,
      isLoggedToday: false,
      isBroken: false,
      freezeActive: false,
      freezeAvailable: freezeEnabled,
      frozenDate: null,
    );
  }

  final isLoggedToday = days.contains(normalizedToday);
  final yesterday = _prevDay(normalizedToday);
  final twoDaysAgo = _prevDay(yesterday);
  final yesterdayActive = days.contains(yesterday);
  final twoDaysAgoActive = days.contains(twoDaysAgo);

  DateTime? cursor;
  DateTime? frozenDate;
  var freezeUsed = false;

  if (isLoggedToday) {
    cursor = normalizedToday;
  } else if (yesterdayActive) {
    cursor = yesterday;
  } else if (freezeEnabled && twoDaysAgoActive) {
    // Kemarin terlewat tetapi 2 hari lalu aktif -> 1-hari jeda aman aktif.
    freezeUsed = true;
    frozenDate = yesterday;
    cursor = twoDaysAgo;
  }

  if (cursor == null) {
    final badge = nextBadgeProgress(0);
    return (
      streak: 0,
      level: streakLevel(0),
      nextTarget: badge.target,
      progress: badge.progress,
      isLoggedToday: false,
      isBroken: hasAnyHistory,
      freezeActive: false,
      freezeAvailable: freezeEnabled,
      frozenDate: null,
    );
  }

  var streak = 0;
  var current = cursor;
  while (true) {
    if (days.contains(current)) {
      streak++;
      current = _prevDay(current);
      continue;
    }

    final previous = _prevDay(current);
    if (freezeEnabled && !freezeUsed && days.contains(previous)) {
      // Jembatani satu hari kosong di dalam rangkaian aktif.
      freezeUsed = true;
      frozenDate = current;
      current = previous;
      continue;
    }

    break;
  }

  final badge = nextBadgeProgress(streak);
  return (
    streak: streak,
    level: streakLevel(streak),
    nextTarget: badge.target,
    progress: badge.progress,
    isLoggedToday: isLoggedToday,
    isBroken: false,
    freezeActive: freezeUsed,
    freezeAvailable: freezeEnabled && !freezeUsed,
    frozenDate: frozenDate,
  );
}

/// Menghitung level gamifikasi streak berdasarkan ambang batas lencana PRD:
/// - Level 1: 0 s/d 2 hari
/// - Level 2: 3 s/d 6 hari (ambang badge 3-Day Streak)
/// - Level 3: 7 hari ke atas (ambang badge 7-Day Streak)
int streakLevel(int streak) {
  if (streak >= 7) return 3;
  if (streak >= 3) return 2;
  return 1;
}

/// Menghitung target lencana streak berikutnya beserta progres saat ini:
/// - Jika streak < 3: target berikutnya adalah 3 hari (lencana 3-Day Streak).
/// - Jika streak >= 3: target berikutnya adalah 7 hari (lencana 7-Day Streak).
StreakProgress nextBadgeProgress(int streak) {
  final safeStreak = streak < 0 ? 0 : streak;
  if (safeStreak < 3) {
    return (target: 3, progress: safeStreak);
  }
  return (target: 7, progress: safeStreak.clamp(0, 7));
}

DateTime _day(DateTime d) {
  final local = d.isUtc ? d.toLocal() : d;
  return DateTime(local.year, local.month, local.day);
}

DateTime _prevDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

Set<DateTime> _validActiveDays(List<DailyLog> logs, DateTime normalizedToday) {
  final active = <DateTime>{};
  for (final log in logs) {
    final logDate = _day(log.date);
    if (logDate.isAfter(normalizedToday)) {
      continue;
    }
    if (hasActivity(log)) {
      active.add(logDate);
    }
  }
  return active;
}

/// All recorded active dates, used by achievements without a current-day cutoff.
Set<DateTime> activeDays(List<DailyLog> logs) {
  return {
    for (final log in logs)
      if (hasActivity(log)) _day(log.date),
  };
}

/// Longest recorded run, even when that run is no longer current.
int longestRun(Set<DateTime> days) {
  final sorted = days.map(_day).toSet().toList()..sort();
  var best = 0;
  var run = 0;
  DateTime? previous;
  for (final d in sorted) {
    if (previous != null && _prevDay(d) == previous) {
      run++;
    } else {
      run = 1;
    }
    if (run > best) best = run;
    previous = d;
  }
  return best;
}
