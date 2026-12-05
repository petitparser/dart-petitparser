// AUTO-GENERATED CODE: DO NOT EDIT

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/assertions.dart';
import '../utils/checks.dart';

void main() {
  group('seq2', () {
    final parser = seq2(char('a'), char('b'));
    const record = ('a', 'b');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('ab*').isSuccess
        ..position.equals(2)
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
    test('toSequenceParser()', () {
      final alternate = (char('a'), char('b')).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a').then(char('b'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map2', () {
    final parser = seq2(char('a'), char('b')).map2((a, b) => '$a$b');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.equals('ab');
      check(parser).parse('ab*').isSuccess
        ..position.equals(2)
        ..value.equals('ab');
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
  });
  group('record', () {
    const record = ('a', 'b');
    const other = ('b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
    });
    test('map', () {
      check(
        record.map((a, b) {
          check(a).equals('a');
          check(b).equals('b');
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
      check(record.toString()).endsWith('(a, b)');
      check(other.toString()).endsWith('(b, a)');
    });
  });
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
  group('seq4', () {
    final parser = seq4(char('a'), char('b'), char('c'), char('d'));
    const record = ('a', 'b', 'c', 'd');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcd').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcd*').isSuccess
        ..position.equals(4)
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
    test('toSequenceParser()', () {
      final alternate = (
        char('a'),
        char('b'),
        char('c'),
        char('d'),
      ).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a')
          .then(char('b'))
          .then(char('c'))
          .then(char('d'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map4', () {
    final parser = seq4(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
    ).map4((a, b, c, d) => '$a$b$c$d');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcd').isSuccess
        ..isAtEnd
        ..value.equals('abcd');
      check(parser).parse('abcd*').isSuccess
        ..position.equals(4)
        ..value.equals('abcd');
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
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd');
    const other = ('d', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
    });
    test('map', () {
      check(
        record.map((a, b, c, d) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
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
      check(record.toString()).endsWith('(a, b, c, d)');
      check(other.toString()).endsWith('(d, c, b, a)');
    });
  });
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
  group('seq6', () {
    final parser = seq6(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
    );
    const record = ('a', 'b', 'c', 'd', 'e', 'f');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdef').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcdef*').isSuccess
        ..position.equals(6)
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
    test('toSequenceParser()', () {
      final alternate = (
        char('a'),
        char('b'),
        char('c'),
        char('d'),
        char('e'),
        char('f'),
      ).toSequenceParser();
      check(alternate).isDeepEqualTo(parser);
    });
    test('then()', () {
      final alternate = char('a')
          .then(char('b'))
          .then(char('c'))
          .then(char('d'))
          .then(char('e'))
          .then(char('f'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map6', () {
    final parser = seq6(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
    ).map6((a, b, c, d, e, f) => '$a$b$c$d$e$f');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdef').isSuccess
        ..isAtEnd
        ..value.equals('abcdef');
      check(parser).parse('abcdef*').isSuccess
        ..position.equals(6)
        ..value.equals('abcdef');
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
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd', 'e', 'f');
    const other = ('f', 'e', 'd', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
      check(record.$5).equals('e');
      check(record.$6).equals('f');
    });
    test('map', () {
      check(
        record.map((a, b, c, d, e, f) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
          check(e).equals('e');
          check(f).equals('f');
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
      check(record.toString()).endsWith('(a, b, c, d, e, f)');
      check(other.toString()).endsWith('(f, e, d, c, b, a)');
    });
  });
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
  group('seq8', () {
    final parser = seq8(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
      char('h'),
    );
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefgh').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcdefgh*').isSuccess
        ..position.equals(8)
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
    test('failure at 7', () {
      check(parser).parse('abcdefg').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
      check(parser).parse('abcdefg*').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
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
        char('h'),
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
          .then(char('g'))
          .then(char('h'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map8', () {
    final parser = seq8(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
      char('h'),
    ).map8((a, b, c, d, e, f, g, h) => '$a$b$c$d$e$f$g$h');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefgh').isSuccess
        ..isAtEnd
        ..value.equals('abcdefgh');
      check(parser).parse('abcdefgh*').isSuccess
        ..position.equals(8)
        ..value.equals('abcdefgh');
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
    test('failure at 7', () {
      check(parser).parse('abcdefg').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
      check(parser).parse('abcdefg*').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
    });
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h');
    const other = ('h', 'g', 'f', 'e', 'd', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
      check(record.$5).equals('e');
      check(record.$6).equals('f');
      check(record.$7).equals('g');
      check(record.$8).equals('h');
    });
    test('map', () {
      check(
        record.map((a, b, c, d, e, f, g, h) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
          check(e).equals('e');
          check(f).equals('f');
          check(g).equals('g');
          check(h).equals('h');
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
      check(record.toString()).endsWith('(a, b, c, d, e, f, g, h)');
      check(other.toString()).endsWith('(h, g, f, e, d, c, b, a)');
    });
  });
  group('seq9', () {
    final parser = seq9(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
      char('h'),
      char('i'),
    );
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefghi').isSuccess
        ..isAtEnd
        ..value.equals(record);
      check(parser).parse('abcdefghi*').isSuccess
        ..position.equals(9)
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
    test('failure at 7', () {
      check(parser).parse('abcdefg').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
      check(parser).parse('abcdefg*').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
    });
    test('failure at 8', () {
      check(parser).parse('abcdefgh').isFailure
        ..position.equals(8)
        ..message.equals('"i" expected');
      check(parser).parse('abcdefgh*').isFailure
        ..position.equals(8)
        ..message.equals('"i" expected');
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
        char('h'),
        char('i'),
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
          .then(char('g'))
          .then(char('h'))
          .then(char('i'));
      check(alternate).isDeepEqualTo(parser);
    });
  });
  group('map9', () {
    final parser = seq9(
      char('a'),
      char('b'),
      char('c'),
      char('d'),
      char('e'),
      char('f'),
      char('g'),
      char('h'),
      char('i'),
    ).map9((a, b, c, d, e, f, g, h, i) => '$a$b$c$d$e$f$g$h$i');
    checkParserInvariants(parser);
    test('success', () {
      check(parser).parse('abcdefghi').isSuccess
        ..isAtEnd
        ..value.equals('abcdefghi');
      check(parser).parse('abcdefghi*').isSuccess
        ..position.equals(9)
        ..value.equals('abcdefghi');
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
    test('failure at 7', () {
      check(parser).parse('abcdefg').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
      check(parser).parse('abcdefg*').isFailure
        ..position.equals(7)
        ..message.equals('"h" expected');
    });
    test('failure at 8', () {
      check(parser).parse('abcdefgh').isFailure
        ..position.equals(8)
        ..message.equals('"i" expected');
      check(parser).parse('abcdefgh*').isFailure
        ..position.equals(8)
        ..message.equals('"i" expected');
    });
  });
  group('record', () {
    const record = ('a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i');
    const other = ('i', 'h', 'g', 'f', 'e', 'd', 'c', 'b', 'a');
    test('accessors', () {
      check(record.$1).equals('a');
      check(record.$2).equals('b');
      check(record.$3).equals('c');
      check(record.$4).equals('d');
      check(record.$5).equals('e');
      check(record.$6).equals('f');
      check(record.$7).equals('g');
      check(record.$8).equals('h');
      check(record.$9).equals('i');
    });
    test('map', () {
      check(
        record.map((a, b, c, d, e, f, g, h, i) {
          check(a).equals('a');
          check(b).equals('b');
          check(c).equals('c');
          check(d).equals('d');
          check(e).equals('e');
          check(f).equals('f');
          check(g).equals('g');
          check(h).equals('h');
          check(i).equals('i');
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
      check(record.toString()).endsWith('(a, b, c, d, e, f, g, h, i)');
      check(other.toString()).endsWith('(i, h, g, f, e, d, c, b, a)');
    });
  });
}
