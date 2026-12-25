// ignore_for_file: unnecessary_lambdas

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/definition/internal/label.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

class ListGrammarDefinition extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() => ref0(list).end();

  Parser<Object?> list() => [
    seq3(ref0(element), char(','), ref0(list)),
    ref0(element),
  ].toChoiceParser();

  Parser<Object?> element() => digit().plusString();
}

class ListParserDefinition extends ListGrammarDefinition {
  @override
  Parser<int> element() =>
      super.element().map((value) => int.parse(value as String));
}

class TokenizedListGrammarDefinition extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() => ref0(list).end();

  Parser<Object?> list() => [
    seq3(ref0(element), ref1(token, char(',')), ref0(list)),
    ref0(element),
  ].toChoiceParser();

  Parser<String> element() => ref1(token, digit().plus());

  Parser<String> token(Parser<Object?> parser) => parser.flatten().trim();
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
  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser start() => ref0(f0);

  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser f0() => ref1(f1, 1);

  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser f1(int a1) => ref2(f2, a1, 2);

  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser f2(int a1, int a2) => ref3(f3, a1, a2, 3);

  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser f3(int a1, int a2, int a3) => ref4(f4, a1, a2, a3, 4);

  // ignore: petitparser_tools/avoid_dynamic_parser_type
  Parser f4(int a1, int a2, int a3, int a4) => ref5(f5, a1, a2, a3, a4, 5);

  // ignore: petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_sequence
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
  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser start() => ref(f0);

  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser f0() => ref(f1, 1);

  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser f1(int a1) => ref(f2, a1, 2);

  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser f2(int a1, int a2) => ref(f3, a1, a2, 3);

  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser f3(int a1, int a2, int a3) => ref(f4, a1, a2, a3, 4);

  // ignore: deprecated_member_use_from_same_package, petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_ref
  Parser f4(int a1, int a2, int a3, int a4) => ref(f5, a1, a2, a3, a4, 5);

  // ignore: petitparser_tools/avoid_dynamic_parser_type, petitparser_tools/prefer_typed_sequence
  Parser f5(int a1, int a2, int a3, int a4, int a5) => [
    a1.toString().toParser(),
    a2.toString().toParser(),
    a3.toString().toParser(),
    a4.toString().toParser(),
    a5.toString().toParser(),
  ].toSequenceParser();
}

class BuggedGrammarDefinition extends GrammarDefinition<void> {
  @override
  Parser<void> start() => epsilon();

  // ignore: petitparser_tools/left_recursion, petitparser_tools/unused_parser
  Parser<void> directRecursion1() => ref0(directRecursion1);

  // ignore: petitparser_tools/left_recursion, petitparser_tools/unused_parser
  Parser<void> indirectRecursion1() => ref0(indirectRecursion2);

  // ignore: petitparser_tools/unused_parser
  Parser<void> indirectRecursion2() => ref0(indirectRecursion3);

  // ignore: petitparser_tools/unused_parser
  Parser<void> indirectRecursion3() => ref0(indirectRecursion1);

  // ignore: petitparser_tools/unused_parser
  Parser<void> delegation1() => ref0(delegation2);

  // ignore: petitparser_tools/unused_parser
  Parser<void> delegation2() => ref0(delegation3);

  // ignore: petitparser_tools/unused_parser
  Parser<void> delegation3() => epsilon();
}

class LambdaGrammarDefinition extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() => ref0(expression).end();

  Parser<Object?> expression() =>
      [ref0(variable), ref0(abstraction), ref0(application)].toChoiceParser();

  Parser<String> variable() => seq2(letter(), word().star()).flatten().trim();

  Parser<Object?> abstraction() => seq4(
    ref1(token, '\\'),
    ref0(variable),
    ref1(token, '.'),
    ref0(expression),
  );

  Parser<Object?> application() => seq4(
    ref1(token, '('),
    ref0(expression),
    ref0(expression),
    ref1(token, ')'),
  );

  Parser<String> token(String value) => char(value).trim();
}

