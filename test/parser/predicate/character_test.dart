import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:test/scaffolding.dart';

import '../../utils/checks.dart';

void main() {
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
}
