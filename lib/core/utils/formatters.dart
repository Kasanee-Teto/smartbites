// Owner: Louis | FR: FR-03, FR-04

/// Memformat integer ke format mata uang Rupiah standar ('Rp 25.000').
/// Pilihan format angka negatif: '-Rp 25.000' (tanda minus ditempatkan di
/// depan prefix).
String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  final length = digits.length;

  for (var i = 0; i < length; i++) {
    if (i > 0 && (length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }

  final formattedNumber = buffer.toString();
  return isNegative ? '-Rp $formattedNumber' : 'Rp $formattedNumber';
}

/// Memformat DateTime ke representasi tanggal saja 'YYYY-MM-DD'.
String dateOnly(DateTime date) {
  final year = date.year.toString();
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String shortIndonesianDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// Memformat tanggal lokal menjadi label ringkas bahasa Indonesia
/// seperti 'Kamis, 20 Des'.
String indonesianDayDate(DateTime date) {
  final local = date.isUtc ? date.toLocal() : date;
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${weekdays[local.weekday - 1]}, ${local.day} ${months[local.month - 1]}';
}

/// Mengurai string 'YYYY-MM-DD' menjadi [DateTime] lokal pada awal hari.
/// Mengembalikan `null` jika format atau tanggal kalender tidak valid.
DateTime? tryParseDateOnly(String? raw) {
  if (raw == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw.trim());
  if (match == null) return null;
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  final day = int.tryParse(match.group(3)!);
  if (year == null || month == null || day == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}
