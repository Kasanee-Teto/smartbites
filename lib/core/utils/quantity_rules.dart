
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

  static const fractionalUnits = <String>{
    'butir',
    'buah',
    'potong',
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

  static String normalize(String unit) =>
      unit.trim().toLowerCase();

  static bool isMetric(String unit) =>
      metricUnits.contains(normalize(unit));

  static bool isFractional(String unit) =>
      fractionalUnits.contains(normalize(unit));

  static bool isStrict(String unit) =>
      !isMetric(unit) && !isFractional(unit);

  static bool allowsDecimal(String unit) =>
      isMetric(unit) || isFractional(unit);

  static double? parse(String text) =>
      double.tryParse(
        text.trim().replaceAll(',', '.'),
      );

  static bool isValid(
    String unit,
    double? value, {
    double? maximum,
  }) {
    if (value == null ||
        !value.isFinite ||
        value <= 0) {
      return false;
    }

    if (maximum != null &&
        (!maximum.isFinite || value > maximum)) {
      return false;
    }

    // Strict: 1, 2, 3...
    if (isStrict(unit)) {
      return value == value.floorToDouble();
    }

    // Fractional: 0.5, 1, 1.5, 2...
    if (isFractional(unit)) {
      final scaled = value * 2;

      return scaled.isFinite &&
          (scaled - scaled.roundToDouble()).abs() <
              1e-7;
    }

    // Metric: maximum 3 decimal places
    final scaled = value * 1000;

    return scaled.isFinite &&
        (scaled - scaled.roundToDouble()).abs() <
            1e-7;
  }

  static double maximum(String unit, double stock) {
    if (!stock.isFinite || stock <= 0) {
      return 0;
    }

    if (isFractional(unit)) {
      return (stock * 2).floorToDouble() / 2;
    }

    if (isMetric(unit)) {
      return (stock * 1000).floorToDouble() / 1000;
    }

    return stock.floorToDouble();
  }

  static double step(String unit) {
    if (isFractional(unit)) {
      return 0.5;
    }

    if (const {
      'kg',
      'kilogram',
      'l',
      'liter',
      'ltr',
    }.contains(normalize(unit))) {
      return 0.1;
    }

    return 1;
  }

  static String hint(String unit) {
    if (isFractional(unit)) {
      return 'Gunakan jumlah bulat atau setengah, '
          'misalnya 0,5; 1; atau 1,5';
    }

    if (isMetric(unit)) {
      return 'Boleh menggunakan desimal, '
          'misalnya 0,5 atau 1,25';
    }

    return 'Gunakan jumlah bulat, '
        'misalnya 1, 2, atau 3';
  }

  static TextInputFormatter formatter(String unit) =>
      TextInputFormatter.withFunction(
        (oldValue, newValue) {
          final RegExp pattern;

          if (isFractional(unit)) {
            pattern = RegExp(
              r'^\d*([.,][05]?)?$',
            );
          } else if (isMetric(unit)) {
            pattern = RegExp(
              r'^\d*([.,]\d{0,3})?$',
            );
          } else {
            pattern = RegExp(r'^\d*$');
          }

          return pattern.hasMatch(newValue.text)
              ? newValue
              : oldValue;
        },
      );
}
