import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().where((value) => true));
  checkParserInvariants(any().where((value) => true, message: 'unexpected'));
  test('default', () {
    final parser = any().where((value) => value == '*');
    check(parser).parse('*').isSuccess
      ..isAtEnd
      ..value.equals('*');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(parser).parse('!').isFailure
      ..isAtStart
      ..message.equals('unexpected "!"');
  });
  test('with message', () {
    final parser = any().where(
      (value) => value == '*',
      message: 'star expected',
    );
    check(parser).parse('*').isSuccess
      ..isAtEnd
      ..value.equals('*');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(parser).parse('!').isFailure
      ..isAtStart
      ..message.equals('star expected');
  });
  test('with factory', () {
    final parser = digit()
        .plus()
        .flatten()
        .map(int.parse)
        .where(
          (value) => value % 7 == 0,
          factory: (context, success) =>
              context.failure('${success.value} is not divisible by 7'),
        );
    check(parser).parse('7').isSuccess
      ..isAtEnd
      ..value.equals(7);
    check(parser).parse('14').isSuccess
      ..isAtEnd
      ..value.equals(14);
    check(parser).parse('861').isSuccess
      ..isAtEnd
      ..value.equals(861);
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('865').isFailure
      ..isAtStart
      ..message.equals('865 is not divisible by 7');
  });
  test('copy preserves concrete type', () {
    final parser = WhereParser<String>(
      any(),
      (value) => true,
      (context, success) => context.failure('err'),
    );
    final copy = parser.copy();
    check(copy).isA<WhereParser<String>>();
    check(copy).parse('x').isSuccess
      ..isAtEnd
      ..value.equals('x');
  });
  test('structural equality', () {
    bool isEvenDigit(String s) => int.parse(s).isEven;
    bool isOddDigit(String s) => int.parse(s).isOdd;
    Failure customFactory(Context context, Success<String> success) =>
        context.failure('custom');

    final p1 = digit().where(isEvenDigit);
    final p2 = digit().where(isEvenDigit);
    final p3 = digit().where(isEvenDigit, message: 'even');
    final p4 = digit().where(isEvenDigit, message: 'even');
    final p5 = digit().where(isEvenDigit, message: 'other');
    final p6 = digit().where(isEvenDigit, factory: customFactory);
    final p7 = digit().where(isOddDigit);

    check(p1)
      ..isDeepEqualTo(p2)
      ..not(.it()..isDeepEqualTo(p3))
      ..not(.it()..isDeepEqualTo(p7));
    check(p3)
      ..isDeepEqualTo(p4)
      ..not(.it()..isDeepEqualTo(p5))
      ..not(.it()..isDeepEqualTo(p6));
  });
}
