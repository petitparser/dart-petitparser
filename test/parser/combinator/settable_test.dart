import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().settable());
  test('default', () {
    final inner = char('a');
    final parser = inner.settable();
    check(parser.resolve()).equals(inner);
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('').isFailure.isAtStart;
  });
  test('undefined', () {
    final parser = undefined<String>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('undefined parser');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('undefined parser');
    parser.set(char('a'));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
  });
  test('cyclic isEqualTo symmetry and accuracy', () {
    final a1 = undefined<Object>();
    a1.set(seq2(char('a'), a1));
    final b1 = undefined<Object>();
    final b2 = undefined<Object>();
    b2.set(char('b'));
    b1.set(seq2(char('a'), b2));
    check(a1.isEqualTo(b1)).isFalse;
    check(b1.isEqualTo(a1)).isFalse;

    final s1 = undefined<Object>();
    s1.set(s1);
    final s2 = undefined<Object>();
    s2.set(char('a'));
    final s3 = undefined<Object>();
    s3.set(s2);
    check(s1.isEqualTo(s3)).isFalse;
    check(s3.isEqualTo(s1)).isFalse;

    final loop1 = undefined<Object>();
    loop1.set(loop1);
    final loop2a = undefined<Object>();
    final loop2b = undefined<Object>();
    loop2a.set(loop2b);
    loop2b.set(loop2a);
    check(loop1).isDeepEqualTo(loop2a);

    final rec1 = undefined<Object>();
    rec1.set(seq2(char('a'), rec1));
    final rec2 = undefined<Object>();
    rec2.set(seq2(char('a'), rec2));
    check(rec1).isDeepEqualTo(rec2);
  });
}
