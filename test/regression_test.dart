import 'dart:math';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

typedef Evaluator = num Function(num value);

Parser element() => char('(').seq(ref0(content)).seq(char(')'));

Parser<Object?> content() => [ref0(element), any()].toChoiceParser().star();
final nestedParser = resolve(ref0(content)).flatten().end();

class ParensGrammar extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() =>
      [seq3(char('('), ref0(start), char(')')), epsilon()].toChoiceParser();
}

class NestedGrammar1 {
  Parser<Object?> start() => ref0(term).end();
  Parser<Object?> term() =>
      [ref0(nestedTerm), ref0(singleCharacter)].toChoiceParser();
  Parser<Object?> nestedTerm() => seq3(
    char('(').map((value) => "'$value' (nestedTerm)"),
    ref0(term),
    char(')').map((value) => "'$value' (nestedTerm)"),
  );
  Parser<Object?> singleCharacter() => [
    char('(').map((value) => "'$value' (singleCharacter)"),
    char(')').map((value) => "'$value' (singleCharacter)"),
    char('0').map((value) => "'$value' (singleCharacter)"),
  ].toChoiceParser();
}

class NestedGrammar2 {
  Parser<Object?> start() => ref0(term).end();
  Parser<Object?> term() =>
      [ref0(nestedTerm), ref0(singleCharacter)].toChoiceParser().plus();
  Parser<Object?> nestedTerm() => seq3(
    char('(').map((value) => "'$value' (nestedTerm)"),
    ref0(term),
    char(')').map((value) => "'$value' (nestedTerm)"),
  );
  Parser<Object?> singleCharacter() => [
    char('(').map((value) => "'$value' (singleCharacter)"),
    char(')').map((value) => "'$value' (singleCharacter)"),
    char('0').map((value) => "'$value' (singleCharacter)"),
  ].toChoiceParser();
}

class NestedGrammar3 {
  Parser<Object?> start() => ref0(term).end();
  Parser<Object?> term() =>
      [ref0(nestedTerm), ref0(singleCharacter)].toChoiceParser().plus();
  Parser<Object?> nestedTerm() => seq3(
    char('(').map((value) => "'$value' (nestedTerm)"),
    ref0(term),
    char(')').map((value) => "'$value' (nestedTerm)"),
  );
  Parser<Object?> singleCharacter() => [
    char('(').map((value) => "'$value' (singleCharacter)"),
    char('0').map((value) => "'$value' (singleCharacter)"),
  ].toChoiceParser();
}

class ProtobufGrammar extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() => ref0(file);
  Parser<Object?> file() => seq2(
    ref0(definition).star(),
    [endOfInput().trim(), ref0(definition)].toChoiceParser(),
  );
  Parser<Object?> definition() => ref0(message);
  Parser<Object?> message() => seq4(
    string('message').trim(),
    ref0(identifier).trim(),
    char('{').trim(),
    char('}').trim(),
  );
  Parser<String> identifier() =>
      seq2(letter(), word().star()).flatten(message: 'identifier expected');
}

class AssignmentGrammar extends GrammarDefinition<Object?> {
  @override
  Parser<Object?> start() =>
      [ref0(assignment), ref0(expression)].toChoiceParser().end();
  Parser<Object?> assignment() =>
      seq4(ref0(variable), ref0(indexed).star(), char('='), ref0(expression));
  Parser<Object?> expression() {
    final expr = ExpressionBuilder<dynamic>();
    expr.primitive(ref0(number));
    expr.primitive(ref0(variable));
    expr.primitive(ref0(literalArray));
    expr.group().postfix(ref0(indexed), (a, b) => (a, b));
    expr.group().left(char('+'), (a, op, b) => (a, op, b));
    return expr.build();
  }

  Parser<String> number() => digit();
  Parser<String> variable() => letter();
  Parser<Object?> literalArray() =>
      seq3(char('['), ref0(expression).starSeparated(char(',')), char(']'));
  Parser<Object?> indexed() => seq3(char('['), ref0(expression), char(']'));
}

