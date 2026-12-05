// ignore_for_file: unnecessary_lambdas

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

class ListGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => ref0(list).end();

  Parser list() => ref0(element) & char(',') & ref0(list) | ref0(element);

  Parser element() => digit().plus().flatten();
}

class ListParserDefinition extends ListGrammarDefinition {
  @override
  Parser element() =>
      super.element().map((value) => int.parse(value as String));
}

class TokenizedListGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => ref0(list).end();

  Parser list() =>
      ref0(element) & ref1(token, char(',')) & ref0(list) | ref0(element);

  Parser element() => ref1(token, digit().plus());

  Parser token(Parser parser) => parser.flatten().trim();
}

class TypedReferencesGrammarDefinition extends GrammarDefinition {
  @override
  Parser<List<String>> start() => ref0(f0);

  Parser<List<String>> f0() => ref1(f1, 1);

  Parser<List<String>> f1(int a1) => ref2(f2, a1, 2);

  Parser<List<String>> f2(int a1, int a2) => ref3(f3, a1, a2, 3);

  Parser<List<String>> f3(int a1, int a2, int a3) => ref4(f4, a1, a2, a3, 4);

  Parser<List<String>> f4(int a1, int a2, int a3, int a4) =>
      ref5(f5, a1, a2, a3, a4, 5);

  Parser<List<String>> f5(int a1, int a2, int a3, int a4, int a5) => [
    a1.toString().toParser(),
    a2.toString().toParser(),
    a3.toString().toParser(),
    a4.toString().toParser(),
    a5.toString().toParser(),
  ].toSequenceParser();
}

class UntypedReferencesGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => ref0(f0);

  Parser f0() => ref1(f1, 1);

  Parser f1(int a1) => ref2(f2, a1, 2);

  Parser f2(int a1, int a2) => ref3(f3, a1, a2, 3);

  Parser f3(int a1, int a2, int a3) => ref4(f4, a1, a2, a3, 4);

  Parser f4(int a1, int a2, int a3, int a4) => ref5(f5, a1, a2, a3, a4, 5);

  Parser f5(int a1, int a2, int a3, int a4, int a5) => [
    a1.toString().toParser(),
    a2.toString().toParser(),
    a3.toString().toParser(),
    a4.toString().toParser(),
    a5.toString().toParser(),
  ].toSequenceParser();
}

class DeprecatedUntypedReferencesGrammarDefinition extends GrammarDefinition {
  @override
  // ignore: deprecated_member_use_from_same_package
  Parser start() => ref(f0);

  // ignore: deprecated_member_use_from_same_package
  Parser f0() => ref(f1, 1);

  // ignore: deprecated_member_use_from_same_package
  Parser f1(int a1) => ref(f2, a1, 2);

  // ignore: deprecated_member_use_from_same_package
  Parser f2(int a1, int a2) => ref(f3, a1, a2, 3);

  // ignore: deprecated_member_use_from_same_package
  Parser f3(int a1, int a2, int a3) => ref(f4, a1, a2, a3, 4);

  // ignore: deprecated_member_use_from_same_package
  Parser f4(int a1, int a2, int a3, int a4) => ref(f5, a1, a2, a3, a4, 5);

  Parser f5(int a1, int a2, int a3, int a4, int a5) => [
    a1.toString().toParser(),
    a2.toString().toParser(),
    a3.toString().toParser(),
    a4.toString().toParser(),
    a5.toString().toParser(),
  ].toSequenceParser();
}

class BuggedGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => epsilon();

  Parser directRecursion1() => ref0(directRecursion1);

  Parser indirectRecursion1() => ref0(indirectRecursion2);

  Parser indirectRecursion2() => ref0(indirectRecursion3);

  Parser indirectRecursion3() => ref0(indirectRecursion1);

  Parser delegation1() => ref0(delegation2);

  Parser delegation2() => ref0(delegation3);

  Parser delegation3() => epsilon();
}

class LambdaGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => ref0(expression).end();

  Parser expression() => ref0(variable) | ref0(abstraction) | ref0(application);

  Parser variable() => (letter() & word().star()).flatten().trim();

  Parser abstraction() =>
      token('\\') & ref0(variable) & token('.') & ref0(expression);

  Parser application() =>
      token('(') & ref0(expression) & ref0(expression) & token(')');

  Parser token(String value) => char(value).trim();
}

class ExpressionGrammarDefinition extends GrammarDefinition {
  @override
  Parser start() => ref0(terms).end();

  Parser terms() => ref0(addition) | ref0(factors);

  Parser addition() =>
      ref0(factors).plusSeparated(token(char('+') | char('-')));

  Parser factors() => ref0(multiplication) | ref0(power);

  Parser multiplication() =>
      ref0(power).plusSeparated(token(char('*') | char('/')));

  Parser power() => ref0(primary).plusSeparated(char('^').trim());

  Parser primary() => ref0(number) | ref0(parentheses);

  Parser number() => token(
    char('-').optional() &
        digit().plus() &
        (char('.') & digit().plus()).optional(),
  );

  Parser parentheses() => token('(') & ref0(terms) & token(')');

  Parser token(Object value) {
    if (value is String) {
      return char(value).trim();
    } else if (value is Parser) {
      return value.flatten().trim();
    }
    throw ArgumentError.value(value, 'unable to parse');
  }
}

