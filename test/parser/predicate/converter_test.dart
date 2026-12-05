import 'dart:typed_data';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:test/scaffolding.dart';

import '../../utils/checks.dart';

void main() {
  test('empty', () {
    final parser = ''.toParser();
    check(parser).isA<EpsilonParser<String>>();
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.equals('');
  });
  test('single char', () {
    final parser = 'a'.toParser();
    check(parser)
        .isA<SingleCharacterParser>()
        .predicate
        .isEqualToPredicate(const SingleCharPredicate(97));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('A').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
  });
  test('single char (message)', () {
    final parser = 'a'.toParser(message: 'first letter');
    check(parser)
        .isA<SingleCharacterParser>()
        .predicate
        .isEqualToPredicate(const SingleCharPredicate(97));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('A').isFailure
      ..isAtStart
      ..message.equals('first letter');
  });
  test('single char (case-insensitive)', () {
    final parser = 'a'.toParser(ignoreCase: true);
    check(parser).isA<SingleCharacterParser>().predicate.isEqualToPredicate(
      LookupCharPredicate(65, 97, Uint32List.fromList([1, 1])),
    );
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('A').isSuccess
      ..isAtEnd
      ..value.equals('A');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" (case-insensitive) expected');
  });
  test('single char (unicode)', () {
    final parser = '🂓'.toParser(unicode: true);
    check(parser)
        .isA<UnicodeCharacterParser>()
        .predicate
        .isEqualToPredicate(const SingleCharPredicate(127123));
    check(parser).parse('🂓').isSuccess
      ..isAtEnd
      ..value.equals('🂓');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"🂓" expected');
  });
  test('pattern', () {
    final parser = 'a-z'.toParser(isPattern: true);
    check(parser)
        .isA<SingleCharacterParser>()
        .predicate
        .isEqualToPredicate(const RangeCharPredicate(97, 122));
    check(parser).parse('x').isSuccess
      ..isAtEnd
      ..value.equals('x');
    check(parser).parse('X').isFailure
      ..isAtStart
      ..message.equals('[a-z] expected');
  });
  test('pattern (message)', () {
    final parser = 'a-z'.toParser(isPattern: true, message: 'letter expected');
    check(parser)
        .isA<SingleCharacterParser>()
        .predicate
        .isEqualToPredicate(const RangeCharPredicate(97, 122));
    check(parser).parse('x').isSuccess
      ..isAtEnd
      ..value.equals('x');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('letter expected');
  });
  test('pattern (case-insensitive)', () {
    final parser = 'a-z'.toParser(isPattern: true, ignoreCase: true);
    check(parser).isA<SingleCharacterParser>().predicate.isEqualToPredicate(
      LookupCharPredicate(65, 122, Uint32List.fromList([67108863, 67108863])),
    );
    check(parser).parse('x').isSuccess
      ..isAtEnd
      ..value.equals('x');
    check(parser).parse('X').isSuccess
      ..isAtEnd
      ..value.equals('X');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('[a-z] (case-insensitive) expected');
  });
  test('pattern (unicode)', () {
    final parser = '🂡-🂪'.toParser(isPattern: true, unicode: true);
    check(parser)
        .isA<UnicodeCharacterParser>()
        .predicate
        .isEqualToPredicate(const RangeCharPredicate(127137, 127146));
    check(parser).parse('🂡').isSuccess
      ..isAtEnd
      ..value.equals('🂡');
    check(parser).parse('🂧').isSuccess
      ..isAtEnd
      ..value.equals('🂧');
    check(parser).parse('🂓').isFailure
      ..isAtStart
      ..message.equals('[🂡-🂪] expected');
  });
  test('string', () {
    final parser = 'foo'.toParser();
    check(parser).isA<StringParser>();
    check(parser).parse('foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(parser).parse('Foo').isFailure
      ..isAtStart
      ..message.equals('"foo" expected');
  });
  test('string (message)', () {
    final parser = 'foo'.toParser(message: 'special expected');
    check(parser).isA<StringParser>();
    check(parser).parse('foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(parser).parse('bar').isFailure
      ..isAtStart
      ..message.equals('special expected');
  });
  test('string (case-insensitive)', () {
    final parser = 'foo'.toParser(ignoreCase: true);
    check(parser).isA<StringIgnoreCaseParser>();
    check(parser).parse('foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(parser).parse('Foo').isSuccess
      ..isAtEnd
      ..value.equals('Foo');
    check(parser).parse('bar').isFailure
      ..isAtStart
      ..message.equals('"foo" (case-insensitive) expected');
  });
  test('deprecated caseInsensitive', () {
    // ignore: deprecated_member_use_from_same_package
    final charParser = 'a'.toParser(caseInsensitive: true);
    check(charParser).parse('A').isSuccess
      ..isAtEnd
      ..value.equals('A');
    // ignore: deprecated_member_use_from_same_package
    final patternParser = 'a-c'.toParser(
      isPattern: true,
      caseInsensitive: true,
    );
    check(patternParser).parse('B').isSuccess
      ..isAtEnd
      ..value.equals('B');
    // ignore: deprecated_member_use_from_same_package
    final stringParser = 'foo'.toParser(caseInsensitive: true);
    check(stringParser).parse('FOO').isSuccess
      ..isAtEnd
      ..value.equals('FOO');
  });
}
