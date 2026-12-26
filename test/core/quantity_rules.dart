
import 'package:budget_bites/core/utils/quantity_rules.dart';
import 'package:flutter_test/flutter_test.dart';

String _format(
  String unit,
  String previous,
  String next,
) => QuantityRules.formatter(unit)
    .formatEditUpdate(
      TextEditingValue(text: previous),
      TextEditingValue(text: next),
    )
    .text;

void main() {
  group('QuantityRules', () {
    group('Unit normalization', () {
      test('removes surrounding whitespace', () {
        expect(QuantityRules.normalize(' kg '), 'kg');
        expect(QuantityRules.normalize(' butir '), 'butir');
      });

      test('normalizes uppercase units', () {
        expect(QuantityRules.normalize('KG'), 'kg');
        expect(QuantityRules.normalize('BUTIR'), 'butir');
        expect(QuantityRules.normalize('PCS'), 'pcs');
      });
    });

    group('Unit classification', () {
      test('classifies all metric units', () {
        for (final unit in QuantityRules.metricUnits) {
          expect(
            QuantityRules.isMetric(unit),
            isTrue,
            reason: '$unit should be metric',
          );

          expect(
            QuantityRules.isFractional(unit),
            isFalse,
          );

          expect(
            QuantityRules.isStrict(unit),
            isFalse,
          );

          expect(
            QuantityRules.allowsDecimal(unit),
            isTrue,
          );
        }
      });

      test('classifies all fractional units', () {
        for (final unit in QuantityRules.fractionalUnits) {
          expect(
            QuantityRules.isFractional(unit),
            isTrue,
            reason: '$unit should be fractional',
          );

          expect(
            QuantityRules.isMetric(unit),
            isFalse,
          );

          expect(
            QuantityRules.isStrict(unit),
            isFalse,
          );

          expect(
            QuantityRules.allowsDecimal(unit),
            isTrue,
          );
        }
      });

      test('classifies strict units', () {
        const units = [
          'pcs',
          'bungkus',
          'kotak',
          'ikat',
          'botol',
          'kaleng',
          'sachet',
          'pak',
          'papan',
        ];

        for (final unit in units) {
          expect(
            QuantityRules.isStrict(unit),
            isTrue,
            reason: '$unit should be strict',
          );

          expect(
            QuantityRules.isMetric(unit),
            isFalse,
          );

          expect(
            QuantityRules.isFractional(unit),
            isFalse,
          );

          expect(
            QuantityRules.allowsDecimal(unit),
            isFalse,
          );
        }
      });

      test('classification is case insensitive', () {
        expect(QuantityRules.isMetric(' KG '), isTrue);

        expect(
          QuantityRules.isFractional(' BUTIR '),
          isTrue,
        );

        expect(
          QuantityRules.isStrict(' PCS '),
          isTrue,
        );
      });

      test('unknown units are treated as strict', () {
        expect(
          QuantityRules.isStrict('unknown'),
          isTrue,
        );

        expect(
          QuantityRules.allowsDecimal('unknown'),
          isFalse,
        );
      });
    });

    group('Parsing', () {
      test('parses whole numbers', () {
        expect(QuantityRules.parse('1'), 1);
        expect(QuantityRules.parse('10'), 10);
      });

      test('parses decimal commas', () {
        expect(QuantityRules.parse('0,5'), 0.5);
        expect(QuantityRules.parse('1,5'), 1.5);
        expect(QuantityRules.parse('0,125'), 0.125);
      });

      test('parses decimal points', () {
        expect(QuantityRules.parse('0.5'), 0.5);
        expect(QuantityRules.parse('1.5'), 1.5);
        expect(QuantityRules.parse('0.125'), 0.125);
      });

      test('trims surrounding whitespace', () {
        expect(QuantityRules.parse(' 1,5 '), 1.5);
        expect(QuantityRules.parse(' 2 '), 2);
      });

      test('rejects malformed input', () {
        expect(QuantityRules.parse(''), isNull);
        expect(QuantityRules.parse('abc'), isNull);
        expect(QuantityRules.parse('1,2,3'), isNull);
        expect(QuantityRules.parse('1.2.3'), isNull);
        expect(QuantityRules.parse('1kg'), isNull);
      });
    });

    group('Strict quantity validation', () {
      test('accepts positive whole numbers', () {
        const units = [
          'pcs',
          'bungkus',
          'kotak',
          'ikat',
          'botol',
          'kaleng',
          'sachet',
          'pak',
        ];

        for (final unit in units) {
          expect(
            QuantityRules.isValid(unit, 1),
            isTrue,
          );

          expect(
            QuantityRules.isValid(unit, 2),
            isTrue,
          );

          expect(
            QuantityRules.isValid(unit, 100),
            isTrue,
          );
        }
      });

      test('rejects decimal quantities', () {
        expect(
          QuantityRules.isValid('pcs', 0.5),
          isFalse,
        );

        expect(
          QuantityRules.isValid('ikat', 1.5),
          isFalse,
        );

        expect(
          QuantityRules.isValid('bungkus', 2.25),
          isFalse,
        );

        expect(
          QuantityRules.isValid('kotak', 1.75),
          isFalse,
        );
      });
    });

    group('Fractional quantity validation', () {
      test('accepts whole and half-unit quantities', () {
        const validQuantities = [
          0.5,
          1.0,
          1.5,
          2.0,
          2.5,
          3.0,
          3.5,
        ];

        for (final unit in QuantityRules.fractionalUnits) {
          for (final quantity in validQuantities) {
            expect(
              QuantityRules.isValid(unit, quantity),
              isTrue,
              reason: '$quantity $unit should be valid',
            );
          }
        }
      });

      test('rejects unsupported fractional quantities', () {
        const invalidQuantities = [
          0.1,
          0.25,
          0.75,
          1.25,
          1.75,
          2.33,
          2.75,
        ];

        for (final unit in QuantityRules.fractionalUnits) {
          for (final quantity in invalidQuantities) {
            expect(
              QuantityRules.isValid(unit, quantity),
              isFalse,
              reason: '$quantity $unit should be invalid',
            );
          }
        }
      });
    });

    group('Metric quantity validation', () {
      test('accepts up to three decimal places', () {
        const validQuantities = [
          0.001,
          0.01,
          0.1,
          0.125,
          0.5,
          1.0,
          1.25,
          1.234,
          250.5,
        ];

        for (final unit in QuantityRules.metricUnits) {
          for (final quantity in validQuantities) {
            expect(
              QuantityRules.isValid(unit, quantity),
              isTrue,
              reason: '$quantity $unit should be valid',
            );
          }
        }
      });

      test('rejects more than three decimal places', () {
        expect(
          QuantityRules.isValid('kg', 0.0001),
          isFalse,
        );

        expect(
          QuantityRules.isValid('kg', 1.2345),
          isFalse,
        );

        expect(
          QuantityRules.isValid('liter', 0.12345),
          isFalse,
        );

        expect(
          QuantityRules.isValid('gram', 250.1234),
          isFalse,
        );
      });
    });

    group('Invalid quantities', () {
      test('rejects null, zero and negative quantities', () {
        for (final unit in QuantityRules.selectableUnits) {
          expect(
            QuantityRules.isValid(unit, null),
            isFalse,
          );

          expect(
            QuantityRules.isValid(unit, 0),
            isFalse,
          );

          expect(
            QuantityRules.isValid(unit, -1),
            isFalse,
          );
        }
      });

      test('rejects non-finite quantities', () {
        for (final unit in QuantityRules.selectableUnits) {
          expect(
            QuantityRules.isValid(unit, double.nan),
            isFalse,
          );

          expect(
            QuantityRules.isValid(unit, double.infinity),
            isFalse,
          );

          expect(
            QuantityRules.isValid(
              unit,
              double.negativeInfinity,
            ),
            isFalse,
          );
        }
      });
    });

    group('Maximum stock validation', () {
      test('accepts quantities below or equal to stock', () {
        expect(
          QuantityRules.isValid(
            'butir',
            1.5,
            maximum: 2,
          ),
          isTrue,
        );

        expect(
          QuantityRules.isValid(
            'butir',
            2,
            maximum: 2,
          ),
          isTrue,
        );

        expect(
          QuantityRules.isValid(
            'kg',
            0.125,
            maximum: 0.5,
          ),
          isTrue,
        );
      });

      test('rejects quantities exceeding stock', () {
        expect(
          QuantityRules.isValid(
            'butir',
            2.5,
            maximum: 2,
          ),
          isFalse,
        );

        expect(
          QuantityRules.isValid(
            'pcs',
            3,
            maximum: 2,
          ),
          isFalse,
        );

        expect(
          QuantityRules.isValid(
            'kg',
            0.75,
            maximum: 0.5,
          ),
          isFalse,
        );
      });

      test('rejects invalid maximum stock', () {
        expect(
          QuantityRules.isValid(
            'kg',
            1,
            maximum: double.nan,
          ),
          isFalse,
        );

        expect(
          QuantityRules.isValid(
            'kg',
            1,
            maximum: double.infinity,
          ),
          isFalse,
        );

        expect(
          QuantityRules.isValid(
            'butir',
            0.5,
            maximum: 0,
          ),
          isFalse,
        );

        expect(
          QuantityRules.isValid(
            'pcs',
            1,
            maximum: -1,
          ),
          isFalse,
        );
      });
    });

    group('Maximum quantity calculation', () {
      test('strict units round down to whole quantities', () {
        expect(QuantityRules.maximum('pcs', 3.75), 3);
        expect(QuantityRules.maximum('pcs', 1.5), 1);
        expect(QuantityRules.maximum('ikat', 0.5), 0);
      });

      test('fractional units round down to half quantities', () {
        expect(QuantityRules.maximum('butir', 3.75), 3.5);
        expect(QuantityRules.maximum('butir', 1.25), 1);
        expect(QuantityRules.maximum('butir', 1.5), 1.5);
        expect(QuantityRules.maximum('butir', 0.5), 0.5);
        expect(QuantityRules.maximum('butir', 0.25), 0);
      });

      test('metric units round down to three decimals', () {
        expect(QuantityRules.maximum('kg', 1.2349), 1.234);
        expect(QuantityRules.maximum('kg', 0.125), 0.125);
        expect(QuantityRules.maximum('kg', 0.0001), 0);
      });

      test('invalid stock returns zero', () {
        expect(QuantityRules.maximum('kg', 0), 0);
        expect(QuantityRules.maximum('kg', -1), 0);

        expect(
          QuantityRules.maximum('kg', double.nan),
          0,
        );

        expect(
          QuantityRules.maximum('kg', double.infinity),
          0,
        );
      });
    });

    group('Quantity increments', () {
      test('fractional units increment by one half', () {
        expect(QuantityRules.step('butir'), 0.5);
        expect(QuantityRules.step('buah'), 0.5);
        expect(QuantityRules.step('potong'), 0.5);
      });

      test('kilogram and liter units increment by 0.1', () {
        expect(QuantityRules.step('kg'), 0.1);
        expect(QuantityRules.step('kilogram'), 0.1);
        expect(QuantityRules.step('l'), 0.1);
        expect(QuantityRules.step('liter'), 0.1);
        expect(QuantityRules.step('ltr'), 0.1);
      });

      test('other units increment by one', () {
        expect(QuantityRules.step('pcs'), 1);
        expect(QuantityRules.step('ikat'), 1);
        expect(QuantityRules.step('gram'), 1);
        expect(QuantityRules.step('ml'), 1);
      });

      test('increments normalize the unit', () {
        expect(QuantityRules.step(' BUTIR '), 0.5);
        expect(QuantityRules.step(' KG '), 0.1);
      });
    });

    group('Input hints', () {
      test('fractional units show half-unit guidance', () {
        expect(
          QuantityRules.hint('butir'),
          contains('jumlah bulat atau setengah'),
        );

        expect(
          QuantityRules.hint('buah'),
          contains('0,5'),
        );
      });

      test('metric units show decimal guidance', () {
        expect(
          QuantityRules.hint('kg'),
          contains('Boleh menggunakan desimal'),
        );
      });

      test('strict units show integer guidance', () {
        expect(
          QuantityRules.hint('pcs'),
          contains('Gunakan jumlah bulat'),
        );
      });
    });

    group('Strict input formatter', () {
      test('accepts whole numbers', () {
        expect(_format('pcs', '1', '2'), '2');
        expect(_format('pcs', '1', '100'), '100');
      });

      test('rejects decimal input', () {
        expect(_format('pcs', '1', '1,5'), '1');
        expect(_format('pcs', '1', '1.5'), '1');
        expect(_format('ikat', '2', '2,5'), '2');
      });

      test('rejects negative input and letters', () {
        expect(_format('pcs', '1', '-1'), '1');
        expect(_format('pcs', '1', 'abc'), '1');
        expect(_format('pcs', '1', '2a'), '1');
      });

      test('allows clearing the input', () {
        expect(_format('pcs', '1', ''), '');
      });
    });

    group('Fractional input formatter', () {
      test('accepts whole and half-unit input', () {
        expect(_format('butir', '1', '2'), '2');
        expect(_format('butir', '1', '0,5'), '0,5');
        expect(_format('butir', '1', '0.5'), '0.5');
        expect(_format('butir', '1', '1,5'), '1,5');
        expect(_format('buah', '1', '2,5'), '2,5');
        expect(_format('potong', '1', '3.5'), '3.5');
      });

      test('accepts decimal zero', () {
        expect(_format('butir', '1', '1,0'), '1,0');
        expect(_format('butir', '1', '2.0'), '2.0');
      });

      test('rejects unsupported fractions', () {
        expect(_format('butir', '1', '1,25'), '1');
        expect(_format('butir', '1', '1.75'), '1');
        expect(_format('butir', '1', '1,1'), '1');
        expect(_format('buah', '2', '2.3'), '2');
      });

      test('rejects negative input and letters', () {
        expect(_format('butir', '1', '-0,5'), '1');
        expect(_format('butir', '1', 'abc'), '1');
      });

      test('allows intermediate editing states', () {
        expect(_format('butir', '1', '1,'), '1,');
        expect(_format('butir', '1', '1.'), '1.');
        expect(_format('butir', '1', ''), '');
      });
    });

    group('Metric input formatter', () {
      test('accepts decimal commas and points', () {
        expect(_format('kg', '0', '0,5'), '0,5');
        expect(_format('kg', '0', '0.5'), '0.5');
        expect(_format('kg', '0', '0,125'), '0,125');
        expect(_format('kg', '0', '0.125'), '0.125');
      });

      test('rejects more than three decimal places', () {
        expect(
          _format('kg', '0,125', '0,1255'),
          '0,125',
        );

        expect(
          _format('kg', '0.125', '0.1255'),
          '0.125',
        );
      });

      test('rejects multiple decimal separators', () {
        expect(_format('kg', '1', '1,2,3'), '1');
        expect(_format('kg', '1', '1.2.3'), '1');
        expect(_format('kg', '1', '1,2.3'), '1');
      });

      test('rejects negative input and letters', () {
        expect(_format('kg', '1', '-1'), '1');
        expect(_format('kg', '1', 'abc'), '1');
        expect(_format('kg', '1', '1kg'), '1');
      });

      test('allows intermediate editing states', () {
        expect(_format('kg', '1', '1,'), '1,');
        expect(_format('kg', '1', '1.'), '1.');
        expect(_format('kg', '1', ''), '');
      });
    });
  });
}
