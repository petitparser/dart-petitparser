import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
}
