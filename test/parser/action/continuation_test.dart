import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(
    any().callCC<String>((continuation, context) => continuation(context)),
  );
  test('delegation', () {
    final parser = digit().callCC<String>(
      (continuation, context) => continuation(context),
    );
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.equals('1');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
  });
  test('diversion', () {
    final parser = digit().callCC<String>(
      (continuation, context) => letter().parseOn(context),
    );
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('letter expected');
  });
  test('resume', () {
    final continuations = <ContinuationFunction<Object>>[];
    final contexts = <Context>[];
    final parser = digit().callCC((continuation, context) {
      continuations.add(continuation);
      contexts.add(context);
      // we have to return something for now
      return context.failure('Abort');
    });
    // execute the parser twice to collect the continuations
    check(parser.parse('1')).isFailure.isAtStart;
    check(parser.parse('a')).isFailure.isAtStart;
    // later we can execute the captured continuations
    check(continuations[0](contexts[0])).isSuccess.isAtEnd;
    check(continuations[1](contexts[1])).isFailure.isAtStart;
    // of course the continuations can be resumed multiple times
    check(continuations[0](contexts[0])).isSuccess.isAtEnd;
    check(continuations[1](contexts[1])).isFailure.isAtStart;
  });
  test('success', () {
    final parser = digit().callCC<String>(
      (continuation, context) => context.success('success'),
    );
    check(parser).parse('1').isSuccess
      ..isAtStart
      ..value.equals('success');
    check(parser).parse('a').isSuccess
      ..isAtStart
      ..value.equals('success');
  });
  test('failure', () {
    final parser = digit().callCC<String>(
      (continuation, context) => context.failure('failure'),
    );
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('failure');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('failure');
  });
  test('equality', () {
    Result<String> h1(ContinuationFunction<String> f, Context c) => f(c);
    Result<String> h2(ContinuationFunction<String> f, Context c) => f(c);
    check(digit().callCC<String>(h1).isEqualTo(digit().callCC<String>(h1)))
        .isTrue;
    check(digit().callCC<String>(h1).isEqualTo(digit().callCC<String>(h2)))
        .isFalse;
  });
}
