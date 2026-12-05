import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import 'utils/assertions.dart';
import 'utils/checks.dart';

void main() {
  group('end', () {
    checkParserInvariants(endOfInput());
    test('default', () {
      final parser = char('a').end();
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('aa').isFailure
        ..position.equals(1)
        ..message.equals('end of input expected');
      check(endOfInput(message: 'a').isEqualTo(endOfInput(message: 'b')))
          .isFalse;
    });
  });
  group('epsilon', () {
    checkParserInvariants(epsilon());
    test('default', () {
      final parser = epsilon();
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.isNull;
      check(parser).parse('a').isSuccess
        ..isAtStart
        ..value.isNull;
    });
  });
  group('failure', () {
    checkParserInvariants(failure<String>());
    test('default', () {
      final parser = failure<String>(message: 'failure');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('failure');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('failure');
      check(
        failure<String>(message: 'a').isEqualTo(failure<String>(message: 'b')),
      ).isFalse;
    });
  });
  group('label', () {
    checkParserInvariants(any().labeled('anything'));
    test('default', () {
      final parser = char('*').labeled('asterisk');
      check(parser.label).equals('asterisk');
      check(parser).parse('*').isSuccess
        ..isAtEnd
        ..value.equals('*');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('"*" expected');
      check(char('*').labeled('a').isEqualTo(char('*').labeled('b'))).isFalse;
    });
  });
  group('newline', () {
    checkParserInvariants(newline());
    test('default', () {
      final parser = newline();
      check(parser).parse('\n').isSuccess
        ..isAtEnd
        ..value.equals('\n');
      check(parser).parse('\r\n').isSuccess
        ..isAtEnd
        ..value.equals('\r\n');
      check(parser).parse('\r').isSuccess
        ..isAtEnd
        ..value.equals('\r');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('newline expected');
      check(parser).parse('\f').isFailure
        ..isAtStart
        ..message.equals('newline expected');
    });
    test('isEqualTo checks message', () {
      check(newline(message: 'a')).isDeepEqualTo(newline(message: 'a'));
      check(newline(message: 'a').isEqualTo(newline(message: 'b'))).isFalse;
    });
  });
  group('position', () {
    checkParserInvariants(position());
    test('default', () {
      final pos = position();
      check(pos).isA<Parser<int>>();
      final parser = (any().star() & pos).pick(-1);
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.equals(0);
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals(1);
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.equals(2);
      check(parser).parse('aaa').isSuccess
        ..isAtEnd
        ..value.equals(3);
    });
  });
}
