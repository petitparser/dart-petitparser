import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:petitparser/src/reflection/internal/linter_rules.dart'
    as linter_rules;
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
  group('rules', () {
    group('character repetition', () {
      const rules = [linter_rules.CharacterRepeater()];
      test('with character predicate parser', () {
        final parser = char('a').star().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Character repeater'),
        ]);
      });
      test('with any parser', () {
        final parser = any().plus().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Character repeater'),
        ]);
      });
      test('without issue', () {
        final parser = char('a').plus().token();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('consuming after end of input', () {
      const rules = [linter_rules.ConsumingAfterEndOfInput()];
      test('with issue', () {
        final end = endOfInput();
        final parser = seq2(end, char('a'));
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(end)
            ..type.equals(LinterType.warning)
            ..title.equals('Consuming after end of input'),
        ]);
      });
      test('without issue', () {
        check(linter(char('a').end(), rules: rules)).isEmpty;
        check(linter(seq2(endOfInput(), epsilon()), rules: rules)).isEmpty;
        check(linter(seq2(endOfInput(), endOfInput()), rules: rules)).isEmpty;
      });
    });
    group('duplicate parser', () {
      const rules = [linter_rules.DuplicateParser()];
      test('with issue', () {
        final parser = seq2(digit(), digit());
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser.children[0])
            ..type.equals(LinterType.info)
            ..title.equals('Duplicate parser'),
        ]);
      });
      test('without issue', () {
        final parser = seq2(digit(message: 'first'), digit(message: 'second'));
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('left recursion', () {
      const rules = [linter_rules.LeftRecursion()];
      test('with issue', () {
        final parser = createSelfReference();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser.children[0])
            ..type.equals(LinterType.error)
            ..title.equals('Left recursion'),
        ]);
      });
      test('without issue', () {
        final parser = digit();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('nested choice', () {
      const rules = [linter_rules.NestedChoice()];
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
            ..title.equals('Nested choice'),
        ]);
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
            ..title.equals('Nested choice'),
        ]);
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
    });
    group('nullable limit', () {
      const rules = [linter_rules.NullableLimit()];
      test('with issue', () {
        final parser = any().starLazy(char('a').optional());
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable limit'),
        ]);
      });
      test('without issue', () {
        final parser = any().starLazy(char('a'));
        check(linter(parser, rules: rules)).isEmpty;
      });
    });
    group('nullable lookahead', () {
      const rules = [linter_rules.NullableLookahead()];
      test('with issue (and)', () {
        final parser = char('a').optional().and();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable lookahead'),
        ]);
      });
      test('with issue (not)', () {
        final parser = epsilon().not();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Nullable lookahead'),
        ]);
      });
      test('without issue', () {
        check(linter(char('a').and(), rules: rules)).isEmpty;
        check(linter(char('a').not(), rules: rules)).isEmpty;
      });
    });
    group('nullable repeater', () {
      const rules = [linter_rules.NullableRepeater()];
      test('with issue', () {
        final parser = epsilon().star().optional();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser.children[0])
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater'),
        ]);
      });
      test('without issue', () {
        final parser = digit().star().optional();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
      test('trimming with nullable trimmer triggers issue', () {
        final leftParser = char('a').trim(epsilon(), char(' '));
        check(linter(leftParser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(leftParser)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater'),
        ]);
        final rightParser = char('a').trim(char(' '), epsilon());
        check(linter(rightParser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(rightParser)
            ..type.equals(LinterType.error)
            ..title.equals('Nullable repeater'),
        ]);
      });
    });
    group('overlapping choice', () {
      const rules = [linter_rules.OverlappingChoice()];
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
            ..title.equals('Overlapping choice'),
        ]);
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
    });
    group('repeated choice', () {
      const rules = [linter_rules.RepeatedChoice()];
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
            ..title.equals('Repeated choice'),
        ]);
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
      const rules = [linter_rules.ShadowedChoice()];
      test('string prefix', () {
        final parser = [char('<'), string('<=')].toChoiceParser();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Shadowed choice'),
        ]);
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
      const rules = [linter_rules.UnnecessaryFlatten()];
      test('with issue', () {
        final parser = any().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unnecessary flatten'),
        ]);
      });
      test('without issue', () {
        final parser = any().optional().flatten();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unnecessary resolvable', () {
      const rules = [linter_rules.UnnecessaryResolvable()];
      test('with issue', () {
        final parser = char('a').settable();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unnecessary resolvable'),
        ]);
      });
      test('without issue', () {
        final parser = char('a');
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unmerged character choice', () {
      const rules = [linter_rules.UnmergedCharacterChoice()];
      test('with issue', () {
        final parser = [letter(), char('_')].toChoiceParser();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unmerged character choice'),
        ]);
      });
      test('without issue', () {
        final separated = [letter(), string('__'), digit()].toChoiceParser();
        check(linter(separated, rules: rules)).isEmpty;
      });
    });
    group('unoptimized flatten', () {
      const rules = [linter_rules.UnoptimizedFlatten()];
      test('with issue', () {
        final parser = any().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unoptimized flatten'),
        ]);
      });
      test('without issue', () {
        final parser = any().flatten(message: 'anything really');
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unreachable choice', () {
      const rules = [linter_rules.UnreachableChoice()];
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
            ..title.equals('Unreachable choice'),
        ]);
      });
      test('without issue', () {
        final parser = [char('1'), char('2'), char('3')].toChoiceParser();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unreachable optional', () {
      const rules = [linter_rules.UnreachableOptional()];
      test('with issue', () {
        final parser = char('a').star().optional();
        check(linter(parser, rules: rules)).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.warning)
            ..title.equals('Unreachable optional'),
        ]);
      });
      test('without issue', () {
        check(linter(char('a').optional(), rules: rules)).isEmpty;
      });
    });
    group('unresolved settable', () {
      const rules = [linter_rules.UnresolvedSettable()];
      test('with issue', () {
        final parser = undefined<void>();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.error)
            ..title.equals('Unresolved settable'),
        ]);
      });
      test('without issue', () {
        final parser = digit().settable();
        final results = linter(parser, rules: rules);
        check(results).isEmpty;
      });
    });
    group('unused result', () {
      const rules = [linter_rules.UnusedResult()];
      test('with issue', () {
        final parser = digit().map(int.parse).star().flatten();
        final results = linter(parser, rules: rules);
        check(results).matchesInOrder([
          .it()
            ..parser.isDeepEqualTo(parser)
            ..type.equals(LinterType.info)
            ..title.equals('Unused result'),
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
    });
  });
  group('regressions', () {
    test('separatedBy and nullable repeater', () {
      const rules = [linter_rules.NullableRepeater()];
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
        linter(
          string('').star(),
          rules: const [linter_rules.NullableRepeater()],
        ),
      ).matchesInOrder([.it()..title.equals('Nullable repeater')]);
      check(
        linter(
          string('') | char('a'),
          rules: const [linter_rules.UnreachableChoice()],
        ),
      ).matchesInOrder([.it()..title.equals('Unreachable choice')]);
    });
  });
}
