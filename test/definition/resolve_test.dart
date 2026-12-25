import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:petitparser/src/definition/internal/label.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

Parser<String> _topLevelSample() => char('z');

Parser<String> _selfLabeledRule() => char('s').labeled('_selfLabeledRule');

String? _labelOf(Parser parser) =>
    defaultReferenceLabel(parser as ResolvableParser<dynamic>);

Parser<String> _topLevelWithArgs(
  Object? a, [
  Object? b,
  Object? c,
  Object? d,
]) => char('z');

class _MultilineObject {
  const new();

  @override
  String toString() => 'line1\nline2\nline3\nvery long trailing content here';
}

class _LabelGrammar {
  Parser<String> publicRule() => ref0(_privateRule);
  Parser<String> _privateRule() => char('p');
  static Parser<String> staticRule() => char('s');
  Parser<String> paramRule(String token, int count) =>
      string(token).timesString(count);
}

void main() {
  Parser<String> numberToken() => seq3(
    char('-').optional(),
    digit().plus(),
    seq2(char('.'), digit().plus()).optional(),
  ).flatten().trim();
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
      seq3(
        ref0(number),
        char(','),
        ref0(list),
      ).map3((head, _, tail) => <num>[head, ...tail]),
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
    final root = seq2(ref0(mid), ref0(top));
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
  group('wrap', () {
    test('invokes callback and preserves side-effect order', () {
      final seen = <ResolvableParser<dynamic>>[];
      Parser<String> leaf() => char('x');
      Parser<String> mid() => ref0(leaf);
      Parser<String> top() => ref0(mid);
      final root = seq2(ref0(mid), ref0(top));
      final resolved = resolve(
        root,
        wrap: <T>(source, target) {
          seen.add(source);
          return target.captureResultGeneric(
            <S>(p) => p.labeled('r${seen.length}'),
          ) as Parser<T>;
        },
      );
      check(seen).length.equals(3);
      check(resolved.children[0]).isA<LabelParser<String>>()
        ..has('label', (p) => p.label).equals('r2')
        ..has(
          'delegate',
          (p) => p.delegate,
        ).isA<LabelParser<String>>().has('label', (p) => p.label).equals('r1');
      check(resolved.children[1]).isA<LabelParser<String>>()
        ..has('label', (p) => p.label).equals('r3')
        ..has(
          'delegate',
          (p) => p.delegate,
        ).identicalTo(resolved.children[0] as Parser<String>);
      check(resolved).parse('xx').isSuccess.value.equals(('x', 'x'));
    });
    test('preserves recursive node identity without infinite wrapping', () {
      var calls = 0;
      Parser<dynamic> expr() =>
          [seq3(char('('), ref0(expr), char(')')), char('a')].toChoiceParser();
      final resolved = resolve(
        ref0(expr),
        wrap: <T>(source, target) {
          calls++;
          return target.captureResultGeneric(<S>(p) => p.labeled('expr'))
              as Parser<T>;
        },
      );
      check(calls).equals(1);
      check(resolved).isA<LabelParser<dynamic>>();
      final choice = resolved.children.single;
      final group = choice.children.first;
      check(group.children[1]).identicalTo(resolved);
      check(resolved).parse('((a))').isSuccess.isAtEnd;
    });
    test('still throws StateError on direct and indirect cycles', () {
      Parser<String> direct() => ref0(direct);
      check(
        () => resolve(
          direct(),
          wrap: <T>(source, target) =>
              target.captureResultGeneric(<S>(p) => p.labeled('x'))
                  as Parser<T>,
        ),
      ).throws<StateError>();
      check(() => resolve(direct(), labeled: true)).throws<StateError>();

      final a = undefined<String>();
      final b = undefined<String>();
      a.set(b);
      b.set(a);
      check(
        () => resolve(
          a,
          wrap: <T>(source, target) =>
              target.captureResultGeneric(<S>(p) => p.labeled('loop'))
                  as Parser<T>,
        ),
      ).throws<StateError>();
    });
    test('preserves generic types on typed sequences and covariant refs', () {
      Parser<String> strRule() => letter().plusString();
      Parser<int> intRule() => digit().plusString().map(int.parse);
      Parser<Object> objRule() => ref0(strRule);
      final root = seq3(ref0(strRule), ref0(intRule), ref0(objRule));
      var index = 0;
      final resolved = resolve(
        root,
        wrap: <T>(source, target) =>
            target.captureResultGeneric(<S>(p) => p.labeled('n${index++}'))
                as Parser<T>,
      );
      check(resolved)
          .parse('abc123def')
          .isSuccess
          .value
          .equals(('abc', 123, 'def'));
    });
    test('combines labeled: true and wrap', () {
      final observedLabels = <String?>[];
      final resolved = resolve(
        ref0(_topLevelSample),
        labeled: true,
        wrap: <T>(source, target) {
          observedLabels.add(target is LabeledParser<T> ? target.label : null);
          return target.captureResultGeneric(<S>(p) => p.labeled('outer'))
              as Parser<T>;
        },
      );
      check(resolved)
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('outer');
      check(observedLabels).length.equals(1);
      if (_labelOf(ref0(_topLevelSample)) != null) {
        check(observedLabels.single).equals('_topLevelSample');
      }
    });
    test('wraps SettableParser while labeled: true leaves it unlabeled', () {
      final placeholder = undefined<String>();
      placeholder.set(char('q'));
      check(resolve(placeholder, labeled: true)).isA<SingleCharacterParser>();

      final placeholder2 = undefined<String>();
      placeholder2.set(char('q'));
      check(
            resolve(
              placeholder2,
              wrap: <T>(source, target) =>
                  target.captureResultGeneric(<S>(p) => p.labeled('settable'))
                      as Parser<T>,
            ),
          )
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('settable');
    });
  });
  group('labeled', () {
    final supportsNames = _labelOf(ref0(_topLevelSample)) != null;
    final skipWithoutNames = supportsNames
        ? null
        : 'Function names are unavailable on this runtime';
    test('derives labels for top-level, public, private, and static rules', () {
      final grammar = _LabelGrammar();
      check(resolve(ref0(_topLevelSample), labeled: true))
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('_topLevelSample');
      check(resolve(ref0(grammar.publicRule), labeled: true))
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('publicRule');
      check(resolve(ref0(grammar._privateRule), labeled: true))
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('_privateRule');
      check(resolve(ref0(_LabelGrammar.staticRule), labeled: true))
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .endsWith('staticRule');
      check(resolve(ref2(grammar.paramRule, ',', 2), labeled: true))
          .isA<LabelParser<String>>()
          .has('label', (p) => p.label)
          .equals('paramRule(",", 2)');
    }, skip: skipWithoutNames);
    test('avoids duplicating matching definition-site label', () {
      final resolved = resolve(ref0(_selfLabeledRule), labeled: true);
      check(resolved).isA<LabelParser<String>>()
        ..has('label', (p) => p.label).equals('_selfLabeledRule')
        ..has('delegate', (p) => p.delegate).isA<SingleCharacterParser>();
    }, skip: skipWithoutNames);
    test('does not double-wrap matching label on definition body', () {
      final body = char('a').labeled('publicRule');
      final resolved = resolve(
        ref0(() => body),
        wrap: <T>(source, target) {
          if (target is LabeledParser<T> && target.label == 'publicRule') {
            return target;
          }
          return target.captureResultGeneric(<S>(p) => p.labeled('publicRule'))
              as Parser<T>;
        },
      );
      check(resolved).identicalTo(body);
    });
    test('formats reference arguments compactly and truncates long labels', () {
      check(
        _labelOf(ref4(_topLevelWithArgs, null, 42, true, 'a\n"b"\\c\td\re')),
      ).equals('_topLevelWithArgs(null, 42, true, "a\\n\\"b\\"\\\\c\\td\\re")');
      check(
        _labelOf(
          ref4(
            _topLevelWithArgs,
            char('a').labeled('lbl'),
            ref0(_topLevelSample),
            string('hello'),
            digit(),
          ),
        ),
      ).equals(
        '_topLevelWithArgs(lbl, _topLevelSample, "hello", digit expected)',
      );
      check(
        _labelOf(
          ref4(
            _topLevelWithArgs,
            digit().plus(),
            const _MultilineObject(),
            ref1(
              _topLevelWithArgs,
              ref1(
                _topLevelWithArgs,
                ref1(_topLevelWithArgs, ref0(_topLevelSample)),
              ),
            ),
            'another very long argument value',
          ),
        ),
      ).isNotNull().has('length', (s) => s.length).isLessOrEqual(64);
      check(
        _labelOf(
          ref1(
            _topLevelWithArgs,
            ref1(
              _topLevelWithArgs,
              ref1(_topLevelWithArgs, ref0(_topLevelSample)),
            ),
          ),
        ),
      ).isNotNull().contains('(ref)');
    }, skip: skipWithoutNames);
    test('returns null for non-ReferenceParser and anonymous closures', () {
      check(defaultReferenceLabel(undefined<String>())).isNull;
      check(_labelOf(ref0(() => char('a')))).isNull;
      check(resolve(ref0(() => char('a')), labeled: true))
          .isA<SingleCharacterParser>();
    });
  });
}
