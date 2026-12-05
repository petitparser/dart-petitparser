import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  Parser<String> numberToken() =>
      (char('-').optional() &
              digit().plus() &
              (char('.') & digit().plus()).optional())
          .flatten()
          .trim();
  Parser<num> number() => ref0(numberToken).map(num.parse);
  Parser<List<num>> numberList([String separator = ',']) =>
      ref0(number)
          .plusSeparated(separator.toParser())
          .map((list) => list.elements);

  test('resolved parser', () {
    check(resolve(number())).parse('1').isSuccess
      ..isAtEnd
      ..value.equals(1);
    check(resolve(numberList())).parse('1,2').isSuccess
      ..isAtEnd
      ..value.deepEquals([1, 2]);
  });
  test('resolved parser with arguments', () {
    check(resolve(numberList())).parse('1,2').isSuccess
      ..isAtEnd
      ..value.deepEquals([1, 2]);
    check(resolve(numberList(';'))).parse('3;4;5').isSuccess
      ..isAtEnd
      ..value.deepEquals([3, 4, 5]);
  });
  test('direct recursion', () {
    Parser<String> create() => ref0(create);
    check(() => resolve(create())).throws<StateError>();
  });
  test('recursive reference list', () {
    Parser<List<num>> list() => [
      (ref0(number) & char(',') & ref0(list)).map(
        (values) => <num>[values[0] as num, ...values[2] as Iterable<num>],
      ),
      ref0(number).map((value) => [value]),
    ].toChoiceParser();
    final parser = resolve<List<num>>(list());
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.deepEquals([1]);
    check(parser).parse('1,2').isSuccess
      ..isAtEnd
      ..value.deepEquals([1, 2]);
    check(parser).parse('1,2,2').isSuccess
      ..isAtEnd
      ..value.deepEquals([1, 2, 2]);
  });
  test('non-resolvable parser directly', () {
    final literal = char('a');
    check(resolve(literal)).identicalTo(literal);
  });
  test('settable parser and cycle detection', () {
    final target = undefined<String>();
    final inner = seq2(char('a'), target).flatten();
    target.set([inner, char('b')].toChoiceParser());
    final resolved = resolve(target);
    check(resolved).parse('aab').isSuccess
      ..isAtEnd
      ..value.equals('aab');
    check(allParser(resolved).whereType<SettableParser<Object?>>()).isEmpty;

    final cycleA = undefined<String>();
    final cycleB = undefined<String>();
    cycleA.set(cycleB);
    cycleB.set(cycleA);
    check(() => resolve(cycleA)).throws<StateError>();
  });
  test('deduplicates parser arguments with references', () {
    Parser<String> atom() => digit().plusString();
    Parser<String> parens(Parser<String> inner) => [
      seq3(char('('), ref1(parens, inner), char(')')).flatten(),
      inner,
    ].toChoiceParser();
    Parser<List<String>> pair() => [
      ref1(parens, ref0(atom).trim()),
      ref1(parens, ref0(atom).trim()),
    ].toSequenceParser();
    final resolved = resolve(pair());
    check(resolved.children).length.equals(2);
    check(resolved.children[0]).identicalTo(resolved.children[1]);
    check(resolved.children[0]).parse('(( 42 ))').isSuccess
      ..isAtEnd
      ..value.equals('(( 42 ))');
  });
  test('chained intermediate cache hit', () {
    Parser<void> end() => epsilon();
    Parser<void> mid() => ref0(end);
    Parser<void> top() => ref0(mid);
    final root = [ref0(mid), ref0(top)].toSequenceParser();
    final resolved = resolve(root);
    check(resolved.children[0]).isA<EpsilonParser<void>>();
    check(resolved.children[1]).identicalTo(resolved.children[0]);
  });
  test('cycle error includes function information', () {
    Parser<String> loop() => ref0(loop);
    check(() => resolve(loop()))
        .throws<StateError>()
        .has('message', (e) => e.message.toString())
        .contains('Closure');
  });
}
