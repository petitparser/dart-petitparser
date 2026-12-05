import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  const buffer = 'a\nc';
  const context = Context(buffer, 0);
  group('success', () {
    test('default', () {
      final success = context.success('result');
      check(success)
        ..buffer.equals(buffer)
        ..isAtStart
        ..value.equals('result');
      check(success.location).equals((line: 1, column: 1));
      check(() => success.message).throws<UnsupportedError>();
      check(success.toString()).isCustomToString(
        name: 'Success',
        generic: '<String>',
        rest: ['[1:1]: result'],
      );
    });
    test('with position', () {
      final success = context.success('result', 2);
      check(success)
        ..buffer.equals(buffer)
        ..position.equals(2)
        ..value.equals('result');
      check(success.location).equals((line: 2, column: 1));
      check(() => success.message).throws<UnsupportedError>();
      check(success.toString()).isCustomToString(
        name: 'Success',
        generic: '<String>',
        rest: ['[2:1]: result'],
      );
    });
  });
  group('failure', () {
    test('default', () {
      final failure = context.failure('error');
      check(failure)
        ..buffer.equals(buffer)
        ..isAtStart
        ..message.equals('error');
      check(failure.location).equals((line: 1, column: 1));
      check(() => failure.value).throws<ParserException>()
        ..failure.identicalTo(failure)
        ..message.equals('error')
        ..offset.equals(0)
        ..source.identicalTo(buffer)
        ..stringRepresentation.isCustomToString(
          name: 'ParserException',
          rest: ['[1:1]: error'],
        );
      check(failure.toString())
          .isCustomToString(name: 'Failure', rest: ['[1:1]: error']);
    });
    test('with position', () {
      final failure = context.failure('error', 2);
      check(failure)
        ..buffer.equals(buffer)
        ..position.equals(2)
        ..message.equals('error');
      check(failure.location).equals((line: 2, column: 1));
      check(() => failure.value).throws<ParserException>()
        ..failure.identicalTo(failure)
        ..message.equals('error')
        ..offset.equals(2)
        ..source.identicalTo(buffer)
        ..stringRepresentation.isCustomToString(
          name: 'ParserException',
          rest: ['[2:1]: error'],
        );
      check(failure.toString())
          .isCustomToString(name: 'Failure', rest: ['[2:1]: error']);
    });
  });
}
