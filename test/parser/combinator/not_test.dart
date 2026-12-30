import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().not());
  test('default', () {
    final parser = char('a').not(message: 'not "a" expected');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('not "a" expected');
    check(parser).parse('b').isSuccess
      ..isAtStart
      ..value.which(
        .it()
          ..isAtStart
          ..message.equals('"a" expected'),
      );
    check(parser).parse('').isSuccess
      ..isAtStart
      ..value.which(
        .it()
          ..isAtStart
          ..message.equals('"a" expected'),
      );
  });
  test('neg', () {
    final parser = digit().neg(message: 'no digit expected');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('no digit expected');
    check(parser).parse('9').isFailure
      ..isAtStart
      ..message.equals('no digit expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse(' ').isSuccess
      ..isAtEnd
      ..value.equals(' ');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(parser).parse('😀').isSuccess
      ..position.equals(1)
      ..value.equals('\uD83D');
    check(digit().not(message: 'a').isEqualTo(digit().not(message: 'b')))
        .isFalse;
  });
  test('neg (unicode)', () {
    final parser = digit().neg(message: 'no digit expected', unicode: true);
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('no digit expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('😀').isSuccess
      ..isAtEnd
      ..position.equals(2)
      ..value.equals('😀');
    check(parser).parse('😀a').isSuccess
      ..position.equals(2)
      ..value.equals('😀');
    check(parser).parse('\uD800').isSuccess
      ..isAtEnd
      ..value.equals('\uD800');
    check(parser).parse('\uDC00').isSuccess
      ..isAtEnd
      ..value.equals('\uDC00');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');

    final emojiParser = char('😀', unicode: true).neg(unicode: true);
    check(emojiParser).parse('😀').isFailure
      ..isAtStart
      ..message.equals('input not expected');
    check(emojiParser).parse('😁').isSuccess
      ..isAtEnd
      ..value.equals('😁');
    check(emojiParser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(emojiParser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');

    final commentBody = string('*/').neg(unicode: true).star();
    check(commentBody).parse('a😀b*/').isSuccess
      ..position.equals(4)
      ..value.deepEquals(['a', '😀', 'b']);

    check(digit().neg().isEqualTo(digit().neg(unicode: true))).isFalse;
    check(digit().neg(unicode: true).isEqualTo(digit().neg(unicode: true)))
        .isTrue;
  });
}
