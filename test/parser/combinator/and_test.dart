import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().and());
  test('default', () {
    final parser = char('a').and();
    check(parser).parse('a').isSuccess
      ..isAtStart
      ..value.equals('a');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
  });
}
