import 'dart:typed_data';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:test/scaffolding.dart';

import 'utils/assertions.dart';
import 'utils/checks.dart';

void main() {
  group('character', () {
    const predicate = ConstantCharPredicate.any;
    test('single character', () {
      final parser = SingleCharacterParser.internal(
        predicate,
        'single character',
      );
      for (var code = 0; code <= 0xffff; code++) {
        final char = String.fromCharCode(code);
        check(parser).parse(char).isSuccess
          ..isAtEnd
          ..value.equals(char);
      }
    });
    test('any single character', () {
      final parser = AnySingleCharacterParser.internal(
        predicate,
        'any single character',
      );
      for (var code = 0; code <= 0xffff; code++) {
        final char = String.fromCharCode(code);
        check(parser).parse(char).isSuccess
          ..isAtEnd
          ..value.equals(char);
      }
    });
    test('unicode character', () {
      final parser = UnicodeCharacterParser.internal(
        predicate,
        'unicode character',
      );
      for (var code = 0; code <= 0x10ffff; code++) {
        final char = String.fromCharCode(code);
        check(parser).parse(char).isSuccess
          ..isAtEnd
          ..value.equals(char);
      }
    });
    test('any unicode character', () {
      final parser = AnyUnicodeCharacterParser.internal(
        predicate,
        'any unicode character',
      );
      for (var code = 0; code <= 0x10ffff; code++) {
        final char = String.fromCharCode(code);
        check(parser).parse(char).isSuccess
          ..isAtEnd
          ..value.equals(char);
      }
    });
    test('surrogate edge cases', () {
      final unicodeAny = any(unicode: true);
      final unicodeChar = char('😀', unicode: true);
      check(unicodeAny).parse('\uD800').isSuccess
        ..isAtEnd
        ..value.equals('\uD800');
      check(unicodeAny).parse('\uD800a').isSuccess
        ..position.equals(1)
        ..value.equals('\uD800');
      check(unicodeAny).parse('\uDC00').isSuccess
        ..isAtEnd
        ..value.equals('\uDC00');
      check(unicodeAny).parse('😀a').isSuccess
        ..position.equals(2)
        ..value.equals('😀');
      check(unicodeChar).parse('\uD800').isFailure.isAtStart;
      check(unicodeChar).parse('\uD800a').isFailure.isAtStart;
      check(unicodeChar).parse('\uDC00').isFailure.isAtStart;
      check(unicodeChar).parse('😀a').isSuccess
        ..position.equals(2)
        ..value.equals('😀');
    });
  });
  group('pattern', () {
    checkParserInvariants(PatternParser('42', 'number expected'));
    test('string', () {
      final parser = PatternParser('42', 'number expected');
      check(parser).parse('42').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('42')
            ..start.equals(0)
            ..end.equals(2),
        );
      check(parser).parse('4').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(parser).parse('43').isFailure
        ..isAtStart
        ..message.equals('number expected');
    });
    test('regexp', () {
      final parser = PatternParser(RegExp(r'\d+'), 'digits expected');
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('1')
            ..start.equals(0)
            ..end.equals(1),
        );
      check(parser).parse('12').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('12')
            ..start.equals(0)
            ..end.equals(2),
        );
      check(parser).parse('123').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('123')
            ..start.equals(0)
            ..end.equals(3),
        );
      check(parser).parse('1a').isSuccess
        ..position.equals(1)
        ..value.which(
          .it()
            ..match.equals('1')
            ..start.equals(0)
            ..end.equals(1),
        );
      check(parser).parse('').isFailure.isAtStart;
      check(parser).parse('a').isFailure.isAtStart;
      check(parser).parse('a1').isFailure.isAtStart;
    });
    test('regexp groups', () {
      final parser = PatternParser(
        RegExp(r'(\d+)\s*,\s*(\d+)'),
        'pair expected',
      );
      check(parser).parse('1,2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('1,2')
            ..groups.deepEquals(['1', '2']),
        );
      check(parser).parse('1, 2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('1, 2')
            ..groups.deepEquals(['1', '2']),
        );
      check(parser).parse('1 ,2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('1 ,2')
            ..groups.deepEquals(['1', '2']),
        );
      check(parser).parse('1 , 2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('1 , 2')
            ..groups.deepEquals(['1', '2']),
        );
      check(parser).parse('12,3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('12,3')
            ..groups.deepEquals(['12', '3']),
        );
      check(parser).parse('12, 3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('12, 3')
            ..groups.deepEquals(['12', '3']),
        );
      check(parser).parse('12 ,3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..match.equals('12 ,3')
            ..groups.deepEquals(['12', '3']),
        );
      check(PatternParser('a', 'msg1'))
        ..not(.it()..isDeepEqualTo(PatternParser('a', 'msg2')))
        ..not(.it()..isDeepEqualTo(PatternParser('b', 'msg1')));
    });
  });
  group('string', () {
    checkParserInvariants(string('foo'));
    test('default', () {
      final parser = string('foo');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('Foo').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
    });
    test('message', () {
      final parser = string('foo', message: 'special expected');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('Foo').isFailure
        ..isAtStart
        ..message.equals('special expected');
    });
  });
  group('string (ignore-case)', () {
    checkParserInvariants(string('foo', ignoreCase: true));
    test('default', () {
      final parser = string('foo', ignoreCase: true);
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('FOO').isSuccess
        ..isAtEnd
        ..value.equals('FOO');
      check(parser).parse('fOo').isSuccess
        ..isAtEnd
        ..value.equals('fOo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('foc').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
    });
    test('message', () {
      final parser = string('foo', message: 'special expected');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('Foc').isFailure
        ..isAtStart
        ..message.equals('special expected');
    });
    test('ascii boundaries and non-ascii', () {
      final ascii = string('@[`{', ignoreCase: true);
      check(ascii).parse('@[`{').isSuccess
        ..isAtEnd
        ..value.equals('@[`{');
      check(ascii).parse('`{`{').isFailure.isAtStart;
      check(ascii).parse('@[@{').isFailure.isAtStart;
      final umlaut = string('ä', ignoreCase: true);
      check(umlaut).parse('ä').isSuccess
        ..isAtEnd
        ..value.equals('ä');
      check(umlaut).parse('Ä').isFailure.isAtStart;
      check(string('', ignoreCase: true)).parse('').isSuccess
        ..isAtEnd
        ..value.equals('');
      check(string('a')).not(.it()..isDeepEqualTo(string('b')));
      check(string('a', message: 'm1'))
          .not(.it()..isDeepEqualTo(string('a', message: 'm2')));
    });
  });
  group('predicate', () {
    final parser = predicate(3, (value) => value == 'foo', 'foo expected');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
    });
    test('failure (predicate)', () {
      check(parser).parse('bar').isFailure
        ..isAtStart
        ..message.equals('foo expected');
    });
    test('failure (length)', () {
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('foo expected');
      check(predicate(3, (v) => true, 'a'))
        ..not(.it()..isDeepEqualTo(predicate(4, (v) => true, 'a')))
        ..not(.it()..isDeepEqualTo(predicate(3, (v) => true, 'b')));
    });
  });
  group('convert', () {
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
      final parser = 'a-z'.toParser(
        isPattern: true,
        message: 'letter expected',
      );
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
  });
}
