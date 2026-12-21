import 'package:flutter/services.dart';

class QuantityRules {
  QuantityRules._();

  static const metricUnits = <String>{
    'g',
    'gr',
    'gram',
    'kg',
    'kilogram',
    'mg',
    'ml',
    'mililiter',
    'l',
    'liter',
    'ltr',
    'cl',
    'dl',
    'ons',
    'oz',
    'lb',
  };
  static const selectableUnits = <String>[
    'butir',
    'buah',
    'pcs',
    'bungkus',
    'kotak',
    'ikat',
    'potong',
    'botol',
    'kaleng',
    'sachet',
    'pak',
    'kg',
    'gram',
    'liter',
    'ml',
  ];

  static String normalize(String unit) => unit.trim().toLowerCase();
  static bool allowsDecimal(String unit) =>
      metricUnits.contains(normalize(unit));
  static double? parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));
  static bool isValid(String unit, double? value, {double? maximum}) {
    if (value == null || !value.isFinite || value <= 0) return false;
    if (maximum != null && (!maximum.isFinite || value > maximum)) return false;
    if (!allowsDecimal(unit)) return value == value.floorToDouble();
    final scaled = value * 1000;
    return scaled.isFinite && (scaled - scaled.roundToDouble()).abs() < 1e-7;
  }

  static double maximum(String unit, double stock) {
    if (!stock.isFinite || stock <= 0) return 0;
    return allowsDecimal(unit)
        ? (stock * 1000).floorToDouble() / 1000
        : stock.floorToDouble();
  }

  static double step(String unit) =>
      const {'kg', 'kilogram', 'l', 'liter', 'ltr'}.contains(normalize(unit))
      ? 0.1
      : 1;

  static String hint(String unit) => allowsDecimal(unit)
      ? 'Boleh menggunakan desimal, misalnya 0,5 atau 1,25'
      : 'Gunakan jumlah bulat, misalnya 1, 2, atau 3';

  static TextInputFormatter formatter(String unit) =>
      TextInputFormatter.withFunction((oldValue, newValue) {
        final pattern = allowsDecimal(unit)
            ? RegExp(r'^\d*([.,]\d{0,3})?$')
            : RegExp(r'^\d*$');
        return pattern.hasMatch(newValue.text) ? newValue : oldValue;
      });
}
