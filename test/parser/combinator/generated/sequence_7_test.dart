// AUTO-GENERATED CODE: DO NOT EDIT

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../../utils/assertions.dart';
import '../../../utils/checks.dart';

void main() {
  group('seq7', () {
    final parser = seq7(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
    );
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefg').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcdefg*').isSuccess
        ..position.equals(7)
        ..value.equals(record);
    });
    test('failure at 0', () {
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('*').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
    });
    test('failure at 1', () {
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"b" expected');
      check(parser).parse('a*').isFailure
        ..position.equals(1)
        ..message.equals('"b" expected');
    });
    test('failure at 2', () {
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('"c" expected');
      check(parser).parse('ab*').isFailure
        ..position.equals(2)
        ..message.equals('"c" expected');
    });
    test('failure at 3', () {
      check(parser).parse('abc').isFailure
        ..position.equals(3)
        ..message.equals('"d" expected');
      check(parser).parse('abc*').isFailure
        ..position.equals(3)
        ..message.equals('"d" expected');
    });
    test('failure at 4', () {
      check(parser).parse('abcd').isFailure
        ..position.equals(4)
        ..message.equals('"e" expected');
      check(parser).parse('abcd*').isFailure
        ..position.equals(4)
        ..message.equals('"e" expected');
    });
    test('failure at 5', () {
      check(parser).parse('abcde').isFailure
        ..position.equals(5)
        ..message.equals('"f" expected');
      check(parser).parse('abcde*').isFailure
        ..position.equals(5)
        ..message.equals('"f" expected');
    });
    test('failure at 6', () {
      check(parser).parse('abcdef').isFailure
        ..position.equals(6)
        ..message.equals('"g" expected');
      check(parser).parse('abcdef*').isFailure
        ..position.equals(6)
        ..message.equals('"g" expected');
    });
    test('toSequenceParser()', () {
      final alternate = (
        char('a'),
        char('b'),
        char('c'),
        char('d'),
        char('e'),
        char('f'),
        char('g'),
      ).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a')
          .then(char('b'))
          .then(char('c'))
          .then(char('d'))
          .then(char('e'))
          .then(char('f'))
          .then(char('g'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map7', () {
    final parser = seq7(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
    ).map7((a, b, c, d, e, f, g) => '$a$b$c$d$e$f$g');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefg').isSuccess
        ..isAtEnd
        ..value.equals('abcdefg');
      check(parser).parse('abcdefg*').isSuccess
        ..position.equals(7)
        ..value.equals('abcdefg');
    });
    test('failure at 0', () {
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('*').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
    });
    test('failure at 1', () {
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"b" expected');
      check(parser).parse('a*').isFailure
        ..position.equals(1)
        ..message.equals('"b" expected');
    });
    test('failure at 2', () {
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('"c" expected');
      check(parser).parse('ab*').isFailure
        ..position.equals(2)
        ..message.equals('"c" expected');
    });
    test('failure at 3', () {
      check(parser).parse('abc').isFailure
        ..position.equals(3)
        ..message.equals('"d" expected');
      check(parser).parse('abc*').isFailure
        ..position.equals(3)
        ..message.equals('"d" expected');
    });
    test('failure at 4', () {
      check(parser).parse('abcd').isFailure
        ..position.equals(4)
        ..message.equals('"e" expected');
      check(parser).parse('abcd*').isFailure
        ..position.equals(4)
        ..message.equals('"e" expected');
    });
    test('failure at 5', () {
      check(parser).parse('abcde').isFailure
        ..position.equals(5)
        ..message.equals('"f" expected');
      check(parser).parse('abcde*').isFailure
        ..position.equals(5)
        ..message.equals('"f" expected');
    });
    test('failure at 6', () {
      check(parser).parse('abcdef').isFailure
        ..position.equals(6)
        ..message.equals('"g" expected');
      check(parser).parse('abcdef*').isFailure
        ..position.equals(6)
        ..message.equals('"g" expected');
    });
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g');
    const other = ('g', 'f', 'e', 'd', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
      check(record.$5).equals('e');
      check(record.$6).equals('f');
      check(record.$7).equals('g');
    });
    test('map', () {
      check(
        record.map((a, b, c, d, e, f, g) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
          check(e).equals('e');
          check(f).equals('f');
          check(g).equals('g');
          return 42;
        }),
      ).equals(42);
    });
    test('equals', () {
      check(record).equals(record);
      check(record).not(.it()..equals(other));
      check(other).not(.it()..equals(record));
      check(other).equals(other);
    });
    test('hashCode', () {
      check(record.hashCode).equals(record.hashCode);
      check(record.hashCode).not(.it()..equals(other.hashCode));
      check(other.hashCode).not(.it()..equals(record.hashCode));
      check(other.hashCode).equals(other.hashCode);
    });
    test('toString', () {
      check(record.toString()).endsWith('(a, b, c, d, e, f, g)');
      check(other.toString()).endsWith('(g, f, e, d, c, b, a)');
    });
  });
}
