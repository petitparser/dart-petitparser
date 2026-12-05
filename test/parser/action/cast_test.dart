import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().cast<String>());
  test('default', () {
    final parser = digit().map(int.parse).cast<num>();
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.equals(1);
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
  });
}
