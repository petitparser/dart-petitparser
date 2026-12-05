// AUTO-GENERATED CODE: DO NOT EDIT

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../../utils/assertions.dart';
import '../../../utils/checks.dart';

void main() {
  group('seq5', () {
    final parser = seq5(char('a'), char('b'), char('c'), char('d'), char('e'));
    const record = ('a', 'b', 'c', 'd', 'e');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcde').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcde*').isSuccess
        ..position.equals(5)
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
    test('toSequenceParser()', () {
      final alternate = (
        char('a'),
        char('b'),
        char('c'),
        char('d'),
        char('e'),
      ).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a')
          .then(char('b'))
          .then(char('c'))
          .then(char('d'))
          .then(char('e'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map5', () {
    final parser = seq5(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
    ).map5((a, b, c, d, e) => '$a$b$c$d$e');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcde').isSuccess
        ..isAtEnd
        ..value.equals('abcde');
      check(parser).parse('abcde*').isSuccess
        ..position.equals(5)
        ..value.equals('abcde');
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
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd', 'e');
    const other = ('e', 'd', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
      check(record.$5).equals('e');
    });
    test('map', () {
      check(
        record.map((a, b, c, d, e) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
          check(e).equals('e');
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
      check(record.toString()).endsWith('(a, b, c, d, e)');
      check(other.toString()).endsWith('(e, d, c, b, a)');
    });
  });
}