class ExpressionGrammarDefinition extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() => ref0(terms).end();

  Parser<Object?> terms() => [ref0(addition), ref0(factors)].toChoiceParser();

  Parser<Object?> addition() =>
      ref0(factors).plusSeparated(ref1(token, anyOf('+-')));

  Parser<Object?> factors() =>
      [ref0(multiplication), ref0(power)].toChoiceParser();

  Parser<Object?> multiplication() =>
      ref0(power).plusSeparated(ref1(token, anyOf('*/')));

  Parser<Object?> power() => ref0(primary).plusSeparated(char('^').trim());

  Parser<Object?> primary() =>
      [ref0(number), ref0(parentheses)].toChoiceParser();

  Parser<String> number() => ref1(
    token,
    seq3(
      char('-').optional(),
      digit().plus(),
      seq2(char('.'), digit().plus()).optional(),
    ),
  );

  Parser<Object?> parentheses() =>
      seq3(ref1(token, '('), ref0(terms), ref1(token, ')'));

  Parser<String> token(Object value) {
    if (value is String) {
      return char(value).trim();
    } else if (value is Parser) {
      return value.flatten().trim();
    }
    throw ArgumentError.value(value, 'unable to parse');
  }
}

class _PrivateRuleGrammarDefinition extends GrammarDefinition<String> {
  @override
  Parser<String> start() => ref0(_item);

  Parser<String> _item() => ref1(token, digit().plusString());

  Parser<String> token(Parser<String> parser) => parser.trim();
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
      ..value.equals(('1', ',', '2'));
    check(parser).parse('1,2,3').isSuccess
      ..isAtEnd
      ..value.equals(('1', ',', ('2', ',', '3')));
  });
  test('parser', () {
    final parser = parserDefinition.build();
    check(parser).parse('1,2').isSuccess
      ..isAtEnd
      ..value.equals((1, ',', 2));
    check(parser).parse('1,2,3').isSuccess
      ..isAtEnd
      ..value.equals((1, ',', (2, ',', 3)));
  });
  test('token', () {
    final parser = tokenDefinition.build();
    check(parser).parse('1, 2').isSuccess
      ..isAtEnd
      ..value.equals(('1', ',', '2'));
    check(parser).parse('1, 2, 3').isSuccess
      ..isAtEnd
      ..value.equals(('1', ',', ('2', ',', '3')));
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
  group('labeled and wrap', () {
    final supportsNames =
        defaultReferenceLabel(
          ref0(tokenDefinition.start) as ResolvableParser<dynamic>,
        ) !=
        null;
    final skipWithoutNames = supportsNames
        ? null
        : 'Function names are unavailable on this runtime';
    test('build and buildFrom forward wrap callback', () {
      final count = <String>[];
      final parser = tokenDefinition.build(
        wrap: <T>(source, target) {
          final label = 'n${count.length}';
          count.add(label);
          return target.captureResultGeneric(<S>(p) => p.labeled(label))
              as Parser<T>;
        },
      );
      check(parser).isA<LabelParser<dynamic>>();
      check(count).isNotEmpty;
      check(parser).parse('1, 2').isSuccess.isAtEnd;

      final sub = tokenDefinition.buildFrom(
        ref0(tokenDefinition.element),
        wrap: <T>(source, target) =>
            target.captureResultGeneric(<S>(p) => p.labeled('sub'))
                as Parser<T>,
      );
      check(sub)
          .isA<LabelParser<dynamic>>()
          .has('label', (p) => p.label)
          .equals('sub');
    });
    test(
      'build(labeled: true) labels public, private, and parameterized rules',
      () {
        final def = _PrivateRuleGrammarDefinition();
        final parser = def.build(labeled: true);
        check(parser)
            .isA<LabelParser<String>>()
            .has('label', (p) => p.label)
            .equals('start');
        final item = parser.children.single;
        check(item)
            .isA<LabelParser<String>>()
            .has('label', (p) => p.label)
            .equals('_item');
        check(item.children.single)
            .isA<LabelParser<String>>()
            .has('label', (p) => p.label)
            .startsWith('token(');
        check(parser).parse(' 42 ').isSuccess.value.equals('42');
      },
      skip: skipWithoutNames,
    );
  });
}
