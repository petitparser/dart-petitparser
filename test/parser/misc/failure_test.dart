import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
}
