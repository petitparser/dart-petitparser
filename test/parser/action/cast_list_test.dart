import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().star().castList<String>());
  test('default', () {
    final parser = digit().map(int.parse).repeat(3).castList<num>();
    check(parser).parse('123').isSuccess
      ..isAtEnd
      ..value.deepEquals(<num>[1, 2, 3]);
    check(parser).parse('abc').isFailure
      ..isAtStart
      ..message.equals('digit expected');
  });
}
