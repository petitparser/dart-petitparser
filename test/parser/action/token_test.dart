import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().token());
  test('default', () {
    final parser = digit().plus().token();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    final token = parser.parse('123').value;
    check(token)
      ..value.deepEquals(['1', '2', '3'])
      ..buffer.equals('123')
      ..start.equals(0)
      ..stop.equals(3)
      ..length.equals(3)
      ..stringRepresentation.isCustomToString(
        rest: ['Token', '[1:1]: [1, 2, 3]'],
      );
    check(token.input).equals('123');
    check(token.startLocation).equals((line: 1, column: 1));
    check(token.stopLocation).equals((line: 1, column: 4));
    // ignore: deprecated_member_use_from_same_package
    check(token.line).equals(1);
    // ignore: deprecated_member_use_from_same_package
    check(token.column).equals(1);
  });
}
