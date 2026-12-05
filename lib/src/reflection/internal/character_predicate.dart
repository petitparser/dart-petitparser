import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../parser/character/predicate.dart';
import '../../parser/character/predicate/char.dart';
import '../../parser/character/predicate/constant.dart';
import '../../parser/character/predicate/digit.dart';
import '../../parser/character/predicate/letter.dart';
import '../../parser/character/predicate/lookup.dart';
import '../../parser/character/predicate/lowercase.dart';
import '../../parser/character/predicate/not.dart';
import '../../parser/character/predicate/range.dart';
import '../../parser/character/predicate/ranges.dart';
import '../../parser/character/predicate/uppercase.dart';
import '../../parser/character/predicate/whitespace.dart';
import '../../parser/character/predicate/word.dart';

const _maxCodeUnit = 0xffff;

const _digitRanges = [RangeCharPredicate(48, 57)];
const _lowercaseRanges = [RangeCharPredicate(97, 122)];
const _uppercaseRanges = [RangeCharPredicate(65, 90)];
const _letterRanges = [RangeCharPredicate(65, 90), RangeCharPredicate(97, 122)];
const _wordRanges = [
  RangeCharPredicate(48, 57),
  RangeCharPredicate(65, 90),
  RangeCharPredicate(95, 95),
  RangeCharPredicate(97, 122),
];
const _whitespaceRanges = [
  RangeCharPredicate(0x09, 0x0D),
  RangeCharPredicate(0x20, 0x20),
  RangeCharPredicate(0x85, 0x85),
  RangeCharPredicate(0xA0, 0xA0),
  RangeCharPredicate(0x1680, 0x1680),
  RangeCharPredicate(0x2000, 0x200A),
  RangeCharPredicate(0x2028, 0x2029),
  RangeCharPredicate(0x202F, 0x202F),
  RangeCharPredicate(0x205F, 0x205F),
  RangeCharPredicate(0x3000, 0x3000),
  RangeCharPredicate(0xFEFF, 0xFEFF),
];

// Converts a built-in [CharacterPredicate] into sorted, merged code-unit
// ranges, or `null` for unknown predicate implementations.
@internal
List<RangeCharPredicate>? characterPredicateRanges(
  CharacterPredicate predicate,
) => switch (predicate) {
  ConstantCharPredicate(constant: true) => const [
    RangeCharPredicate(0, _maxCodeUnit),
  ],
  ConstantCharPredicate(constant: false) => const [],
  SingleCharPredicate(:final charCode) => [
    RangeCharPredicate(charCode, charCode),
  ],
  RangeCharPredicate() => [predicate],
  RangesCharPredicate(:final ranges) => _mergeRanges([
    for (var i = 0; i < ranges.length; i += 2)
      RangeCharPredicate(ranges[i], ranges[i + 1]),
  ]),
  LookupCharPredicate(:final start, :final stop) => _scanPredicate(
    predicate,
    start,
    stop,
  ),
  DigitCharPredicate() => _digitRanges,
  LowercaseCharPredicate() => _lowercaseRanges,
  UppercaseCharPredicate() => _uppercaseRanges,
  LetterCharPredicate() => _letterRanges,
  WordCharPredicate() => _wordRanges,
  WhitespaceCharPredicate() => _whitespaceRanges,
  NotCharPredicate(:final predicate) => switch (characterPredicateRanges(
    predicate,
  )) {
    final inner? => _complementRanges(inner),
    null => null,
  },
  _ => null,
};

// Returns `true` if every character matched by [inner] is also matched by
// [outer].
@internal
bool characterPredicateSubsumes(
  CharacterPredicate outer,
  CharacterPredicate inner,
) {
  final outerRanges = characterPredicateRanges(outer);
  final innerRanges = characterPredicateRanges(inner);
  if (outerRanges == null || innerRanges == null) return false;
  var outerIndex = 0;
  for (final range in innerRanges) {
    while (outerIndex < outerRanges.length &&
        outerRanges[outerIndex].stop < range.start) {
      outerIndex++;
    }
    if (outerIndex == outerRanges.length) return false;
    final current = outerRanges[outerIndex];
    if (current.start > range.start || range.stop > current.stop) {
      return false;
    }
  }
  return true;
}

List<RangeCharPredicate> _scanPredicate(
  CharacterPredicate predicate,
  int start,
  int stop,
) {
  final result = <RangeCharPredicate>[];
  var rangeStart = -1;
  for (var code = start; code <= stop; code++) {
    if (predicate.test(code)) {
      rangeStart = rangeStart < 0 ? code : rangeStart;
    } else if (rangeStart >= 0) {
      result.add(RangeCharPredicate(rangeStart, code - 1));
      rangeStart = -1;
    }
  }
  if (rangeStart >= 0) {
    result.add(RangeCharPredicate(rangeStart, stop));
  }
  return result;
}

List<RangeCharPredicate> _mergeRanges(List<RangeCharPredicate> ranges) {
  if (ranges.length <= 1) return ranges;
  ranges.sort(
    (a, b) => a.start != b.start ? a.start - b.start : a.stop - b.stop,
  );
  final result = <RangeCharPredicate>[ranges.first];
  for (var i = 1; i < ranges.length; i++) {
    final next = ranges[i];
    final last = result.last;
    if (last.stop + 1 >= next.start) {
      result[result.length - 1] = RangeCharPredicate(
        last.start,
        math.max(last.stop, next.stop),
      );
    } else {
      result.add(next);
    }
  }
  return result;
}

List<RangeCharPredicate> _complementRanges(List<RangeCharPredicate> ranges) {
  final result = <RangeCharPredicate>[];
  var cursor = 0;
  for (final range in ranges) {
    if (cursor < range.start) {
      result.add(RangeCharPredicate(cursor, range.start - 1));
    }
    cursor = math.max(cursor, range.stop + 1);
  }
  if (cursor <= _maxCodeUnit) {
    result.add(RangeCharPredicate(cursor, _maxCodeUnit));
  }
  return result;
}