void main() {
  final grammarDefinition = ListGrammarDefinition();
  final parserDefinition = ListParserDefinition();
  final tokenDefinition = TokenizedListGrammarDefinition();
  final typedReferenceDefinition = TypedReferencesGrammarDefinition();
  final untypedReferenceDefinition = UntypedReferencesGrammarDefinition();
  final deprecatedUntypedReferenceDefinition =
      DeprecatedUntypedReferencesGrammarDefinition();
  final buggedDefinition = BuggedGrammarDefinition();

  test('reference without parameters', () {
    final firstReference = ref0(grammarDefinition.start);
    final secondReference = ref0(grammarDefinition.start);
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..equals(secondReference);
  });
  test('reference with different production', () {
    final firstReference = ref0(grammarDefinition.start);
    final secondReference = ref0(grammarDefinition.element);
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..not(.it()..equals(secondReference));
  });
  test('reference with same parameters', () {
    final firstReference = ref1(typedReferenceDefinition.f1, 42);
    final secondReference = ref1(typedReferenceDefinition.f1, 42);
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..equals(secondReference);
  });
  test('reference with different parameters', () {
    final firstReference = ref1(typedReferenceDefinition.f1, 42);
    final secondReference = ref1(typedReferenceDefinition.f1, 43);
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..not(.it()..equals(secondReference));
  });
  test('reference with multiple arguments', () {
    final parser = typedReferenceDefinition.build();
    check(parser).parse('12345').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals(['1', '2', '3', '4', '5']);
  });
  test('reference with multiple arguments (untyped)', () {
    final parser = untypedReferenceDefinition.build();
    check(parser).parse('12345').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals(['1', '2', '3', '4', '5']);
  });
  test('reference with multiple arguments (untyped, deprecated)', () {
    final parser = deprecatedUntypedReferenceDefinition.build();
    check(parser).parse('12345').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals(['1', '2', '3', '4', '5']);
  });
  test('reference unsupported methods', () {
    final reference = ref0(grammarDefinition.start);
    check(() => reference.copy()).throws<UnsupportedError>();
    check(() => reference.parse('')).throws<UnsupportedError>();
  });
  test('grammar', () {
    final parser = grammarDefinition.build();
    check(parser).parse('1,2').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals(['1', ',', '2']);
    check(parser).parse('1,2,3').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals([
        '1',
        ',',
        ['2', ',', '3'],
      ]);
  });
  test('parser', () {
    final parser = parserDefinition.build();
    check(parser).parse('1,2').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals([1, ',', 2]);
    check(parser).parse('1,2,3').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals([
        1,
        ',',
        [2, ',', 3],
      ]);
  });
  test('token', () {
    final parser = tokenDefinition.build();
    check(parser).parse('1, 2').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals(['1', ',', '2']);
    check(parser).parse('1, 2, 3').isSuccess
      ..isAtEnd
      ..value.isA<Iterable<Object?>>().deepEquals([
        '1',
        ',',
        ['2', ',', '3'],
      ]);
  });
  test('direct recursion', () {
    check(() => buggedDefinition.buildFrom(buggedDefinition.directRecursion1()))
        .throws<StateError>();
  });
  test('indirect recursion', () {
    check(
      () => buggedDefinition.buildFrom(buggedDefinition.indirectRecursion1()),
    ).throws<StateError>();
    check(
      () => buggedDefinition.buildFrom(buggedDefinition.indirectRecursion2()),
    ).throws<StateError>();
    check(
      () => buggedDefinition.buildFrom(buggedDefinition.indirectRecursion3()),
    ).throws<StateError>();
  });
  test('delegation', () {
    check(buggedDefinition.buildFrom(buggedDefinition.delegation1()))
        .isA<EpsilonParser<void>>();
    check(buggedDefinition.buildFrom(buggedDefinition.delegation2()))
        .isA<EpsilonParser<void>>();
    check(buggedDefinition.buildFrom(buggedDefinition.delegation3()))
        .isA<EpsilonParser<void>>();
  });
  test('lambda example', () {
    final definition = LambdaGrammarDefinition();
    final parser = definition.build();
    check(parser).parse('x').isSuccess.isAtEnd;
    check(parser).parse('xy').isSuccess.isAtEnd;
    check(parser).parse('x12').isSuccess.isAtEnd;
    check(parser).parse('\\x.y').isSuccess.isAtEnd;
    check(parser).parse('\\x.\\y.z').isSuccess.isAtEnd;
    check(parser).parse('(x x)').isSuccess.isAtEnd;
    check(parser).parse('(x y)').isSuccess.isAtEnd;
    check(parser).parse('(x (y z))').isSuccess.isAtEnd;
    check(parser).parse('((x y) z)').isSuccess.isAtEnd;
  });
  test('expression example', () {
    final definition = ExpressionGrammarDefinition();
    final parser = definition.build();
    check(parser).parse('1').isSuccess.isAtEnd;
    check(parser).parse('12').isSuccess.isAtEnd;
    check(parser).parse('1.23').isSuccess.isAtEnd;
    check(parser).parse('-12.3').isSuccess.isAtEnd;
    check(parser).parse('1 + 2').isSuccess.isAtEnd;
    check(parser).parse('1 + 2 + 3').isSuccess.isAtEnd;
    check(parser).parse('1 - 2').isSuccess.isAtEnd;
    check(parser).parse('1 - 2 - 3').isSuccess.isAtEnd;
    check(parser).parse('1 * 2').isSuccess.isAtEnd;
    check(parser).parse('1 * 2 * 3').isSuccess.isAtEnd;
    check(parser).parse('1 / 2').isSuccess.isAtEnd;
    check(parser).parse('1 / 2 / 3').isSuccess.isAtEnd;
    check(parser).parse('1 ^ 2').isSuccess.isAtEnd;
    check(parser).parse('1 ^ 2 ^ 3').isSuccess.isAtEnd;
    check(parser).parse('1 + (2 * 3)').isSuccess.isAtEnd;
    check(parser).parse('(1 + 2) * 3').isSuccess.isAtEnd;
  });
}
