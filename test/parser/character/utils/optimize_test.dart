import 'dart:math';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';
import 'package:petitparser/src/parser/character/utils/optimize.dart';
import 'package:test/scaffolding.dart';

void main() {
  group('stress', () {
    void stress(
      CharacterPredicate Function(List<RangeCharPredicate>) factory, {
      int repeat = 1000,
      int size = 1000,
      int maxGap = 100,
      int maxRange = 100,
      int seed = 81728392,
    }) {
      final random = Random(seed);
      for (var i = 0; i < repeat; i++) {
        var start = random.nextInt(maxGap);
        final ranges = <RangeCharPredicate>[];
        final included = List<bool>.filled(size + 1, false);
        while (true) {
          final end = start + random.nextInt(maxRange);
          if (end > size) break;
          ranges.add(RangeCharPredicate(start, end));
          included.fillRange(start, end + 1, true);
          start = random.nextInt(maxGap) + end + 1;
        }
        final predicate = factory(ranges);
        for (var i = 0; i <= size; i++) {
          check(predicate.test(i)).equals(included[i]);
        }
      }
    }

    test('lookup', () => stress(LookupCharPredicate.fromRanges));
    test('ranges', () => stress(RangesCharPredicate.fromRanges));
  });
  group('optimize', () {
    test('full range without zero', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(1, 65536),
      ], unicode: false);
      check(predicate.test(0)).isFalse;
      check(predicate.test(1)).isTrue;
      check(predicate.test(65536)).isTrue;
      check(predicate).not(.it()..equals(ConstantCharPredicate.any));
    });
    test('disjoint ranges summing to full count', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(1, 32768),
        const RangeCharPredicate(32770, 65537),
      ], unicode: false);
      check(predicate.test(0)).isFalse;
      check(predicate.test(32769)).isFalse;
      check(predicate).not(.it()..equals(ConstantCharPredicate.any));
    });
    test('unicode full range without zero', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(1, 0x10ffff + 1),
      ], unicode: true);
      check(predicate.test(0)).isFalse;
      check(predicate.test(1)).isTrue;
      check(predicate).not(.it()..equals(ConstantCharPredicate.any));
    });
    test('covers everything', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(0, 0xffff),
      ], unicode: false);
      check(predicate).equals(ConstantCharPredicate.any);
    });
    test('covers everything (unicode)', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(0, 0x10ffff),
      ], unicode: true);
      check(predicate).equals(ConstantCharPredicate.any);
    });
    test('selects lookup for dense ranges', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(48, 57),
        const RangeCharPredicate(65, 90),
        const RangeCharPredicate(97, 122),
      ], unicode: false);
      check(predicate).isA<LookupCharPredicate>();
      check(predicate.test('a'.codeUnitAt(0))).isTrue;
      check(predicate.test('Z'.codeUnitAt(0))).isTrue;
      check(predicate.test('0'.codeUnitAt(0))).isTrue;
      check(predicate.test('?'.codeUnitAt(0))).isFalse;
    });
    test('selects ranges for sparse ranges with large span', () {
      final predicate = optimizedRanges([
        const RangeCharPredicate(97, 97),
        const RangeCharPredicate(0x10000, 0x10000),
      ], unicode: true);
      check(predicate).isA<RangesCharPredicate>();
      check(predicate.test(97)).isTrue;
      check(predicate.test(0x10000)).isTrue;
      check(predicate.test(98)).isFalse;
      check(predicate.test(0)).isFalse;
    });
  });
}
