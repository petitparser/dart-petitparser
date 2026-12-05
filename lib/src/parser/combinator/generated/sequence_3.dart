// AUTO-GENERATED CODE: DO NOT EDIT

import 'package:meta/meta.dart';

import '../../../core/context.dart';
import '../../../core/parser.dart';
import '../../../core/result.dart';
import '../../../shared/pragma.dart';
import '../../action/map.dart';
import '../../utils/sequential.dart';
import 'sequence_4.dart';

/// Creates a [Parser] that consumes the 3 parsers passed as arguments in
/// sequence and returns a [Record] with the 3 positional parse results.
///
/// For example,
/// the parser `seq3(char('a'), char('b'), char('c'))`
/// returns `('a', 'b', 'c')`
/// for the input `'abc'`.
@useResult
Parser<(R1, R2, R3)> seq3<R1, R2, R3>(
  Parser<R1> parser1,
  Parser<R2> parser2,
  Parser<R3> parser3,
) => SequenceParser3<R1, R2, R3>(parser1, parser2, parser3);

/// Extension on a [Record] with 3 positional [Parser]s.
extension RecordOfParsersExtension3<R1, R2, R3>
    on (Parser<R1>, Parser<R2>, Parser<R3>) {
  /// Converts a [Record] of 3 positional parsers to a [Parser] that runs the
  /// parsers in sequence and returns a [Record] with 3 positional parse results.
  ///
  /// For example,
  /// the parser `(char('a'), char('b'), char('c')).toSequenceParser()`
  /// returns `('a', 'b', 'c')`
  /// for the input `'abc'`.
  @useResult
  Parser<(R1, R2, R3)> toSequenceParser() =>
      SequenceParser3<R1, R2, R3>($1, $2, $3);
}

/// A parser that consumes a sequence of 3 parsers and returns a [Record] with
/// 3 positional parse results.
class SequenceParser3<R1, R2, R3> extends Parser<(R1, R2, R3)>
    implements SequentialParser {
  /// Constructs a [SequenceParser3] from the given parsers.
  new(this.parser1, this.parser2, this.parser3);

  /// The first parser in this sequence.
  Parser<R1> parser1;

  /// The second parser in this sequence.
  Parser<R2> parser2;

  /// The third parser in this sequence.
  Parser<R3> parser3;

  @override
  Result<(R1, R2, R3)> parseOn(Context context) {
    final result1 = parser1.parseOn(context);
    if (result1 is Failure) return result1;
    final result2 = parser2.parseOn(result1);
    if (result2 is Failure) return result2;
    final result3 = parser3.parseOn(result2);
    if (result3 is Failure) return result3;
    return result3.success((result1.value, result2.value, result3.value));
  }

  @override
  int fastParseOn(String buffer, int position) {
    position = parser1.fastParseOn(buffer, position);
    if (position < 0) return -1;
    position = parser2.fastParseOn(buffer, position);
    if (position < 0) return -1;
    position = parser3.fastParseOn(buffer, position);
    if (position < 0) return -1;
    return position;
  }

  @override
  List<Parser> get children => [parser1, parser2, parser3];

  @override
  void replace(Parser source, Parser target) {
    super.replace(source, target);
    if (parser1 == source) parser1 = target as Parser<R1>;
    if (parser2 == source) parser2 = target as Parser<R2>;
    if (parser3 == source) parser3 = target as Parser<R3>;
  }

  @override
  SequenceParser3<R1, R2, R3> copy() =>
      SequenceParser3<R1, R2, R3>(parser1, parser2, parser3);

  /// Returns a parser that consumes the receiver followed by [other] in
  /// sequence and returns a [SequenceParser4] with the 4 positional
  /// parse results.
  ///
  /// Flattens into a strictly typed [Record] with 4 elements, preserving
  /// static type information.
  ///
  /// For example,
  /// the parser `char('a').then(char('b')).then(char('c')).then(char('d'))`
  /// returns `('a', 'b', 'c', 'd')`
  /// for the input `'abcd'`.
  @useResult
  SequenceParser4<R1, R2, R3, R4> then<R4>(Parser<R4> other) =>
      SequenceParser4<R1, R2, R3, R4>(parser1, parser2, parser3, other);
}

/// Extension on a [Record] with 3 positional values.
extension RecordOfValuesExtension3<T1, T2, T3> on (T1, T2, T3) {
  /// Converts this [Record] with 3 positional values to a new type [R] using
  /// the provided [callback] with 3 positional arguments.
  @preferInline
  R map<R>(R Function(T1, T2, T3) callback) => callback($1, $2, $3);
}

/// Extension on a [Parser] producing a [Record] of 3 positional values.
extension RecordParserExtension3<T1, T2, T3> on Parser<(T1, T2, T3)> {
  /// Maps a parsed [Record] to [R] using the provided [callback].
  ///
  /// See [MapParserExtension.map] for details.
  @useResult
  Parser<R> map3<R>(
    R Function(T1, T2, T3) callback, {
    bool hasSideEffects = false,
  }) => map((record) => record.map(callback), hasSideEffects: hasSideEffects);
}
