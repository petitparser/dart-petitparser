import 'dart:math' as math;

import '../predicate.dart';
import '../predicate/char.dart';
import '../predicate/constant.dart';
import '../predicate/lookup.dart';
import '../predicate/range.dart';
import '../predicate/ranges.dart';

// Creates an optimized character predicate from a string.
CharacterPredicate optimizedString(
  String string, {
  required bool unicode,
  bool ignoreCase = false,
}) {
  final ranges = (unicode ? string.runes : string.codeUnits).map(
    (value) => RangeCharPredicate(value, value),
  );
  return optimizedRanges(
    ignoreCase ? expandCaseRanges(ranges, unicode: unicode) : ranges,
    unicode: unicode,
  );
}

// Creates an optimized predicate from a list of range predicates.
CharacterPredicate optimizedRanges(
  Iterable<RangeCharPredicate> ranges, {
  required bool unicode,
}) {
  // 1. Sort the ranges:
  final sortedRanges = List.of(ranges, growable: false);
  sortedRanges.sort(
    (first, second) => first.start != second.start
        ? first.start - second.start
        : first.stop - second.stop,
  );

  // 2. Merge adjacent or overlapping ranges:
  final mergedRanges = <RangeCharPredicate>[];
  for (final thisRange in sortedRanges) {
    if (mergedRanges.isEmpty) {
      mergedRanges.add(thisRange);
    } else {
      final lastRange = mergedRanges.last;
      if (lastRange.stop + 1 >= thisRange.start) {
        // The ranges are sorted by (start, stop), so `thisRange` can still be
        // fully contained in `lastRange`; take the larger stop, or the merge
        // would drop the characters between the two stops.
        final characterRange = RangeCharPredicate(
          lastRange.start,
          math.max(lastRange.stop, thisRange.stop),
        );
        mergedRanges[mergedRanges.length - 1] = characterRange;
      } else {
        mergedRanges.add(thisRange);
      }
    }
  }

  // 3. Build the best resulting predicate:
  if (mergedRanges.isEmpty) {
    return ConstantCharPredicate.none;
  } else if (mergedRanges.length == 1) {
    final range = mergedRanges[0];
    if (range.start <= 0 && range.stop >= (unicode ? 0x10ffff : 0xffff)) {
      return ConstantCharPredicate.any;
    } else if (range.start == range.stop) {
      return SingleCharPredicate(range.start);
    } else {
      return range;
    }
  } else {
    // Prefer O(1) table lookup when the bitset is compact (<= 1 KB, e.g. ASCII
    // and contiguous scripts). Switch to O(log N) binary search on flat ranges
    // when a large code point span would cause excessive bitset allocations and
    // L1 data cache eviction for relatively few ranges.
    final lookupBytes =
        (mergedRanges.last.stop - mergedRanges.first.start + 32) >> 3;
    final rangesBytes = mergedRanges.length * 8;
    if (lookupBytes > 1024 && rangesBytes < (lookupBytes >> 3)) {
      return RangesCharPredicate.fromRanges(mergedRanges);
    }
    return LookupCharPredicate.fromRanges(mergedRanges);
  }
}

// Expands [ranges] to include lower- and upper-case variants of each code
// point.
Iterable<RangeCharPredicate> expandCaseRanges(
  Iterable<RangeCharPredicate> ranges, {
  required bool unicode,
}) sync* {
  for (final range in ranges) {
    yield range;
    if (range.start <= 0 && range.stop >= (unicode ? 0x10ffff : 0xffff)) {
      continue;
    }
    for (var code = range.start; code <= range.stop; code++) {
      final char = String.fromCharCode(code);
      final lower = char.toLowerCase();
      final upper = char.toUpperCase();
      final lowerCodes = unicode ? lower.runes : lower.codeUnits;
      if (lower != char && lowerCodes.length == 1) {
        yield RangeCharPredicate(lowerCodes.first, lowerCodes.first);
      }
      final upperCodes = unicode ? upper.runes : upper.codeUnits;
      if (upper != char && upperCodes.length == 1) {
        yield RangeCharPredicate(upperCodes.first, upperCodes.first);
      }
    }
  }
}
