import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/digit.dart';
import 'package:petitparser/src/parser/character/predicate/letter.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/lowercase.dart';
import 'package:petitparser/src/parser/character/predicate/not.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';
import 'package:petitparser/src/parser/character/predicate/uppercase.dart';
import 'package:petitparser/src/parser/character/predicate/whitespace.dart';
import 'package:petitparser/src/parser/character/predicate/word.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

class _CustomParser extends Parser<String> {
  new(this.tag);

  final String tag;

  @override
  Result<String> parseOn(Context context) => context.failure(tag);

  @override
  _CustomParser copy() => _CustomParser(tag);

  @override
  bool hasEqualProperties(_CustomParser other) =>
      super.hasEqualProperties(other) && tag == other.tag;
}

class _CustomPredicate extends CharacterPredicate {
  const new(this.code);

  final int code;

  @override
  bool test(int charCode) => charCode == code;

  @override
  bool isEqualTo(CharacterPredicate other) =>
      other is _CustomPredicate && code == other.code;
}

void main() {
  test('parse()', () {
    final parser = char('a');
    check(parser.parse('a')).isSuccess;
    check(parser.parse('b')).isFailure;
  });
  test('parse (start)', () {
    final parser = char('b');
    check(parser.parse('abc', start: 0)).isFailure;
    check(parser.parse('abc', start: 1)).isSuccess;
    check(parser.parse('abc', start: 2)).isFailure;
    check(parser.parse('abc', start: 3)).isFailure;
  });
  test('start bounds validation', () {
    final parser = char('a');
    check(() => parser.parse('abc', start: -1)).throws<RangeError>();
    check(() => parser.parse('abc', start: 4)).throws<RangeError>();
  });
  test('parse, accept, and fastParseOn with non-zero start', () {
    void verifyOffset<R>(
      Parser<R> parser,
      String input,
      int start,
      int expectedEnd,
    ) =>
        check(parser)
            .parse(input, start: start)
            .isSuccess
            .position
            .equals(expectedEnd);

    verifyOffset(char('😀', unicode: true), 'xx😀y', 2, 4);
    verifyOffset(newline(), 'xx\r\ny', 2, 4);
    verifyOffset(string('AbC', ignoreCase: true), 'xxaBcy', 2, 5);
    verifyOffset(letter().plusString(), '12abc34', 2, 5);
    verifyOffset(letter().plusGreedy(digit()), '12abc3d', 2, 5);
    verifyOffset(letter().plusLazy(digit()), '12abc3d', 2, 5);
    verifyOffset(digit().plusSeparated(char(',')), 'xx1,2,3y', 2, 7);
    verifyOffset(letter().plus().trim(), 'xx  abc  y', 2, 9);
    verifyOffset(letter().plus().token(), '12abc34', 2, 5);
    // ignore: petitparser_tools/character_repeater
    verifyOffset(letter().plus().flatten(), '12abc34', 2, 5);
    verifyOffset(position(), 'abcd', 2, 2);
  });
  test('isEqualTo with explicit seen set', () {
    final p1 = seq2(char('a'), char('b'));
    final p2 = seq2(char('a'), char('b'));
    final p3 = seq2(char('a'), char('c'));
    final p4 = seq3(char('a'), char('b'), char('c'));
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p2, <Parser>{})).isTrue;
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p3, <Parser>{})).isFalse;
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p4, <Parser>{})).isFalse;
  });
  test('hasEqualChildren deprecated fallback', () {
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(char('a').hasEqualChildren(char('a'), <Parser>{})).isTrue;
    final ab = seq2(char('a'), char('b'));
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      ab.hasEqualChildren(seq2(char('a'), char('b')), <Parser>{}),
    ).isTrue;
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      ab.hasEqualChildren(seq2(char('a'), char('c')), <Parser>{}),
    ).isFalse;
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      ab.hasEqualChildren(seq3(char('a'), char('b'), char('c')), <Parser>{}),
    ).isFalse;
    final rec1 = undefined<Object>();
    rec1.set(seq2(char('a'), rec1));
    final rec2 = undefined<Object>();
    rec2.set(seq2(char('a'), rec2));
    final rec3 = undefined<Object>();
    rec3.set(seq2(char('b'), rec3));
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(rec1.hasEqualChildren(rec2, <Parser>{})).isTrue;
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(rec1.hasEqualChildren(rec3, <Parser>{})).isFalse;
  });
  test('shared subparser DAG isEqualTo accuracy', () {
    final x = char('a').star();
    final y = char('a').star();
    final z = char('b').star();
    check(seq2(x, x)).isDeepEqualTo(seq2(y, y));
    check(seq2(x, x).isEqualTo(seq2(y, z))).isFalse;
    check(seq2(y, z).isEqualTo(seq2(x, x))).isFalse;
  });
  test('isEqualTo returns false for different child counts', () {
    final two = [char('a'), char('b')].toChoiceParser();
    final three = [char('a'), char('b'), char('c')].toChoiceParser();
    check(two.isEqualTo(three)).isFalse;
    check(three.isEqualTo(two)).isFalse;
  });
  group('equalHash', () {
    test('custom parser without override stays sound', () {
      final a1 = _CustomParser('a');
      final a2 = _CustomParser('a');
      final b = _CustomParser('b');
      check(a1).isDeepEqualTo(a2);
      check(a1.equalHash).equals(b.equalHash);
      check(a1).not(.it()..isDeepEqualTo(b));
    });
    test('custom predicate without override uses runtimeType hash', () {
      const p1 = _CustomPredicate(65);
      const p2 = _CustomPredicate(65);
      const p3 = _CustomPredicate(66);
      check(p1.equalHash).equals(p1.runtimeType.hashCode);
      check(p1).isEqualToPredicate(p2);
      check(CharacterParser(p1, 'p')).isDeepEqualTo(CharacterParser(p2, 'p'));
      check(CharacterParser(p1, 'p'))
          .not(.it()..isDeepEqualTo(CharacterParser(p3, 'p')));
    });
    test('built-in predicates match equalHash', () {
      final predicates = <(CharacterPredicate, CharacterPredicate)>[
        (const SingleCharPredicate(97), const SingleCharPredicate(97)),
        (const ConstantCharPredicate(true), const ConstantCharPredicate(true)),
        (const DigitCharPredicate(), const DigitCharPredicate()),
        (const LetterCharPredicate(), const LetterCharPredicate()),
        (
          LookupCharPredicate.fromRanges(const [
            RangeCharPredicate(65, 70),
            RangeCharPredicate(97, 102),
          ]),
          LookupCharPredicate.fromRanges(const [
            RangeCharPredicate(65, 70),
            RangeCharPredicate(97, 102),
          ]),
        ),
        (const LowercaseCharPredicate(), const LowercaseCharPredicate()),
        (
          const NotCharPredicate(SingleCharPredicate(97)),
          const NotCharPredicate(SingleCharPredicate(97)),
        ),
        (const RangeCharPredicate(97, 122), const RangeCharPredicate(97, 122)),
        (
          RangesCharPredicate.fromRanges(const [
            RangeCharPredicate(0x0100, 0x0105),
            RangeCharPredicate(0x0500, 0x0505),
          ]),
          RangesCharPredicate.fromRanges(const [
            RangeCharPredicate(0x0100, 0x0105),
            RangeCharPredicate(0x0500, 0x0505),
          ]),
        ),
        (const UppercaseCharPredicate(), const UppercaseCharPredicate()),
        (const WhitespaceCharPredicate(), const WhitespaceCharPredicate()),
        (const WordCharPredicate(), const WordCharPredicate()),
      ];
      for (final (first, second) in predicates) {
        check(first).isEqualToPredicate(second);
      }
      check(const SingleCharPredicate(97).equalHash)
          .not(.it()..equals(const SingleCharPredicate(98).equalHash));
      check(const ConstantCharPredicate(true).equalHash)
          .not(.it()..equals(const ConstantCharPredicate(false).equalHash));
      check(const RangeCharPredicate(97, 122).equalHash)
          .not(.it()..equals(const RangeCharPredicate(97, 121).equalHash));
      check(const NotCharPredicate(SingleCharPredicate(97)).equalHash).not(
        .it()
          ..equals(const NotCharPredicate(SingleCharPredicate(98)).equalHash),
      );
    });
    test('parsers with NaN, labels, repeaters, and actions', () {
      check(epsilonWith(double.nan))
          .not(.it()..isDeepEqualTo(epsilonWith(double.nan)));
      check(char('a').labeled('x')).isDeepEqualTo(char('a').labeled('x'));
      check(char('a').labeled('x').equalHash)
          .not(.it()..equals(char('a').labeled('y').equalHash));
      check(digit().plusString()).isDeepEqualTo(digit().plusString());
      check(digit().plusString().equalHash)
          .not(.it()..equals(digit().starString().equalHash));
      check(char('a').not(message: 'no a'))
          .isDeepEqualTo(char('a').not(message: 'no a'));
      check(char('a').flatten(message: 'a'))
          .isDeepEqualTo(char('a').flatten(message: 'a'));
      check(char('a').end(message: 'eof'))
          .isDeepEqualTo(char('a').end(message: 'eof'));
      check(failure<String>(message: 'err'))
          .isDeepEqualTo(failure<String>(message: 'err'));
      check(char('a').optionalWith('x'))
          .isDeepEqualTo(char('a').optionalWith('x'));
      Result<String> handler(ContinuationFunction<String> c, Context ctx) =>
          c(ctx);
      check(char('a').callCC<String>(handler))
          .isDeepEqualTo(char('a').callCC<String>(handler));
      check([char('a'), char('b')].toChoiceParser())
          .isDeepEqualTo([char('a'), char('b')].toChoiceParser());
      check(ref0(() => char('a')).equalHash).isA<int>();
    });
    test('cyclic parsers compute equalHash without recursing', () {
      final rec1 = undefined<Object>();
      rec1.set(seq2(char('a'), rec1));
      final rec2 = undefined<Object>();
      rec2.set(seq2(char('a'), rec2));
      check(rec1).isDeepEqualTo(rec2);
    });
  });
}
