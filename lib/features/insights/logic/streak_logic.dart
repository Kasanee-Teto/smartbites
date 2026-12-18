// Owner: Louis | FR: FR-36, FR-40 (Addition to PRD 9.1)

import 'package:budget_bites/features/insights/models/daily_log.dart';

/// Representasi kemajuan menuju badge pencapaian streak berikutnya.
typedef StreakProgress = ({int target, int progress});

/// Hasil evaluasi streak dengan dukungan masa tenggang 1 hari (FR-40).
typedef StreakStatus = ({int streak, bool graceUsed, bool isBroken});

/// Menentukan apakah [DailyLog] memiliki setidaknya satu aktivitas yang tercatat
/// (asupan air minum > 0, menu makan selesai disantap, makanan terbuang, atau nihil sampah).
bool hasActivity(DailyLog log) {
  return log.waterMl > 0 ||
      log.mealsEaten.isNotEmpty ||
      log.wasteLogged ||
      log.noWasteMarked;
}

/// Mengevaluasi streak aktivitas pengguna dengan masa tenggang opsional (FR-40).
StreakStatus evaluateStreak(
  List<DailyLog> logs,
  DateTime today, {
  int graceDays = 1,
}) {
  final normalizedToday = DateTime(today.year, today.month, today.day);
  final allowedGrace = graceDays < 0 ? 0 : graceDays;

  final active = <DateTime>{};
  for (final log in logs) {
    final logDate = DateTime(log.date.year, log.date.month, log.date.day);
    if (logDate.isAfter(normalizedToday)) {
      continue;
    }
    if (hasActivity(log)) {
      active.add(logDate);
    }
  }

  if (active.isEmpty) {
    return (streak: 0, graceUsed: false, isBroken: false);
  }

  final yesterday = DateTime(
    normalizedToday.year,
    normalizedToday.month,
    normalizedToday.day - 1,
  );

  var currentCheck = active.contains(normalizedToday)
      ? normalizedToday
      : yesterday;
  var remainingGrace = allowedGrace;
  var graceUsed = false;
  var streak = 0;

  while (true) {
    if (active.contains(currentCheck)) {
      streak++;
      currentCheck = DateTime(
        currentCheck.year,
        currentCheck.month,
        currentCheck.day - 1,
      );
    } else if (remainingGrace > 0) {
      final previousDay = DateTime(
        currentCheck.year,
        currentCheck.month,
        currentCheck.day - 1,
      );
      if (active.contains(previousDay)) {
        remainingGrace--;
        graceUsed = true;
        currentCheck = previousDay;
      } else {
        break;
      }
    } else {
      break;
    }
  }

  return (streak: streak, graceUsed: graceUsed, isBroken: streak == 0);
}

/// Menghitung jumlah hari beruntun (streak) aktivitas pengguna.
///
/// Secara bawaan [graceDays] bernilai `0` (ketat tanpa celah). Gunakan
/// `graceDays: 1` atau [evaluateStreak] untuk menerapkan masa tenggang 1 hari
/// sesuai FR-40.
int calculateStreak(List<DailyLog> logs, DateTime today, {int graceDays = 0}) {
  return evaluateStreak(logs, today, graceDays: graceDays).streak;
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

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _prevDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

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
