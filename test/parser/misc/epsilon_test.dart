import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
}
