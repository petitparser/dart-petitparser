import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Extension on [String] to compute 1-based line and column locations.
extension LocationStringExtension on String {
  /// Computes the 1-based `(line, column)` location of [position] in this
  /// string.
  ///
  /// Optionally resumes scanning from an earlier [start] offset with its known
  /// [location] (defaults to offset `0` at `(line: 1, column: 1)`), allowing
  /// incremental lookups across tokens without rescanning from the beginning.
  ///
  /// Recognizes `\n`, `\r\n`, and `\r` line endings.
  @useResult
  ({int line, int column}) locationAt(
    int position, {
    int start = 0,
    ({int line, int column}) location = (line: 1, column: 1),
  }) {
    RangeError.checkValueInInterval(
      start,
      0,
      position <= 0 ? 0 : math.min(position, length),
      'start',
    );
    var (:line, :column) = location;
    var offset = start;
    final limit = math.min(position, length);
    for (var i = start; i < limit; i++) {
      switch (codeUnitAt(i)) {
        case 10:
          line++;
          column = 1;
          offset = i + 1;
        case 13:
          if (i + 1 < length && codeUnitAt(i + 1) == 10) {
            if (position == i + 1) {
              return (line: line, column: column + position - offset);
            }
            i++;
          }
          line++;
          column = 1;
          offset = i + 1;
      }
    }
    return (line: line, column: column + position - offset);
  }
}
