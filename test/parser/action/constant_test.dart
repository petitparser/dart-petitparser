import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  final parser = digit().constant(42);
  checkParserInvariants(parser);
  test('default', () {
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.equals(42);
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    final same = digit().constant(42);
    final different = digit().constant(43);
    check(parser)
      ..isDeepEqualTo(same)
      ..not(.it()..isDeepEqualTo(different));
  });
}
