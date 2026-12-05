import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  final inner = digit();
  final before = char('<');
  final after = char('>');
  group('none', () {
    final parser = inner.skip();
    checkParserInvariants(parser);
    test('default', () {
      check(parser.children).matchesInOrder([
        .it()..isA<EpsilonParser<void>>(),
        .it()..equals(inner),
        .it()..isA<EpsilonParser<void>>(),
      ]);
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('2').isSuccess
        ..isAtEnd
        ..value.equals('2');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
  });
  group('before', () {
    final parser = inner.skip(before: before);
    checkParserInvariants(parser);
    test('default', () {
      check(parser.children).matchesInOrder([
        .it()..equals(before),
        .it()..equals(inner),
        .it()..isA<EpsilonParser<void>>(),
      ]);
      check(parser).parse('<1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('<2').isSuccess
        ..isAtEnd
        ..value.equals('2');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('1').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('<').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('<a').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
    });
  });
  group('after', () {
    final parser = inner.skip(after: after);
    checkParserInvariants(parser);
    test('default', () {
      check(parser.children).matchesInOrder([
        .it()..isA<EpsilonParser<void>>(),
        .it()..equals(inner),
        .it()..equals(after),
      ]);
      check(parser).parse('1>').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('2>').isSuccess
        ..isAtEnd
        ..value.equals('2');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('">" expected');
      check(parser).parse('1!').isFailure
        ..position.equals(1)
        ..message.equals('">" expected');
      check(parser).parse('>').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a>').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
  });
  group('before & after', () {
    final parser = inner.skip(before: before, after: after);
    checkParserInvariants(parser);
    test('default', () {
      check(parser.children).deepEquals([before, inner, after]);
      check(parser).parse('<1>').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('<2>').isSuccess
        ..isAtEnd
        ..value.equals('2');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('1').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('1>').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('1!').isFailure
        ..isAtStart
        ..message.equals('"<" expected');
      check(parser).parse('<').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('<1').isFailure
        ..position.equals(2)
        ..message.equals('">" expected');
      check(parser).parse('<1!').isFailure
        ..position.equals(2)
        ..message.equals('">" expected');
    });
  });
}
