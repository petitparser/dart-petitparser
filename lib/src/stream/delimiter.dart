import 'dart:math' as math;

import '../core/parser.dart';
import '../parser/action/cast.dart';
import '../parser/action/cast_list.dart';
import '../parser/action/constant.dart';
import '../parser/action/flatten.dart';
import '../parser/action/map.dart';
import '../parser/action/token.dart';
import '../parser/action/trim.dart';
import '../parser/character/predicate/char.dart';
import '../parser/combinator/choice.dart';
import '../parser/combinator/delegate.dart';
import '../parser/combinator/settable.dart';
import '../parser/misc/end.dart';
import '../parser/misc/epsilon.dart';
import '../parser/misc/failure.dart';
import '../parser/misc/label.dart';
import '../parser/misc/newline.dart';
import '../parser/misc/position.dart';
import '../parser/predicate/predicate.dart';
import '../parser/predicate/single_character.dart';
import '../parser/predicate/string.dart';
import '../parser/predicate/unicode_character.dart';
import '../parser/repeater/separated.dart';
import '../parser/utils/sequential.dart';
import '../reflection/iterable.dart';

/// Internal helper for delimiter-accelerated searching across streams and iterables.
class DelimiterSearcher {
  /// Creates a [DelimiterSearcher] for the specified [delimiter].
  new(this.delimiter)
    : _literal = _extractLiteral(delimiter),
      _overlap = _parserOverlap(delimiter, <Parser>{});

  /// The delimiter parser.
  final Parser<dynamic> delimiter;

  /// Precomputed literal string or single character for fast searching.
  final String? _literal;

  /// The maximum overlap across chunk boundaries for this delimiter.
  final int _overlap;

  /// The maximum overlap across chunk boundaries for this delimiter.
  int get overlap => _overlap;

  /// Finds the next occurrence of [delimiter] in [buffer] starting from [start].
  ///
  /// Returns the start position of the match, or `-1` if no candidate is found.
  int find(String buffer, int start) {
    if (start > buffer.length) return -1;
    final literal = _literal;
    if (literal != null) {
      return buffer.indexOf(literal, start);
    }
    for (var i = start; i <= buffer.length; i++) {
      if (delimiter.fastParseOn(buffer, i) >= 0) {
        return i;
      }
    }
    return -1;
  }

  static String? _extractLiteral(Parser delimiter) {
    final seen = <Parser>{};
    var current = delimiter;
    while (seen.add(current)) {
      if (current is FlattenParser ||
          current is LabelParser ||
          current is SettableParser ||
          current is TokenParser ||
          current is CastParser ||
          current is CastListParser ||
          current is ConstantParser ||
          current is MapParser) {
        current = (current as DelegateParser).delegate;
      } else {
        break;
      }
    }
    if (current is StringParser && current is! StringIgnoreCaseParser) {
      return current.literal;
    }
    if (current case SingleCharacterParser(
      predicate: SingleCharPredicate(:final charCode),
    )) {
      return String.fromCharCode(charCode);
    }
    if (current
        case UnicodeCharacterParser(
          predicate: SingleCharPredicate(:final charCode),
        )
        when charCode < 0xD800 || charCode > 0xDFFF) {
      return String.fromCharCode(charCode);
    }
    return null;
  }

  static int _parserOverlap(Parser? parser, Set<Parser> seen) {
    if (parser == null || !seen.add(parser)) return 0;
    final result = _computeParserOverlap(parser, seen);
    seen.remove(parser);
    return result;
  }

  static int _computeParserOverlap(Parser parser, Set<Parser> seen) {
    if (parser is StringParser) {
      return math.max(0, parser.literal.length - 1);
    }
    if (parser is SingleCharacterParser) {
      return 0;
    }
    if (parser is UnicodeCharacterParser) {
      if (parser.predicate case SingleCharPredicate(:final charCode)
          when charCode <= 0xFFFF) {
        return 0;
      }
      return 1;
    }
    if (parser is NewlineParser) {
      return 1;
    }
    if (parser is PredicateParser) {
      return math.max(0, parser.length - 1);
    }
    if (parser is ChoiceParser) {
      var max = 0;
      for (final child in parser.children) {
        max = math.max(max, _parserOverlap(child, seen));
      }
      return max;
    }
    if (parser is SequentialParser &&
        parser is! TrimmingParser &&
        parser is! SeparatedRepeatingParser) {
      var total = 0;
      for (final child in parser.children) {
        final childLength = _parserLength(child, seen);
        if (childLength == null) return 0;
        total += childLength;
      }
      return math.max(0, total - 1);
    }
    if (parser is DelegateParser) {
      return _parserOverlap(parser.delegate, seen);
    }
    return 0;
  }

  static int? _parserLength(Parser parser, Set<Parser> seen) {
    if (!seen.add(parser)) return null;
    final result = _computeParserLength(parser, seen);
    seen.remove(parser);
    return result;
  }

  static int? _computeParserLength(Parser parser, Set<Parser> seen) {
    if (parser is StringParser) return parser.literal.length;
    if (parser is SingleCharacterParser) return 1;
    if (parser is UnicodeCharacterParser) {
      if (parser.predicate case SingleCharPredicate(:final charCode)
          when charCode <= 0xFFFF) {
        return 1;
      }
      return 2;
    }
    if (parser is NewlineParser) return 2;
    if (parser is PredicateParser) return parser.length;
    if (parser is EpsilonParser ||
        parser is PositionParser ||
        parser is EndOfInputParser ||
        parser is FailureParser) {
      return 0;
    }
    if (parser is ChoiceParser) {
      var max = 0;
      for (final child in parser.children) {
        final childLength = _parserLength(child, seen);
        if (childLength == null) return null;
        max = math.max(max, childLength);
      }
      return max;
    }
    if (parser is SequentialParser &&
        parser is! TrimmingParser &&
        parser is! SeparatedRepeatingParser) {
      var total = 0;
      for (final child in parser.children) {
        final childLength = _parserLength(child, seen);
        if (childLength == null) return null;
        total += childLength;
      }
      return total;
    }
    if (parser is DelegateParser) {
      return _parserLength(parser.delegate, seen);
    }
    return null;
  }
}

/// Returns the maximum overlap (`length - 1`) of atomic multi-code-unit parsers
/// reachable from [parser] for scanned chunk-boundary carrying.
int maxAtomicOverlap(Parser parser) {
  var max = 0;
  for (final each in allParser(parser)) {
    if (each is StringParser) {
      max = math.max(max, each.literal.length - 1);
    } else if (each is PredicateParser) {
      max = math.max(max, each.length - 1);
    } else if (each is UnicodeCharacterParser) {
      if (each.predicate case SingleCharPredicate(:final charCode)
          when charCode <= 0xFFFF) {
        continue;
      }
      max = math.max(max, 1);
    } else if (each is NewlineParser) {
      max = math.max(max, 1);
    }
  }
  return max;
}
