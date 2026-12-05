import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
}
