// AUTO-GENERATED CODE: DO NOT EDIT

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../../utils/assertions.dart';
import '../../../utils/checks.dart';

void main() {
  group('seq3', () {
    final parser = seq3(char('a'), char('b'), char('c'));
    const record = ('a', 'b', 'c');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abc').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abc*').isSuccess
        ..position.equals(3)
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
    test('toSequenceParser()', () {
      final alternate = (char('a'), char('b'), char('c')).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a').then(char('b')).then(char('c'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map3', () {
    final parser = seq3(
      char('a'),
      char('b'),
      char('c'),
    ).map3((a, b, c) => '$a$b$c');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abc').isSuccess
        ..isAtEnd
        ..value.equals('abc');
      check(parser).parse('abc*').isSuccess
        ..position.equals(3)
        ..value.equals('abc');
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
  });
  group('record', () {
    const record = ('a', 'b', 'c');
    const other = ('c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
    });
    test('map', () {
      check(
        record.map((a, b, c) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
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
      check(record.toString()).endsWith('(a, b, c)');
      check(other.toString()).endsWith('(c, b, a)');
    });
  });
}
