import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
}
