import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().map((a) => a));
  test('default', () {
    final parser = digit().map(
      (each) => each.codeUnitAt(0) - '0'.codeUnitAt(0),
    );
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.equals(1);
    check(parser).parse('4').isSuccess
      ..isAtEnd
      ..value.equals(4);
    check(parser).parse('9').isSuccess
      ..isAtEnd
      ..value.equals(9);
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
  });
  test('without side-effects', () {
    final effects = <String>[];
    final parser = digit().map(effects.add, hasSideEffects: false);
    check(parser.fastParseOn('1', 0)).equals(1);
    check(effects).isEmpty;
  });
  test('with side-effects', () {
    final effects = <String>[];
    final parser = digit().map(effects.add, hasSideEffects: true);
    check(parser.fastParseOn('1', 0)).equals(1);
    check(effects).deepEquals(['1']);
    check(parser).not(
      .it()..isDeepEqualTo(digit().map(effects.add, hasSideEffects: false)),
    );
  });
}
