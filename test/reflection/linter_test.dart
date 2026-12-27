// ignore_for_file: petitparser_tools/avoid_single_char_string, petitparser_tools/character_repeater, petitparser_tools/prefer_to_choice_parser, petitparser_tools/prefer_typed_sequence

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';
import 'fixtures.dart';

class PluggableLinterRule extends LinterRule {
  const new(super.type, super.title, this._run);

  final void Function(LinterRule rule, Analyzer, Parser, LinterCallback) _run;

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) =>
      _run(this, analyzer, parser, callback);
}

class _LabeledStringParser extends StringParser
    implements LabeledParser<String> {
  new(super.literal, super.message, this.label);

  @override
  final String label;
}

void main() {
  test('rules called on all parsers', () {
    final seen = <Parser>{};
    final input = char('a') | char('b');
    final rule = PluggableLinterRule(
      LinterType.error,
      'Fake Rule',
      (rule, analyzer, parser, callback) => seen.add(parser),
    );
    final results = linter(
      input,
      rules: [rule],
      callback: (issue) => fail('Unexpected callback'),
    );
    check(results).isEmpty;
    check(seen).deepEquals({input, input.children[0], input.children[1]});
  });
  test('issue triggered', () {
    final input = 'trigger'.toParser();
    final called = <LinterIssue>[];
    final rule = PluggableLinterRule(LinterType.error, 'Fake Rule', (
      rule,
      analyzer,
      parser,
      callback,
    ) {
      check(parser).identicalTo(input);
      callback(LinterIssue(rule, parser, 'Described'));
    });
    check(rule)
      ..type.equals(LinterType.error)
      ..title.equals('Fake Rule')
      ..stringRepresentation.isCustomToString(
        name: 'LinterRule',
        rest: ['(type: LinterType.error, title: Fake Rule)'],
      );
    final results = linter(input, rules: [rule], callback: called.add);
    check(results).matchesInOrder([
      .it()
        ..rule.equals(rule)
        ..type.equals(LinterType.error)
        ..title.equals('Fake Rule')
        ..parser.isDeepEqualTo(input)
        ..description.equals('Described')
        ..related.isEmpty
        ..indexes.isEmpty
        ..stringRepresentation.isCustomToString(
          name: 'LinterIssue',
          rest: [
            '(type: LinterType.error, title: Fake Rule',
            'description: Described)',
          ],
        ),
    ]);
    check(called).deepEquals(results);
  });
  test('reuses provided analyzer instance', () {
    final parser = seq2(digit(), digit());
    final analyzer = Analyzer(parser);
    final seen = <Analyzer>[];
    final rule = PluggableLinterRule(
      LinterType.warning,
      'Recorder',
      (rule, actualAnalyzer, node, callback) => seen.add(actualAnalyzer),
    );
    linter(parser, analyzer: analyzer, rules: [rule]);
    check(seen).isNotEmpty;
    for (final each in seen) {
      check(each).identicalTo(analyzer);
    }
    check(
      linter(
        parser,
        analyzer: analyzer,
        rules: const [DuplicateParserLinterRule(minSubtreeSize: 1)],
      ),
    ).length.equals(1);
  });
  test('asserts analyzer.root matches parser', () {
    final a = char('a');
    final b = char('b');
    final analyzer = Analyzer(b);
    check(() => linter(a, analyzer: analyzer)).throws<AssertionError>();
  }, skip: !hasAssertionsEnabled());
  test('issue with explicit related parsers and indexes', () {
    final child0 = char('a');
    final child1 = char('b');
    final choice = [child0, child1].toChoiceParser();
    const rule = RepeatedChoiceLinterRule();
    final issue = LinterIssue(
      rule,
      choice,
      'Custom description',
      related: [child0, child1],
      indexes: const [0, 1],
    );
    check(issue)
      ..rule.equals(rule)
      ..parser.identicalTo(choice)
      ..description.equals('Custom description')
      ..related.deepEquals([child0, child1])
      ..indexes.deepEquals([0, 1]);
  });
  test('default rules honor excludedTypes and excludedRules', () {
    final parser = [char('a'), char('a')].toChoiceParser();
    check(linter(parser))
        .matchesInOrder([.it()..title.equals('Repeated choice')]);
    check(linter(parser, excludedRules: const {'Repeated choice'})).isEmpty;
    final withInfo = linter(
      parser,
      excludedTypes: const {},
      excludedRules: const {'Repeated choice'},
    );
    check(withInfo)
        .matchesInOrder([.it()..title.equals('Unmerged character choice')]);
  });
  group('rules', () {
    group('character repetition', () {
      const rules = [CharacterRepeaterLinterRule()];
      test('with character predicate parser', () {
        final parser = char('a').star().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Character repeater')
            ..related.deepEquals([
              parser.children[0],
              parser.children[0].children[0],
            ])
            ..indexes.isEmpty,
        ]);
      });
      test('with any parser', () {
        final parser = any().plus().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Character repeater')
            ..related.deepEquals([
              parser.children[0],
              parser.children[0].children[0],
            ])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = char('a').plus().token();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('duplicate parser', () {
      const rules = [DuplicateParserLinterRule()];
      test('ignores leaf and small duplicates by default', () {
        check(linter(seq2(digit(), digit()), rules: rules)).isEmpty;
        check(
          linter(seq2(whitespace().star(), whitespace().star()), rules: rules),
        ).isEmpty;
        check(
          linter(
            seq2(seq2(char('a'), char('b')), seq2(char('a'), char('b'))),
            rules: rules,
          ),
        ).isEmpty;
      });
      test('reports duplicate subtrees meeting default threshold', () {
        final first = seq3(char('('), digit().plusString(), char(')'));
        final second = seq3(char('('), digit().plusString(), char(')'));
        final parser = seq2(first, second);
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(first)
            ..type.equals(LinterType.info)
            ..title.equals('Duplicate parser')
            ..related.matchesInOrder([.it()..identicalTo(second)])
            ..indexes.isEmpty,
        ]);
      });
      test('reports three duplicate subtrees and suppresses children', () {
        final first = seq3(char('['), word().plusString(), char(']'));
        final second = seq3(char('['), word().plusString(), char(']'));
        final third = seq3(char('['), word().plusString(), char(']'));
        final parser = seq3(first, second, third);
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(first)
            ..type.equals(LinterType.info)
            ..title.equals('Duplicate parser')
            ..related.matchesInOrder([
              .it()..identicalTo(second),
              .it()..identicalTo(third),
            ])
            ..indexes.isEmpty,
        ]);
      });
      test('respects LabeledParser boundaries when counting subtree size', () {
        final largeBody = seq4(
          char('('),
          letter().plusString(),
          char(':'),
          digit().plusString(),
        );
        final largeRule = largeBody.labeled('large');
        final wrapped = seq2(largeRule.optional(), largeRule.optional());
        check(linter(wrapped, rules: rules)).isEmpty;

        final copyA = seq3(
          char('<'),
          digit().plusString(),
          char('>'),
        ).labeled('tag');
        final copyB = seq3(
          char('<'),
          digit().plusString(),
          char('>'),
        ).labeled('tag');
        final results = linter(seq2(copyA, copyB), rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(copyA)
            ..related.matchesInOrder([.it()..identicalTo(copyB)]),
        ]);
      });
      test('does not suppress duplicates inside nested LabeledParser', () {
        final body1 = seq3(char('('), digit().plusString(), char(')'));
        final body2 = seq3(char('('), digit().plusString(), char(')'));
        final outer1 = seq4(
          char('['),
          char(','),
          body1.labeled('inner'),
          char(']'),
        );
        final outer2 = seq4(
          char('['),
          char(','),
          body2.labeled('inner'),
          char(']'),
        );
        final results = linter(seq2(outer1, outer2), rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(outer1)
            ..related.matchesInOrder([.it()..identicalTo(outer2)]),
          .it()
            ..parser.identicalTo(body1)
            ..related.matchesInOrder([.it()..identicalTo(body2)]),
        ]);
      });
      test('reports partially covered duplicate group with uncovered copy', () {
        Parser<dynamic> inner() =>
            seq3(char('('), digit().plusString(), char(')'));
        final inner1 = inner();
        final inner2 = inner();
        final inner3 = inner();
        final outer1 = seq2(char('{'), inner1);
        final outer2 = seq2(char('{'), inner2);
        final root = seq3(outer1, outer2, inner3);
        final results = linter(root, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(outer1)
            ..related.matchesInOrder([.it()..identicalTo(outer2)]),
          .it()
            ..parser.identicalTo(inner1)
            ..related.matchesInOrder([
              .it()..identicalTo(inner2),
              .it()..identicalTo(inner3),
            ]),
        ]);
      });
      test('ignores implicit SkipParser epsilons in subtree size', () {
        final before1 = char('a').skip(before: char(r'\'));
        final before2 = char('a').skip(before: char(r'\'));
        final beforePair = seq2(before1, before2);
        check(linter(beforePair, rules: rules)).isEmpty;
        check(
          linter(
            beforePair,
            rules: const [DuplicateParserLinterRule(minSubtreeSize: 3)],
          ),
        ).matchesInOrder([
          .it()
            ..parser.identicalTo(before1)
            ..related.matchesInOrder([.it()..identicalTo(before2)]),
        ]);

        final afterPair = seq2(
          char('a').skip(after: char(';')),
          char('a').skip(after: char(';')),
        );
        check(linter(afterPair, rules: rules)).isEmpty;

        final both1 = char('a').skip(before: char('('), after: char(')'));
        final both2 = char('a').skip(before: char('('), after: char(')'));
        check(linter(seq2(both1, both2), rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(both1)
            ..related.matchesInOrder([.it()..identicalTo(both2)]),
        ]);

        final nestedBefore1 = char('a')
            .skip(before: seq2(char('x'), char('y')));
        final nestedBefore2 = char('a')
            .skip(before: seq2(char('x'), char('y')));
        check(linter(seq2(nestedBefore1, nestedBefore2), rules: rules))
            .matchesInOrder([
              .it()
                ..parser.identicalTo(nestedBefore1)
                ..related.matchesInOrder([.it()..identicalTo(nestedBefore2)]),
            ]);

        final explicitEpsilon1 = char('a')
            .skip(before: char('('), after: epsilonWith<String>('x'));
        final explicitEpsilon2 = char('a')
            .skip(before: char('('), after: epsilonWith<String>('x'));
        check(
          linter(seq2(explicitEpsilon1, explicitEpsilon2), rules: rules),
        ).matchesInOrder([
          .it()
            ..parser.identicalTo(explicitEpsilon1)
            ..related.matchesInOrder([.it()..identicalTo(explicitEpsilon2)]),
        ]);

        const minOne = [DuplicateParserLinterRule(minSubtreeSize: 1)];
        final unrelated = seq2(
          char('a').skip(before: char('(')),
          char('b').skip(before: char('[')),
        );
        check(linter(unrelated, rules: minOne)).isEmpty;

        final withSingleExplicit = seq2(
          epsilon(),
          char('a').skip(before: char('(')),
        );
        check(linter(withSingleExplicit, rules: minOne)).isEmpty;

        final eps1 = epsilon();
        final eps2 = epsilon();
        final withTwoExplicit = seq3(
          char('a').skip(before: char('(')),
          eps1,
          eps2,
        );
        check(linter(withTwoExplicit, rules: minOne)).matchesInOrder([
          .it()
            ..parser.identicalTo(eps1)
            ..related.matchesInOrder([.it()..identicalTo(eps2)]),
        ]);
      });
      test('ignores ResolvableParser placeholders', () {
        const minOne = [DuplicateParserLinterRule(minSubtreeSize: 1)];
        final unresolvedPair = seq2(undefined<void>(), undefined<void>());
        check(linter(unresolvedPair, rules: rules)).isEmpty;
        check(linter(unresolvedPair, rules: minOne)).isEmpty;

        final mixedFailure = seq2(
          undefined<void>(),
          failure<void>(message: 'undefined parser'),
        );
        check(linter(mixedFailure, rules: minOne)).isEmpty;

        final smallSettablePair = seq2(
          seq2(char('a'), char('b')).settable(),
          seq2(char('a'), char('b')).settable(),
        );
        check(linter(smallSettablePair, rules: rules)).isEmpty;

        final body1 = seq3(char('('), digit().plusString(), char(')'));
        final body2 = seq3(char('('), digit().plusString(), char(')'));
        final largeSettablePair = seq2(body1.settable(), body2.settable());
        check(linter(largeSettablePair, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(body1)
            ..related.matchesInOrder([.it()..identicalTo(body2)]),
        ]);

        Parser<String> rule() => char('x');
        final refPair = seq2(ref0(rule), ref0(rule));
        check(linter(refPair, rules: minOne)).isEmpty;
      });
      test('handles cyclic duplicate subtrees and DAG size consistently', () {
        final rec1 = undefined<Object>();
        rec1.set(seq3(char('('), rec1.optional(), char(')')));
        final rec2 = undefined<Object>();
        rec2.set(seq3(char('('), rec2.optional(), char(')')));
        final results = linter(seq2(rec1, rec2), rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(rec1.delegate)
            ..related.matchesInOrder([.it()..identicalTo(rec2.delegate)]),
        ]);

        final shared = digit();
        final dag = seq3(shared, shared, char('x'));
        final tree = seq3(digit(), digit(), char('x'));
        check(linter(seq2(dag, tree), rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(dag)
            ..related.matchesInOrder([.it()..identicalTo(tree)]),
        ]);
      });
      test('with minSubtreeSize: 1 reports leaf duplicates', () {
        const minOne = [DuplicateParserLinterRule(minSubtreeSize: 1)];
        final parser = seq2(digit(), digit());
        final results = linter(parser, rules: minOne);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser.children[0])
            ..type.equals(LinterType.info)
            ..title.equals('Duplicate parser')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[1])])
            ..indexes.isEmpty,
        ]);

        final triple = seq3(digit(), digit(), digit());
        check(linter(triple, rules: minOne)).matchesInOrder([
          .it()
            ..parser.identicalTo(triple.children[0])
            ..related.matchesInOrder([
              .it()..identicalTo(triple.children[1]),
              .it()..identicalTo(triple.children[2]),
            ]),
        ]);
      });
      test('without issue', () {
        final parser = seq2(digit(message: 'first'), digit(message: 'second'));
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('validates minSubtreeSize assertion', () {
        check(() => DuplicateParserLinterRule(minSubtreeSize: 0))
            .throws<AssertionError>();
      }, skip: !hasAssertionsEnabled());
    });
    group('left recursion', () {
      const rules = [LeftRecursionLinterRule()];
      test('with issue', () {
        final parser = createSelfReference();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser.children[0])
            ..type.equals(LinterType.error)
            ..title.equals('Left recursion')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[0])])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = digit();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('nested choice', () {
      const rules = [NestedChoiceLinterRule()];
      test('with issue', () {
        final parser = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(),
          char('4'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Nested choice')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[1])])
            ..indexes.deepEquals([1]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('with issue at end', () {
        final parser = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Nested choice')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[1])])
            ..indexes.deepEquals([1]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('without issue', () {
        final parser = [
          char('1'),
          [char('2'), char('3')].toChoiceParser().flatten(),
          char('4'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('checks failureJoiner compatibility', () {
        final matching = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(failureJoiner: selectFarthest),
          char('4'),
        ].toChoiceParser(failureJoiner: selectFarthest);
        check(linter(matching, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(matching)
            ..related.matchesInOrder([.it()..identicalTo(matching.children[1])])
            ..indexes.deepEquals([1]),
        ]);

        final farthestInLast = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(failureJoiner: selectFarthest),
        ].toChoiceParser();
        check(linter(farthestInLast, rules: rules)).isEmpty;

        final firstInFarthest = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(failureJoiner: selectFirst),
        ].toChoiceParser(failureJoiner: selectFarthest);
        check(linter(firstInFarthest, rules: rules)).isEmpty;
      });
    });
    group('nullable limit', () {
      const rules = [NullableLimitLinterRule()];
      test('with issue', () {
        final parser = any().starLazy(char('a').optional());
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable limit')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[1])])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = any().starLazy(char('a'));
        check(linter(parser, rules: rules)).isEmpty;
      });
    });
    group('nullable lookahead', () {
      const rules = [NullableLookaheadLinterRule()];
      test('with issue (and)', () {
        final parser = char('a').optional().and();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable lookahead')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[0])])
            ..indexes.isEmpty,
        ]);
      });
      test('with issue (not)', () {
        final parser = epsilon().not();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable lookahead')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[0])])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        check(linter(char('a').and(), rules: rules)).isEmpty;
        check(linter(char('a').not(), rules: rules)).isEmpty;
      });
    });
    group('nullable repeater', () {
      const rules = [NullableRepeaterLinterRule()];
      test('with issue', () {
        final parser = epsilon().star().optional();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser.children[0])
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[0].children[0]),
            ])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = digit().star().optional();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('trimming with nullable trimmer triggers issue', () {
        final leftTrimmer = epsilon();
        final leftParser = char('a').trim(leftTrimmer, char(' '));
        check(linter(leftParser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(leftParser)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater')
            ..related.matchesInOrder([.it()..identicalTo(leftTrimmer)])
            ..indexes.isEmpty,
        ]);
        final rightTrimmer = epsilon();
        final rightParser = char('a').trim(char(' '), rightTrimmer);
        check(linter(rightParser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(rightParser)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater')
            ..related.matchesInOrder([.it()..identicalTo(rightTrimmer)])
            ..indexes.isEmpty,
        ]);
        final shared = epsilon();
        final sharedTrimmer = char('a').trim(shared);
        check(linter(sharedTrimmer, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(sharedTrimmer)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater')
            ..related.matchesInOrder([.it()..identicalTo(shared)])
            ..indexes.isEmpty,
        ]);
        final distinctLeft = epsilon();
        final distinctRight = epsilon();
        final distinctTrimmers = char('a').trim(distinctLeft, distinctRight);
        check(linter(distinctTrimmers, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(distinctTrimmers)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater')
            ..related.matchesInOrder([
              .it()..identicalTo(distinctLeft),
              .it()..identicalTo(distinctRight),
            ])
            ..indexes.isEmpty,
        ]);
      });
    });
    group('overlapping choice', () {
      const rules = [OverlappingChoiceLinterRule()];
      test('with issue', () {
        final parser = [
          char('1'),
          char('2') & char('a'),
          char('2') & char('b'),
          char('3'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Overlapping choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[1]),
              .it()..identicalTo(parser.children[2]),
            ])
            ..indexes.deepEquals([1, 2]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('without issue', () {
        final parser = [char('1'), char('2'), char('3')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('without issue (subset first-set)', () {
        final parser = [
          char('1'),
          [char('1'), char('2')].toChoiceParser(),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('reports inline seq2 and seq3 common prefixes', () {
        final first = seq2(char('a'), char('b'));
        final second = seq3(char('a'), char('c'), char('d'));
        final parser = [first, second].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser)
            ..related.matchesInOrder([
              .it()..identicalTo(first),
              .it()..identicalTo(second),
            ])
            ..indexes.deepEquals([0, 1]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('ignores labeled and non-sequence overlapping choices', () {
        final labeled = [
          seq2(char('a'), char('b')).labeled('r1'),
          seq2(char('a'), char('c')).labeled('r2'),
        ].toChoiceParser();
        check(linter(labeled, rules: rules)).isEmpty;

        Parser<dynamic> r1() => seq2(char('a'), char('b'));
        Parser<dynamic> r2() => seq2(char('a'), char('c'));
        final resolved = resolve(ref0(r1) | ref0(r2), labeled: true);
        if (resolved.children.first is LabeledParser) {
          check(linter(resolved, rules: rules)).isEmpty;
        }

        final nonSeq = [char('a').plus(), char('a').star()].toChoiceParser();
        check(linter(nonSeq, rules: rules)).isEmpty;
      });
      test('skips identical, shadowed, and unreachable sequences', () {
        final identical = [
          seq2(char('a'), char('b')),
          seq2(char('a'), char('b')),
        ].toChoiceParser();
        check(linter(identical, rules: rules)).isEmpty;

        final shadowed = [
          seq2(char('a'), char('b')),
          seq2(seq2(char('a'), char('b')), char('c')),
        ].toChoiceParser();
        check(linter(shadowed, rules: rules)).isEmpty;

        final unreachable = [
          seq2(char('a'), char('b')),
          epsilon(),
          seq2(char('a'), char('c')),
        ].toChoiceParser();
        check(linter(unreachable, rules: rules)).isEmpty;
      });
      test('still reports after a nullable branch that can fail', () {
        // The first branch is nullable, but it can fail when its limit
        // does not match, so the later branches remain reachable.
        final first = seq2(char('a'), char('b'));
        final second = seq2(char('a'), char('c'));
        final parser = [
          char('x').starLazy(char('y')),
          first,
          second,
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser)
            ..related.matchesInOrder([
              .it()..identicalTo(first),
              .it()..identicalTo(second),
            ])
            ..indexes.deepEquals([1, 2]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('reports three-way shared prefix once per later branch', () {
        final b0 = seq2(char('a'), char('1'));
        final b1 = seq2(char('a'), char('2'));
        final b2 = seq2(char('a'), char('3'));
        final parser = [b0, b1, b2].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser)
            ..related.matchesInOrder([
              .it()..identicalTo(b0),
              .it()..identicalTo(b1),
            ])
            ..indexes.deepEquals([0, 1]),
          .it()
            ..parser.identicalTo(parser)
            ..related.matchesInOrder([
              .it()..identicalTo(b0),
              .it()..identicalTo(b2),
            ])
            ..indexes.deepEquals([0, 2]),
        ]);
        for (final issue in results) {
          _checkChoiceIndexesInvariant(issue);
        }
      });
    });
    group('repeated choice', () {
      const rules = [RepeatedChoiceLinterRule()];
      test('with issue', () {
        final parser = [
          char('1'),
          char('2'),
          char('3'),
          char('2'),
          char('4'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Repeated choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[1]),
              .it()..identicalTo(parser.children[3]),
            ])
            ..indexes.deepEquals([1, 3]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('without issue', () {
        final parser = [
          char('1'),
          char('2'),
          char('3'),
          char('4'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('shadowed choice', () {
      const rules = [ShadowedChoiceLinterRule()];
      test('string prefix', () {
        final parser = [char('<'), string('<=')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Shadowed choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[0]),
              .it()..identicalTo(parser.children[1]),
            ])
            ..indexes.deepEquals([0, 1]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
        final multi = [string('if'), string('ifdef')].toChoiceParser();
        check(linter(multi, rules: rules)).length.equals(1);
      });
      test('case-insensitive string prefix', () {
        final parser = [
          string('if', ignoreCase: true),
          string('IFDEF'),
        ].toChoiceParser();
        check(linter(parser, rules: rules)).length.equals(1);
        final mixed = [
          string('a1', ignoreCase: true),
          string('A12'),
        ].toChoiceParser();
        check(linter(mixed, rules: rules)).length.equals(1);
        final charToIgnoreCase = [
          letter(),
          string('if', ignoreCase: true),
        ].toChoiceParser();
        check(linter(charToIgnoreCase, rules: rules)).length.equals(1);
        final charNonAlphaToIgnoreCase = [
          digit(),
          string('1a', ignoreCase: true),
        ].toChoiceParser();
        check(linter(charNonAlphaToIgnoreCase, rules: rules)).length.equals(1);
      });
      test('character subsumption', () {
        final parser = [any(), digit()].toChoiceParser();
        check(linter(parser, rules: rules)).length.equals(1);
        final wordDigit = [word(), digit()].toChoiceParser();
        check(linter(wordDigit, rules: rules)).length.equals(1);
      });
      test('sequence prefix', () {
        final parser = [char('a'), seq2(char('a'), char('b'))].toChoiceParser();
        check(linter(parser, rules: rules)).length.equals(1);
      });
      test('without issue', () {
        check(linter([string('<='), char('<')].toChoiceParser(), rules: rules))
            .isEmpty;
        check(
          linter(
            [string('ifdef'), string('if')].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            [string('if'), string('ifdef', ignoreCase: true)].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            [string('if', ignoreCase: true), string('a')].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            [string('ifdef', ignoreCase: true), string('if')].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            [string('if', ignoreCase: true), string('ix')].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            [predicate(1, (_) => true, 'custom'), char('a')].toChoiceParser(),
            rules: rules,
          ),
        ).isEmpty;
        // Nullable and identical choices are reported by dedicated rules.
        check(linter([epsilon(), char('a')].toChoiceParser(), rules: rules))
            .isEmpty;
        check(linter([char('a'), char('a')].toChoiceParser(), rules: rules))
            .isEmpty;
      });
    });
    group('unnecessary flatten', () {
      const rules = [UnnecessaryFlattenLinterRule()];
      test('with issue', () {
        final parser = any().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unnecessary flatten')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[0])])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = any().optional().flatten();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('respects LabeledParser boundaries', () {
        check(linter(char('a').labeled('ident').flatten(), rules: rules))
            .isEmpty;

        Parser<String> ident() => letter().plusString();
        final resolved = resolve(ref0(ident).flatten(), labeled: true);
        if (resolved.children.single is LabeledParser) {
          check(linter(resolved, rules: rules)).isEmpty;
        }

        final custom = _LabeledStringParser('ab', '"ab" expected', 'ab');
        check(linter(custom.flatten(), rules: rules)).isEmpty;
      });
    });
    group('unnecessary resolvable', () {
      const rules = [UnnecessaryResolvableLinterRule()];
      test('with issue', () {
        final parser = char('a').settable();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unnecessary resolvable')
            ..related.isEmpty
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = char('a');
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unmerged character choice', () {
      const rules = [UnmergedCharacterChoiceLinterRule()];
      test('with issue', () {
        final parser = [letter(), char('_')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unmerged character choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[0]),
              .it()..identicalTo(parser.children[1]),
            ])
            ..indexes.deepEquals([0, 1]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('with three-branch run', () {
        final parser = [letter(), digit(), char('_')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unmerged character choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[0]),
              .it()..identicalTo(parser.children[1]),
              .it()..identicalTo(parser.children[2]),
            ])
            ..indexes.deepEquals([0, 1, 2]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('without issue', () {
        final separated = [letter(), string('__'), digit()].toChoiceParser();
        check(linter(separated, rules: rules)).isEmpty;
      });
      test('checks mergeable failureJoiner', () {
        final first = [
          letter(),
          char('_'),
        ].toChoiceParser(failureJoiner: selectFirst);
        check(linter(first, rules: rules)).length.equals(1);

        final farthest = [
          letter(),
          char('_'),
        ].toChoiceParser(failureJoiner: selectFarthest);
        check(linter(farthest, rules: rules)).length.equals(1);

        final joined = [
          letter(),
          char('_'),
        ].toChoiceParser(failureJoiner: selectFarthestJoined);
        check(linter(joined, rules: rules)).isEmpty;

        Failure customJoiner(Failure a, Failure b) => a;
        final custom = [
          letter(),
          char('_'),
        ].toChoiceParser(failureJoiner: customJoiner);
        check(linter(custom, rules: rules)).isEmpty;
      });
    });
    group('unoptimized flatten', () {
      const rules = [UnoptimizedFlattenLinterRule()];
      test('with issue', () {
        final parser = any().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unoptimized flatten')
            ..related.isEmpty
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = any().flatten(message: 'anything really');
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unreachable choice', () {
      const rules = [UnreachableChoiceLinterRule()];
      test('with issue', () {
        final parser = [
          char('1'),
          char('2'),
          epsilon(),
          char('3'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unreachable choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[2]),
              .it()..identicalTo(parser.children[3]),
            ])
            ..indexes.deepEquals([2, 3]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('with multiple trailing unreachable branches', () {
        final parser = [
          char('1'),
          epsilon(),
          char('2'),
          char('3'),
        ].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.identicalTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unreachable choice')
            ..related.matchesInOrder([
              .it()..identicalTo(parser.children[1]),
              .it()..identicalTo(parser.children[2]),
              .it()..identicalTo(parser.children[3]),
            ])
            ..indexes.deepEquals([1, 2, 3]),
        ]);
        _checkChoiceIndexesInvariant(results.single);
      });
      test('without issue', () {
        final parser = [char('1'), char('2'), char('3')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unreachable choice with failable nullable branch', () {
      const rules = [UnreachableChoiceLinterRule()];
      test('without issue', () {
        final parser = char('a').starLazy(char('b')).or(char('c'));
        check(linter(parser, rules: rules)).isEmpty;
      });
    });
    group('unreachable optional', () {
      const rules = [UnreachableOptionalLinterRule()];
      test('with issue', () {
        final parser = char('a').star().optional();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unreachable optional')
            ..related.matchesInOrder([.it()..identicalTo(parser.children[0])])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        check(linter(char('a').optional(), rules: rules)).isEmpty;
      });
    });
    group('unreachable optional with failable nullable delegate', () {
      const rules = [UnreachableOptionalLinterRule()];
      test('without issue', () {
        final parser = char('a').starGreedy(char('b')).optional();
        check(linter(parser, rules: rules)).isEmpty;
      });
    });
    group('unresolved settable', () {
      const rules = [UnresolvedSettableLinterRule()];
      test('with issue', () {
        final parser = undefined<void>();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.error)
            ..title.equals('Unresolved settable')
            ..related.isEmpty
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = digit().settable();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unused result', () {
      const rules = [UnusedResultLinterRule()];
      test('with issue', () {
        final mapped = digit().map(int.parse);
        final parser = mapped.star().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unused result')
            ..related.matchesInOrder([.it()..identicalTo(mapped)])
            ..indexes.isEmpty,
        ]);
      });
      test('without issue', () {
        final parser = digit().star().flatten();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('recursive flatten ignores itself', () {
        final inner = undefined<dynamic>();
        final mapped = digit().map(int.parse);
        final wrapper = seq2(mapped, inner.optional()).flatten();
        inner.set(wrapper);
        final results = linter(wrapper, rules: rules);
        check(results).length.equals(1);
        check(results.single.description).contains('MapParser');

        final plainInner = undefined<dynamic>();
        final plain = seq2(char('a'), plainInner.optional()).flatten();
        plainInner.set(plain);
        check(linter(plain, rules: rules)).isEmpty;
      });
      test('trim, skip, not, and constant discarded subtrees', () {
        final trimmed = char('a').trim(char(' ').map((_) => 1));
        check(linter(trimmed, rules: rules)).length.equals(1);

        final trimmedDelegateMapped = char('a').map((v) => v).trim();
        check(linter(trimmedDelegateMapped, rules: rules)).isEmpty;

        final skipped = char('a').skip(before: char('[').token());
        check(linter(skipped, rules: rules)).length.equals(1);

        final negated = digit().map(int.parse).not();
        check(linter(negated, rules: rules)).length.equals(1);

        final constant = digit().map(int.parse).constant(42);
        check(linter(constant, rules: rules)).length.equals(1);
      });
      test('stops at where, side-effect map, callCC, and label boundaries', () {
        check(linter(digit().where((c) => c != '0').flatten(), rules: rules))
            .isEmpty;
        check(
          linter(
            digit().map(int.parse).where((n) => n > 0).flatten(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            digit()
                .map(int.parse)
                .map((n) => n, hasSideEffects: true)
                .flatten(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            digit().map(int.parse).callCC((c, ctx) => c(ctx)).flatten(),
            rules: rules,
          ),
        ).isEmpty;
        check(
          linter(
            char('a').skip(before: digit().map(int.parse).labeled('hidden')),
            rules: rules,
          ),
        ).isEmpty;

        Parser<int> hidden() => digit().map(int.parse);
        final resolved = resolve(
          char('a').skip(before: ref0(hidden)),
          labeled: true,
        );
        if (resolved.children.first is LabeledParser) {
          check(linter(resolved, rules: rules)).isEmpty;
        }
      });
      test('reports outermost discarded producers without cascading', () {
        final mapped = digit().map(int.parse);
        final tokenized = letter().token();
        final seq = seq2(mapped, tokenized).flatten();
        check(linter(seq, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(seq)
            ..related.matchesInOrder([
              .it()..identicalTo(mapped),
              .it()..identicalTo(tokenized),
            ]),
        ]);

        final casted = digit().map(int.parse).cast<num>();
        final outer = casted.flatten();
        check(linter(outer, rules: rules)).matchesInOrder([
          .it()
            ..parser.identicalTo(outer)
            ..related.matchesInOrder([.it()..identicalTo(casted)]),
        ]);
      });
    });
  });
  group('regressions', () {
    test('separatedBy and nullable repeater', () {
      const rules = [NullableRepeaterLinterRule()];
      // Both repeater and separator are nullable, this might cause an
      // infinite loop.
      check(linter(epsilon().starSeparated(epsilon()), rules: rules))
          .matchesInOrder([.it()..title.equals('Nullable repeater')]);
      // If either the repeater or the separator is non-nullable, everything
      // is fine.
      check(linter(epsilon().starSeparated(any()), rules: rules)).isEmpty;
      check(linter(any().starSeparated(epsilon()), rules: rules)).isEmpty;
    });
    test('empty string nullability in linter rules', () {
      check(
        linter(string('').star(), rules: const [NullableRepeaterLinterRule()]),
      ).matchesInOrder([.it()..title.equals('Nullable repeater')]);
      check(
        linter(
          string('') | char('a'),
          rules: const [UnreachableChoiceLinterRule()],
        ),
      ).matchesInOrder([.it()..title.equals('Unreachable choice')]);
    });
  });
}

void _checkChoiceIndexesInvariant(LinterIssue issue) {
  check(issue.indexes.length).equals(issue.related.length);
  for (var k = 0; k < issue.indexes.length; k++) {
    check(issue.parser.children[issue.indexes[k]])
        .identicalTo(issue.related[k]);
  }
}
