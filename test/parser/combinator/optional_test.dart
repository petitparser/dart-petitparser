import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().optional());
  test('without default', () {
    final parser = char('a').optional();
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtStart
      ..value.isNull;
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.isNull;
  });
  test('with default', () {
    final parser = char('a').optionalWith('0');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtStart
      ..value.equals('0');
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.equals('0');
    check(char('a').optionalWith('0').isEqualTo(char('a').optionalWith('1')))
        .isFalse;
  });
}