void main() {
  test('flatten().trim()', () {
    // ignore: petitparser_tools/character_repeater
    final parser = word().plus().flatten().trim();
    check(parser).parse('ab1').isSuccess
      ..isAtEnd
      ..value.equals('ab1');
    check(parser).parse(' ab1 ').isSuccess
      ..isAtEnd
      ..value.equals('ab1');
    check(parser).parse('  ab1  ').isSuccess
      ..isAtEnd
      ..value.equals('ab1');
  });
  test('trim().flatten()', () {
    final parser = word().plus().trim().flatten();
    check(parser).parse('ab1').isSuccess
      ..isAtEnd
      ..value.equals('ab1');
    check(parser).parse(' ab1 ').isSuccess
      ..isAtEnd
      ..value.equals(' ab1 ');
    check(parser).parse('  ab1  ').isSuccess
      ..isAtEnd
      ..value.equals('  ab1  ');
  });
  test('parse padded and limited number', () {
    final parser = digit().timesString(2).callCC<String>((
      continuation,
      context,
    ) {
      final result = continuation(context);
      if (result is Success && int.parse(result.value) > 31) {
        return context.failure('00-31 expected');
      } else {
        return result;
      }
    });
    check(parser).parse('00').isSuccess
      ..isAtEnd
      ..value.equals('00');
    check(parser).parse('24').isSuccess
      ..isAtEnd
      ..value.equals('24');
    check(parser).parse('31').isSuccess
      ..isAtEnd
      ..value.equals('31');
    check(parser).parse('32').isFailure
      ..isAtStart
      ..message.equals('00-31 expected');
    check(parser).parse('3').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
  });
  group('date format parser', () {
    final day = 'dd'.toParser().map(
      (token) => digit()
          .timesString(2)
          .map((value) => MapEntry(#day, int.parse(value))),
    );
    final month = 'mm'.toParser().map(
      (token) => digit()
          .timesString(2)
          .map((value) => MapEntry(#month, int.parse(value))),
    );
    final year = 'yyyy'.toParser().map(
      (token) => digit()
          .timesString(4)
          .map((value) => MapEntry(#year, int.parse(value))),
    );

    final spacing = whitespace().map(
      (token) => whitespace().star().map((value) => const MapEntry(#unused, 0)),
    );
    final verbatim = any().map(
      (token) => token.toParser().map((value) => const MapEntry(#unused, 0)),
    );

    final entries = [day, month, year, spacing, verbatim].toChoiceParser();
    final format = entries.star().end().map(
      (parsers) => parsers.toSequenceParser().map((entries) {
        final arguments = Map.fromEntries(entries);
        return DateTime(
          arguments[#year] ?? DateTime.now().year,
          arguments[#month] ?? DateTime.january,
          arguments[#day] ?? 1,
        );
      }),
    );

    test('iso', () {
      final date = format.parse('yyyy-mm-dd').value;
      check(date).parse('1980-06-11').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1980, 6, 11));
      check(date).parse('1982-08-24').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1982, 8, 24));
      check(date).parse('1984.10.31').isFailure
        ..position.equals(4)
        ..message.equals('"-" expected');
    });
    test('europe', () {
      final date = format.parse('dd.mm.yyyy').value;
      check(date).parse('11.06.1980').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1980, 6, 11));
      check(date).parse('24.08.1982').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1982, 8, 24));
      check(date).parse('1984').isFailure
        ..position.equals(2)
        ..message.equals('"." expected');
    });
    test('us', () {
      final date = format.parse('mm/dd/yyyy').value;
      check(date).parse('06/11/1980').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1980, 6, 11));
      check(date).parse('08/24/1982').isSuccess
        ..isAtEnd
        ..value.equals(DateTime(1982, 8, 24));
      check(date).parse('Hello').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
  });
  test('stackoverflow.com/questions/64670722', () {
    final delimited = any().callCC<String>((continuation, context) {
      final delimiter = continuation(context).value.toParser();
      final parser = seq3(
        delimiter,
        delimiter.neg().star().flatten(),
        delimiter,
      ).map3((_, value, _) => value);
      return parser.parseOn(context);
    });
    check(delimited).parse('"hello"').isSuccess
      ..isAtEnd
      ..value.equals('hello');
    check(delimited).parse('/hello/').isSuccess
      ..isAtEnd
      ..value.equals('hello');
    check(delimited).parse(',hello,').isSuccess
      ..isAtEnd
      ..value.equals('hello');
    check(delimited).parse('xhellox').isSuccess
      ..isAtEnd
      ..value.equals('hello');
    check(delimited).parse('abc').isFailure
      ..position.equals(3)
      ..message.equals('"a" expected');
  });
  test('function evaluator', () {
    final builder = ExpressionBuilder<Evaluator>();
    builder
      ..primitive(
        digit()
            .plus()
            .seq(char('.').seq(digit().plus()).optional())
            .flatten()
            .trim()
            .map((a) {
              final number = num.parse(a);
              return (num value) => number;
            }),
      )
      ..primitive(
        char('x').trim().map(
          (_) =>
              (value) => value,
        ),
      );
    builder.wrapper(char('(').trim(), char(')').trim(), (_, a, _) => a);
    // power is right-associative
    builder.group().right(
      char('^').trim(),
      (a, _, b) =>
          (num value) => pow(a(value), b(value)),
    );
    // negation is a prefix operator
    builder.group().prefix(
      char('-').trim(),
      (_, a) =>
          (num value) => -a(value),
    );
    // multiplication and addition are left-associative
    builder.group()
      ..left(
        char('*').trim(),
        (a, _, b) =>
            (num value) => a(value) * b(value),
      )
      ..left(
        char('/').trim(),
        (a, _, b) =>
            (num value) => a(value) / b(value),
      );
    builder.group()
      ..left(
        char('+').trim(),
        (a, _, b) =>
            (num value) => a(value) + b(value),
      )
      ..left(
        char('-').trim(),
        (a, _, b) =>
            (num value) => a(value) - b(value),
      );
    final parser = builder.build().end();

    final expression = parser.parse('5 * x ^ 3 - 2').value;
    check(expression(-2)).equals(-42);
    check(expression(-1)).equals(-7);
    check(expression(0)).equals(-2);
    check(expression(1)).equals(3);
    check(expression(2)).equals(38);

    final negatePower = parser.parse('-x ^ 2').value;
    check(negatePower(3)).equals(-9);
    final parenNegatePower = parser.parse('(-x) ^ 2').value;
    check(parenNegatePower(3)).equals(9);
    final negExpPower = parser.parse('2 ^ -x ^ 2').value;
    check(negExpPower(2)).equals(pow(2, -4));
  });
  test('stackoverflow.com/q/67617000/82303', () {
    check(nestedParser).parse('()').isSuccess
      ..isAtEnd
      ..value.equals('()');
    check(nestedParser).parse('(a)').isSuccess
      ..isAtEnd
      ..value.equals('(a)');
    check(nestedParser).parse('(a()b)').isSuccess
      ..isAtEnd
      ..value.equals('(a()b)');
    check(nestedParser).parse('(a(b)c)').isSuccess
      ..isAtEnd
      ..value.equals('(a(b)c)');
    check(nestedParser).parse('(a()b(cd))').isSuccess
      ..isAtEnd
      ..value.equals('(a()b(cd))');
  });
  group('github.com/petitparser/dart-petitparser/issues/109', () {
    // The digit defines how many characters are read by the data parser.
    Parser<int> buildMetadataParser() => digit().flatten().map(int.parse);
    Parser<String> buildDataParser(int count) => any().timesString(count);

    const input = '4database';
    test('split', () {
      final metadataParser = buildMetadataParser();
      final metadataResult = metadataParser.parse(input);
      final dataParser = buildDataParser(metadataResult.value);
      final dataResult = dataParser.parseOn(metadataResult);
      check(dataResult.value).equals('data');
    });
    test('continuation', () {
      final parser = buildMetadataParser().callCC((continuation, context) {
        final metadataResult = continuation(context);
        final dataParser = buildDataParser(metadataResult.value);
        return dataParser.parseOn(metadataResult);
      });
      check(parser.parse(input).value).equals('data');
    });
  });
  group('stackoverflow.com/questions/68105573', () {
    const firstInput = '(use = "official").empty()';
    const secondInput = '((5 + 5) * 5) + 5';

    test('greedy', () {
      final parser = seq3(
        char('('),
        any().starGreedy(char(')')).flatten(),
        char(')'),
      );
      check(parser.parse(firstInput).value)
          .equals(('(', 'use = "official").empty(', ')'));
      check(parser.parse(secondInput).value).equals(('(', '(5 + 5) * 5', ')'));
    });
    test('lazy', () {
      final parser = seq3(
        char('('),
        any().starLazy(char(')')).flatten(),
        char(')'),
      );
      check(parser.parse(firstInput).value)
          .equals(('(', 'use = "official"', ')'));
      check(parser.parse(secondInput).value).equals(('(', '(5 + 5', ')'));
    });
    test('recursive', () {
      final inner = undefined<Object?>();
      final parser = seq3(
        char('('),
        inner.starLazy(char(')')).flatten(),
        char(')'),
      );
      inner.set([parser, any()].toChoiceParser());
      check(parser.parse(firstInput).value)
          .equals(('(', 'use = "official"', ')'));
      check(parser.parse(secondInput).value).equals(('(', '(5 + 5) * 5', ')'));
    });
    test('recursive (better)', () {
      final inner = undefined<Object?>();
      final parser = seq3(char('('), inner.star().flatten(), char(')'));
      inner.set([parser, pattern('^)')].toChoiceParser());
      check(parser.parse(firstInput).value)
          .equals(('(', 'use = "official"', ')'));
      check(parser.parse(secondInput).value).equals(('(', '(5 + 5) * 5', ')'));
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/112', () {
    final inner = digit().repeat(2);
    test('original', () {
      final parser = inner.callCC<List<String>>((continuation, context) {
        final result = continuation(context);
        if (result is Success && result.value[0] != result.value[1]) {
          return context.failure('values do not match');
        } else {
          return result;
        }
      });
      check(parser).parse('11').isSuccess
        ..isAtEnd
        ..value.deepEquals(['1', '1']);
      check(parser).parse('22').isSuccess
        ..isAtEnd
        ..value.deepEquals(['2', '2']);
      check(parser).parse('33').isSuccess
        ..isAtEnd
        ..value.deepEquals(['3', '3']);
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('12').isFailure
        ..isAtStart
        ..message.equals('values do not match');
      check(parser).parse('21').isFailure
        ..isAtStart
        ..message.equals('values do not match');
    });
    test('where', () {
      final parser = inner.where(
        (value) => value[0] == value[1],
        factory: (context, success) => context.failure('values do not match'),
      );
      check(parser).parse('11').isSuccess
        ..isAtEnd
        ..value.deepEquals(['1', '1']);
      check(parser).parse('22').isSuccess
        ..isAtEnd
        ..value.deepEquals(['2', '2']);
      check(parser).parse('33').isSuccess
        ..isAtEnd
        ..value.deepEquals(['3', '3']);
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('12').isFailure
        ..isAtStart
        ..message.equals('values do not match');
      check(parser).parse('21').isFailure
        ..isAtStart
        ..message.equals('values do not match');
    });
  });
  test('github.com/petitparser/dart-petitparser/issues/121', () {
    final parser = seq3(
      pattern('A-Za-z_'),
      pattern('0-9A-Za-z_ ()-').star(),
      char('.').not(message: 'end of id expected'),
    ).flatten();
    check(parser).parse('foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(parser).parse('foo.1').isFailure
      ..position.equals(3)
      ..message.equals('end of id expected');
  });
  test('github.com/petitparser/dart-petitparser/issues/126', () {
    final parser = ParensGrammar().build();
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.isNull;
    check(parser).parse('()').isSuccess
      ..isAtEnd
      ..value.equals(('(', null, ')'));
    check(parser).parse('(())').isSuccess
      ..isAtEnd
      ..value.equals(('(', ('(', null, ')'), ')'));
    check(parser).parse('((()))').isSuccess
      ..isAtEnd
      ..value.equals(('(', ('(', ('(', null, ')'), ')'), ')'));
  });
  group('stackoverflow.com/questions/73260748', () {
    test('Case 1', () {
      final parser = resolve(NestedGrammar1().start());
      check(parser).parse('(0)').isSuccess
        ..isAtEnd
        ..value.equals((
          "'(' (nestedTerm)",
          "'0' (singleCharacter)",
          "')' (nestedTerm)",
        ));
    });
    test('Case 2', () {
      final parser = resolve(NestedGrammar2().start());
      check(parser).parse('(0)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          "'(' (singleCharacter)",
          "'0' (singleCharacter)",
          "')' (singleCharacter)",
        ]);
    });
    test('Case 3', () {
      final parser = resolve(NestedGrammar3().start());
      check(parser).parse('(0)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().matchesInOrder([
          .it()
            ..isA<(Object?, Object?, Object?)>().which(
              .it()
                ..has(r'$1', (r) => r.$1).equals("'(' (nestedTerm)")
                ..has(
                  r'$2',
                  (r) => r.$2,
                ).isA<Iterable<Object?>>().deepEquals(["'0' (singleCharacter)"])
                ..has(r'$3', (r) => r.$3).equals("')' (nestedTerm)"),
            ),
        ]);
    });
  });
  group('stackoverflow.com/questions/75278583', () {
    final primitive = seq5(
      uppercase(),
      char('|'),
      digit().plus(),
      char('|'),
      uppercase(),
    ).flatten().trim();
    final parsers = {
      'poster': (() {
        final inner = undefined<dynamic>();
        final paren = seq3(char('(').trim(), inner.star(), char(')').trim());
        inner.set([paren, pattern('^)')].toChoiceParser());
        return inner.end();
      })(),
      'improved': (() {
        final outer = undefined<dynamic>();
        final inner = undefined<dynamic>();
        final operator = [string('&&'), string('||')].toChoiceParser();
        outer.set(inner.plusSeparated(operator));
        final paren = seq3(char('(').trim(), outer, char(')').trim());
        inner.set([paren, primitive].toChoiceParser());
        return outer.end();
      })(),
      'expression': (() {
        final builder = ExpressionBuilder<Object>();
        builder.primitive(primitive);
        builder.wrapper(
          char('(').trim(),
          char(')').trim(),
          (l, v, r) => [l, v, r],
        );
        builder.group()
          ..left(string('&&').trim(), (a, op, b) => [a, '&&', b])
          ..left(string('||').trim(), (a, op, b) => [a, '||', b]);
        return builder.build().end();
      })(),
    };
    final inputs = {
      'single': '(S|69|L)',
      '&&': '(S|69|L && S|69|L)',
      '||': '(S|69|L || S|69|L)',
      'short': '((S|69|L || S|69|L) || S|69|L)',
      'long':
          '(((S|69|L || S|69|R || S|72|L || S|72|R) && ((S|62|L && (S|78|L '
          '|| S|55|L) && (S|77|L || S|1|L)) || (S|62|R && (S|78|R || S|55|R) &&'
          ' (S|77|R || S|1|R)))) && (M|34|L || M|34|R) && (((M|40|L && M|39|L &'
          '& M|36|L) || (M|40|R && M|39|R && M|36|R)) || ((M|38|L && M|36|L && '
          'M|37|L) || (M|38|R && M|36|R && M|37|R))))',
    };
    for (final input in inputs.entries) {
      for (final parser in parsers.entries) {
        test('${parser.key} with ${input.key}', () {
          check(parser.value.accept(input.value)).isTrue;
        });
      }
    }
  });
  group('stackoverflow.com/questions/75503464', () {
    final builder = ExpressionBuilder<Object?>();
    final primitive = seq5(
      uppercase(),
      char('|'),
      digit().plus(),
      char('|'),
      uppercase(),
    ).flatten(message: 'value expected').trim();
    builder.primitive(primitive);
    builder.wrapper(char('(').trim(), char(')').trim(), (l, v, r) => v);
    builder.group()
      ..left(string('&&').trim(), (a, op, b) => ['&&', a, b])
      ..left(string('||').trim(), (a, op, b) => ['||', a, b]);
    final parser = builder.build().end();
    test('success', () {
      check(parser).parse('S|69|L').isSuccess
        ..isAtEnd
        ..value.equals('S|69|L');
      check(parser).parse('(S|69|L)').isSuccess
        ..isAtEnd
        ..value.equals('S|69|L');
      check(parser).parse('S|69|L && S|69|R').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['&&', 'S|69|L', 'S|69|R']);
      check(parser).parse('S|69|L || S|69|R').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['||', 'S|69|L', 'S|69|R']);
    });
    test('value error', () {
      check(parser).parse('S|fail|L').isFailure
        ..isAtStart
        ..message.equals('value expected');
      check(parser).parse('(S|fail|L)').isFailure
        ..isAtStart
        ..message.equals('value expected');
      check(parser).parse('S|69|L && S|fail|R').isFailure
        ..position.equals(7)
        ..message.equals('end of input expected');
      check(parser).parse('S|69|L || S|fail|R').isFailure
        ..position.equals(7)
        ..message.equals('end of input expected');
    });
    test('other error', () {
      check(parser).parse('(S|69|L').isFailure
        ..isAtStart
        ..message.equals('value expected');
      check(parser).parse('S|69|L &').isFailure
        ..position.equals(7)
        ..message.equals('end of input expected');
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/145', () {
    test('solution 1', () {
      final parser = seq3(
        char('*'),
        seq2(
          whitespace().not(),
          [
            seq2(whitespace(), char('*')),
            char('*'),
          ].toChoiceParser().neg().plus(),
        ).flatten(),
        char('*'),
      ).map3((_, value, _) => value);
      check(parser.parse('*valid*').value).equals('valid');
      check(parser.accept('* invalid*')).isFalse;
      check(parser.accept('*invalid *')).isFalse;
    });
    test('solution 2', () {
      final parser = seq3(
        char('*'),
        char('*').neg().plus().flatten(),
        char('*'),
      ).map3((_, value, _) => value).where((value) => value.trim() == value);
      check(parser.parse('*valid*').value).equals('valid');
      check(parser.accept('* invalid*')).isFalse;
      check(parser.accept('*invalid *')).isFalse;
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/147', () {
    final surrogatePair = seq2(
      pattern('\uD800-\uDBFF'),
      pattern('\uDC00-\uDFFF'),
    ).flatten();
    test('laughing emoji', () {
      const input = '\u{1f606}';
      check(input).length.equals(2);
      check(surrogatePair).parse(input).isSuccess
        ..isAtEnd
        ..value.equals('😆');
    });
    test('heart character', () {
      const input = '\u2665';
      check(input).length.equals(1);
      check(surrogatePair).parse(input).isFailure.isAtStart;
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/155', () {
    Parser<String> chars() => anyOf('abc');
    Parser<String> direct() => chars().starString().end();
    Parser<String> reference() => ref0(chars).starString().end();

    test('direct', () {
      final parser = resolve(direct());
      check(linter(parser)).isEmpty;
    });
    test('reference', () {
      final parser = resolve(reference());
      check(linter(parser))
          .matchesInOrder([.it()..title.equals('Character repeater')]);
    });
    test('reference (optimized)', () {
      final parser = optimize(resolve(reference()));
      check(linter(parser)).isEmpty;
      check(parser).isDeepEqualTo(direct());
    });
  });
  test('github.com/petitparser/dart-petitparser/issues/158', () {
    final extended = pattern('À-ÿ');
    check(extended).parse('ä').isSuccess
      ..isAtEnd
      ..value.equals('ä');
    check(extended).parse('ï').isSuccess
      ..isAtEnd
      ..value.equals('ï');
  });
  group('github.com/petitparser/dart-petitparser/issues/162', () {
    final uppercase = char('A').plus().map((_) => 'success');
    final anycase = char('A', ignoreCase: true).plus().map((_) => 'fallback');
    test('question', () {
      final parser = [uppercase, anycase].toChoiceParser().end();
      check(parser).parse('AAAA').isSuccess
        ..isAtEnd
        ..value.equals('success');
      check(parser).parse('aaaAAaaa').isSuccess
        ..isAtEnd
        ..value.equals('fallback');
      check(parser).parse('AAaaAA').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
    });
    test('possible fix', () {
      final parser = [uppercase.end(), anycase.end()].toChoiceParser();
      check(parser).parse('AAAA').isSuccess
        ..isAtEnd
        ..value.equals('success');
      check(parser).parse('aaaAAaaa').isSuccess
        ..isAtEnd
        ..value.equals('fallback');
      check(parser).parse('AAaaAA').isSuccess
        ..isAtEnd
        ..value.equals('fallback');
    });
    test('more general', () {
      final parser = [
        uppercase.skip(after: anycase.not()),
        anycase,
      ].toChoiceParser().end();
      check(parser).parse('AAAA').isSuccess
        ..isAtEnd
        ..value.equals('success');
      check(parser).parse('aaaAAaaa').isSuccess
        ..isAtEnd
        ..value.equals('fallback');
      check(parser).parse('AAaaAA').isSuccess
        ..isAtEnd
        ..value.equals('fallback');
    });
  });
  group('https://stackoverflow.com/questions/78078779', () {
    test('How to consume only as long as another parser accepts?', () {
      final parser = digit().plusLazy(digit().repeat(3).not());
      check(parser).parse('123').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['1']);
      check(parser).parse('1234').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['1', '2']);
    });
    test('How to recognize a list of items with optional delimiters?', () {
      final parser = digit().plusSeparated(char(',').optional());
      check(parser).parse('1,2,3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals([',', ',']),
        );
      check(parser).parse('12,3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals([null, ',']),
        );
    });
  });
  group('https://stackoverflow.com/questions/78701485', () {
    final wholeNumber = digit().plus().trim();
    final number = seq3(wholeNumber.plus(), char('.').optional(), wholeNumber);
    test('original', () {
      final parser = seq3(char('('), number, char(')'));
      check(parser).parse('(0.53)').isSuccess.isAtEnd;
      check(parser).parse('(0.53,00)').isFailure
        ..position.equals(5)
        ..message.equals('")" expected');
    });
    test('modified', () {
      final parser = seq4(
        char('('),
        number,
        char(',').not(message: 'remove comma'),
        char(')'),
      );
      check(parser).parse('(0.53)').isSuccess.isAtEnd;
      check(parser).parse('(0.53,00)').isFailure
        ..position.equals(5)
        ..message.equals('remove comma');
    });
  });
  group('github.com/petitparser/dart-petitparser/discussions/177', () {
    test('continuation', () {
      final variables = ['first', 'second'];
      final parser = failure<String>().callCC(
        (continuation, context) => variables
            .map((each) => each.toParser())
            .toChoiceParser()
            .parseOn(context),
      );
      check(parser).parse('first').isSuccess.isAtEnd;
      check(parser).parse('second').isSuccess.isAtEnd;
      check(parser).parse('third').isFailure.isAtStart;
      variables.add('third');
      check(parser).parse('third').isSuccess.isAtEnd;
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/80', () {
    final surrogatePair = seq2(
      pattern('\uD800-\uDBFF'),
      pattern('\uDC00-\uDFFF'),
    );
    final decodedSurrogatePair = surrogatePair.map2(
      (hi, lo) =>
          0x400 * (hi.codeUnitAt(0) - 0xD800) +
          (lo.codeUnitAt(0) - 0xDC00) +
          0x10000,
    );
    test('en.wikipedia.org/wiki/UTF-16#Examples', () {
      check(decodedSurrogatePair).parse('\u{10437}').isSuccess
        ..isAtEnd
        ..value.equals(0x10437);
      check(decodedSurrogatePair).parse('\u{24B62}').isSuccess
        ..isAtEnd
        ..value.equals(0x24B62);
    });
    test('#issuecomment-2510905396', () {
      final parser = decodedSurrogatePair.where(
        (value) => 0x20000 <= value && value <= 0x2FFFF,
      );
      check(parser).parse('\u{20000}').isSuccess
        ..isAtEnd
        ..value.equals(0x20000);
      check(parser).parse('\u{2abcd}').isSuccess
        ..isAtEnd
        ..value.equals(0x2abcd);
      check(parser).parse('\u{2FFFF}').isSuccess
        ..isAtEnd
        ..value.equals(0x2FFFF);
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/184', () {
    final parser = ProtobufGrammar().build();
    test('valid', () {
      check(parser.parse(' ')).isSuccess.isAtEnd;
      check(parser.parse('message foo {} ')).isSuccess.isAtEnd;
      check(parser.parse('message foo {} message bar {} ')).isSuccess.isAtEnd;
    });
    test('invalid', () {
      check(parser.parse('message ')).isFailure
        ..position.equals(8)
        ..message.equals('identifier expected');
      check(parser.parse('message 123')).isFailure
        ..position.equals(8)
        ..message.equals('identifier expected');
      check(parser.parse('message Empty')).isFailure
        ..position.equals(13)
        ..message.equals('"{" expected');
      check(parser.parse('message Empty {')).isFailure
        ..position.equals(15)
        ..message.equals('"}" expected');
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/191', () {
    test('simple', () {
      final zero = '0'.toParser();
      final one = '1'.toParser();
      final parser = [seq2(zero, one), one].toChoiceParser().star().flatten();
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('01').isSuccess
        ..isAtEnd
        ..value.equals('01');
      check(parser).parse('11').isSuccess
        ..isAtEnd
        ..value.equals('11');
      check(parser).parse('011').isSuccess
        ..isAtEnd
        ..value.equals('011');
      check(parser).parse('0101').isSuccess
        ..isAtEnd
        ..value.equals('0101');
    });
    test('general', () {
      final zero = '0'.toParser();
      final one = '1'.toParser();
      final parser = [zero, one]
          .toChoiceParser()
          .callCC<String>((continuation, context) {
            // Parse the original choice parser (zero or one).
            final result = continuation(context);
            // If this is a success and the result is '0', create a new parser
            // and follow up with it after the original choice parser.
            if (result case Success(value: '0')) {
              return '1'.toParser().parseOn(result);
            }
            // Otherwise return the result of the original choice parser.
            return result;
          })
          .star()
          .flatten();
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('01').isSuccess
        ..isAtEnd
        ..value.equals('01');
      check(parser).parse('11').isSuccess
        ..isAtEnd
        ..value.equals('11');
      check(parser).parse('011').isSuccess
        ..isAtEnd
        ..value.equals('011');
      check(parser).parse('0101').isSuccess
        ..isAtEnd
        ..value.equals('0101');
    });
  });
  group('github.com/petitparser/dart-petitparser/issues/193', () {
    final parser = AssignmentGrammar().build();
    test('number', () {
      check(parser).parse('1').isSuccess.isAtEnd;
    });
    test('variable', () {
      check(parser).parse('a').isSuccess.isAtEnd;
      check(parser).parse('a[1]').isSuccess.isAtEnd;
      check(parser).parse('a[1+2]').isSuccess.isAtEnd;
      check(parser).parse('a[1][2]').isSuccess.isAtEnd;
    });
    test('array', () {
      check(parser).parse('[]').isSuccess.isAtEnd;
      check(parser).parse('[1]').isSuccess.isAtEnd;
      check(parser).parse('[1,2]').isSuccess.isAtEnd;
    });
    test('addition', () {
      check(parser).parse('1+2').isSuccess.isAtEnd;
      check(parser).parse('1+2+3').isSuccess.isAtEnd;
    });
    test('assignment', () {
      check(parser).parse('a=1').isSuccess.isAtEnd;
      check(parser).parse('a=2+3').isSuccess.isAtEnd;
      check(parser).parse('a[1]=2').isSuccess.isAtEnd;
      check(parser).parse('a[1][2+3]=4').isSuccess.isAtEnd;
      check(parser).parse('a[1]=[2+3][4]').isSuccess.isAtEnd;
    });
    test('examples', () {
      check(parser).parse('a[0]').isSuccess.isAtEnd;
      check(parser).parse('a[0][0]').isSuccess.isAtEnd;
      check(parser).parse('[1,2,3][0]+[[1,2],1][0][0]').isSuccess.isAtEnd;
    });
  });
}
