import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
    check(endOfInput(message: 'a').isEqualTo(endOfInput(message: 'b'))).isFalse;
  });
}
