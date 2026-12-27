// ignore_for_file: petitparser_tools/avoid_single_char_string, petitparser_tools/character_repeater, petitparser_tools/prefer_to_choice_parser

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

class PluggableOptimizerRule extends OptimizerRule {
  const new(this._run);

  final void Function<R>(
    OptimizerRule rule,
    Analyzer analyzer,
    Parser<R> parser,
    ReplaceParser<R> replace,
  )
  _run;

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) =>
      _run<R>(this, analyzer, parser, replace);
}

// ignore: deprecated_member_use_from_same_package
class _LegacyOptimizeRule extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is ChoiceParser<R> && parser.children.length == 2) {
      replace(parser, parser.children.first);
    }
  }
}

void main() {
  test('rules called on all parsers', () {
    final seen = <Parser>{};
    final input = char('a') | char('b');
    final rule = PluggableOptimizerRule(
      <R>(rule, analyzer, parser, replace) => seen.add(parser),
    );
    final result = optimize(
      input,
      rules: [rule],
      callback: (source, target) => fail('No callback expected'),
    );
    check(result).identicalTo(input);
    check(seen).deepEquals({input, input.children[0], input.children[1]});
  });
  test('root replacement performed', () {
    final input = 'input'.toParser(), output = 'output'.toParser();
    final rule = PluggableOptimizerRule(<R>(rule, analyzer, parser, replace) {
      if (parser == input) {
        replace(input as Parser<R>, output as Parser<R>);
      }
    });
    final result = optimize(
      input,
      rules: [rule],
      callback: (source, target) {
        check(source).equals(input);
        check(target).equals(output);
      },
    );
    check(result).identicalTo(output);
  });
  test('ignores cyclic and self-loop replacements cleanly', () {
    final a = char('a'), b = char('b');
    final parser = seq2(a, b);
    final cyclicRule = PluggableOptimizerRule(<R>(
      rule,
      analyzer,
      node,
      replace,
    ) {
      if (node == a) replace(node, b as Parser<R>);
      if (node == b) replace(node, a as Parser<R>);
      replace(node, node);
    });
    final result = optimize(parser, rules: [cyclicRule]);
    check(result).identicalTo(parser);
  });
  test('child replacement performed', () {
    final input = char('a') | char('b'), replacement = char('c');
    final rule = PluggableOptimizerRule(<R>(rule, analyzer, parser, replace) {
      if (parser is CharacterParser &&
          (parser as CharacterParser).message == '"b" expected') {
        replace(parser, replacement as Parser<R>);
      }
    });
    final result = optimize(
      input,
      rules: [rule],
      callback: (source, target) {
        check(source).equals(input.children[1]);
        check(target).equals(replacement);
      },
    );
    check(result).identicalTo(input);
    check(result.children[1]).identicalTo(replacement);
  });
  test('deprecated OptimizeRule typedef aliases OptimizerRule', () {
    // ignore: deprecated_member_use_from_same_package
    const defaults = <OptimizeRule>[...allOptimizerRules];
    check(defaults).length.equals(allOptimizerRules.length);

    // ignore: deprecated_member_use_from_same_package
    const OptimizeRule legacyRule = _LegacyOptimizeRule();
    check(legacyRule).isA<OptimizerRule>();
    // ignore: deprecated_member_use_from_same_package
    final rules = <OptimizeRule>[legacyRule];
    final choice = [char('a'), char('b')].toChoiceParser();
    check(optimize(choice, rules: rules)).identicalTo(choice.children.first);
  });
  group('rules', () {
    group('character repeater', () {
      const rules = [CharacterRepeaterOptimizerRule()];
      test('with predicate parser', () {
        final character = char('a');
        final parser = character.repeat(2, 3).flatten();
        final result = optimize(parser, rules: rules);
        check(result).isA<RepeatingCharacterParser>()
          ..has('min', (p) => p.min).equals(2)
          ..has('max', (p) => p.max).equals(3)
          ..has('message', (p) => p.message).equals('"a" expected');
      });
      test('with any parser', () {
        final character = any();
        final parser = character.repeat(3, 5).flatten();
        final result = optimize(parser, rules: rules);
        check(result).isA<RepeatingCharacterParser>()
          ..has('min', (p) => p.min).equals(3)
          ..has('max', (p) => p.max).equals(5)
          ..has('message', (p) => p.message).equals('input expected');
      });
      test('without optimization', () {
        final parser = char('a').plus().token();
        final result = optimize(parser, rules: rules);
        check(result).identicalTo(parser);
      });
      test('with custom message and min <= 1', () {
        final parser = char('a').plus().flatten(message: 'letters');
        final result = optimize(parser, rules: rules);
        check(result).isA<RepeatingCharacterParser>()
          ..has('min', (p) => p.min).equals(1)
          ..has('message', (p) => p.message).equals('letters');
        check(result).parse('').isFailure
          ..isAtStart
          ..message.equals('letters');
      });
      test('skips optimization with custom message and min > 1', () {
        final parser = char('a').repeat(2, 3).flatten(message: 'two a');
        final result = optimize(parser, rules: rules);
        check(result).identicalTo(parser);
        check(result).parse('a').isFailure
          ..isAtStart
          ..message.equals('two a');
      });
    });
    group('merge character choice', () {
      const rules = [MergeCharacterChoiceOptimizerRule()];
      test('merges adjacent character parsers', () {
        final parser = [letter(), char('_'), char('\$')].toChoiceParser();
        final result = optimize(parser, rules: rules);
        check(result).isA<SingleCharacterParser>();
        check(result).parse('a').isSuccess.value.equals('a');
        check(result).parse('_').isSuccess.value.equals('_');
        check(result).parse('\$').isSuccess.value.equals('\$');
        check(result).parse('1').isFailure;
      });
      test('preserves non-character gaps and failure message order', () {
        final parser = [
          char('a', message: 'a'),
          char('b', message: 'b'),
          string('cd'),
          char('e', message: 'e'),
          char('f', message: 'f'),
        ].toChoiceParser(failureJoiner: selectFirst);
        final result = optimize(parser, rules: rules);
        check(result)
            .isA<ChoiceParser<String>>()
            .has('children', (p) => p.children)
            .length
            .equals(3);
        check(result).parse('cd').isSuccess.value.equals('cd');
        check(result).parse('x').isFailure.message.equals('a');

        final lastMsg = [
          char('a', message: 'a'),
          char('b', message: 'b'),
        ].toChoiceParser();
        check(optimize(lastMsg, rules: rules))
            .parse('x')
            .isFailure
            .message
            .equals('b');
      });
      test('skips selectFarthestJoined and custom predicates', () {
        final joined = [
          char('a'),
          char('b'),
        ].toChoiceParser(failureJoiner: selectFarthestJoined);
        check(optimize(joined, rules: rules)).identicalTo(joined);

        final custom = [
          predicate(1, (_) => true, 'custom'),
          char('a'),
          char('b'),
          string('cd'),
        ].toChoiceParser();
        final result = optimize(custom, rules: rules);
        check(result)
            .isA<ChoiceParser<String>>()
            .has('children', (p) => p.children)
            .length
            .equals(3);
      });
    });
    group('merge string sequence', () {
      const rules = [MergeStringSequenceOptimizerRule()];
      test('merges char and string sequences under flatten with message', () {
        final parser = seq3(
          char('<'),
          string('foo'),
          char('>'),
        ).flatten(message: 'tag expected');
        final result = optimize(parser, rules: rules);
        check(result).isA<StringParser>()
          ..has('literal', (p) => p.literal).equals('<foo>')
          ..has('message', (p) => p.message).equals('tag expected');
        check(result).parse('<foo>').isSuccess.value.equals('<foo>');
        check(result).parse('<bar>').isFailure.message.equals('tag expected');
      });
      test('skips flatten without message, ignoreCase, or non-literals', () {
        final noMsg = seq2(char('a'), char('b')).flatten();
        check(optimize(noMsg, rules: rules)).identicalTo(noMsg);

        final ic = seq2(
          char('a'),
          string('b', ignoreCase: true),
        ).flatten(message: 'ab');
        check(optimize(ic, rules: rules)).identicalTo(ic);

        final nonLiteral = seq2(char('a'), digit()).flatten(message: 'a+digit');
        check(optimize(nonLiteral, rules: rules)).identicalTo(nonLiteral);
      });
    });
    group('nested choice', () {
      const rules = [FlattenChoiceOptimizerRule()];
      test('with issue', () {
        final parser = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(failureJoiner: selectFarthest),
          char('4'),
        ].toChoiceParser(failureJoiner: selectFarthest);
        final result = optimize(parser, rules: rules);
        check(result).isA<ChoiceParser<String>>()
          ..has('children', (p) => p.children).deepEquals([
            parser.children[0],
            parser.children[1].children[0],
            parser.children[1].children[1],
            parser.children[2],
          ])
          ..has('failureJoiner', (p) => p.failureJoiner).equals(selectFarthest);
      });
      test('without optimization (no nesting)', () {
        final parser = [char('1'), char('2'), char('3')].toChoiceParser();
        final result = optimize(
          parser,
          rules: rules,
          callback: (source, target) => fail('No replacement expected'),
        );
        check(result).identicalTo(parser);
      });
      test('without optimization (different joiner)', () {
        final parser = [
          char('1'),
          [char('2'), char('3')].toChoiceParser(failureJoiner: selectFarthest),
          char('4'),
        ].toChoiceParser();
        final result = optimize(
          parser,
          rules: rules,
          callback: (source, target) => fail('No replacement expected'),
        );
        check(result).identicalTo(parser);
      });
      test('three-level nested choices flatten completely', () {
        final parser = [
          char('1'),
          [
            [char('2'), char('3')].toChoiceParser(),
            char('4'),
          ].toChoiceParser(),
          char('5'),
        ].toChoiceParser();
        final result = optimize(parser, rules: rules);
        check(result)
            .isA<ChoiceParser<String>>()
            .has('children', (p) => p.children)
            .length
            .equals(5);
      });
    });
    group('prune choice', () {
      const rules = [PruneChoiceOptimizerRule()];
      test('removes duplicates and unreachable branches after nullable', () {
        final parser = [
          char('1'),
          char('1'),
          epsilon(),
          char('2'),
        ].toChoiceParser();
        final result = optimize(parser, rules: rules);
        check(result)
            .isA<ChoiceParser<void>>()
            .has('children', (p) => p.children)
            .length
            .equals(2);

        final single = [char('1'), char('1')].toChoiceParser();
        check(optimize(single, rules: rules))
            .isA<SingleCharacterParser>()
            .parse('1')
            .isSuccess;
      });
      test('keeps branches after a nullable branch that can fail', () {
        // A limited repeater is nullable, but fails when its limit does not
        // match, so the following branch is still reachable.
        final parser = char('a').starLazy(char('b')).or(char('c'));
        final result = optimize(parser, rules: rules);
        check(result).identicalTo(parser);
        check(result).parse('c').isSuccess;

        final where = char('a')
            .optional()
            .where((value) => value != null)
            .or(char('c'));
        check(optimize(where, rules: rules)).identicalTo(where);
      });
      test('keeps duplicates for selectFarthestJoined', () {
        final parser = [
          char('1'),
          char('1'),
        ].toChoiceParser(failureJoiner: selectFarthestJoined);
        check(optimize(parser, rules: rules)).identicalTo(parser);
      });
    });
    group('remove delegate', () {
      const rules = [RemoveDelegateOptimizerRule()];
      test('with single settable', () {
        final parser = char('a').settable();
        final result = optimize(parser, rules: rules);
        check<Parser>(result).identicalTo(parser.children[0]);
      });
      test('with single label', () {
        final parser = char('a').labeled('hello');
        final result = optimize(parser, rules: rules);
        check<Parser>(result).identicalTo(parser.children[0]);
      });
      test('preserveLabels keeps labels and still removes settables', () {
        const keepLabels = [RemoveDelegateOptimizerRule(preserveLabels: true)];
        final labeled = char('a').labeled('hello');
        check(optimize(labeled, rules: keepLabels)).identicalTo(labeled);

        final wrapped = labeled.settable();
        check(optimize(wrapped, rules: keepLabels)).identicalTo(labeled);

        final loop = undefined<Object?>();
        loop.set(loop);
        check(optimize(loop, rules: keepLabels)).identicalTo(loop);

        final a = undefined<Object?>();
        final b = undefined<Object?>();
        a.set(b);
        b.set(a);
        check(optimize(a, rules: keepLabels)).identicalTo(a);
      });
      test('with repeated settable', () {
        final parser = char('a').settable().settable();
        final result = optimize(parser, rules: rules);
        check<Parser>(result).identicalTo(parser.children[0]);
      });
      test('with loop', () {
        final parser = undefined<Object?>();
        parser.set(parser);
        final result = optimize(parser, rules: rules);
        check(result).identicalTo(parser);
      });
      test('chain emits one replacement per delegate without self-loops', () {
        final leaf = char('a');
        final p = leaf.settable().settable().settable();
        final replacements = <(Parser, Parser)>[];
        final result = optimize(
          p,
          rules: rules,
          callback: (source, target) => replacements.add((source, target)),
        );
        check(result).identicalTo(leaf);
        check(replacements).length.equals(3);

        final loop = undefined<Object?>();
        loop.set(loop);
        final loopResult = optimize(
          loop,
          rules: rules,
          callback: (source, target) => fail('No replacement for self-loop'),
        );
        check(loopResult).identicalTo(loop);
      });
    });
    group('remove duplicate', () {
      const rules = [RemoveDuplicateOptimizerRule()];
      test('with duplicate', () {
        final parser = seq2(digit(), digit());
        final result = optimize(parser, rules: rules);
        check(result.children.first).identicalTo(result.children.last);
      });
      test('without duplicate', () {
        final parser = seq2(digit(message: 'first'), digit(message: 'second'));
        final result = optimize(
          parser,
          rules: rules,
          callback: (source, target) => fail('No replacement expected'),
        );
        check(result.children.first)
            .not(.it()..identicalTo(result.children.last));
      });
    });
    group('remove unnecessary flatten', () {
      const rules = [RemoveUnnecessaryFlattenOptimizerRule()];
      test('unwraps redundant flatten and collapses nested flatten', () {
        final charFlat = char('a').flatten();
        check(optimize(charFlat, rules: rules)).isA<SingleCharacterParser>();

        final nested = char('a').star().flatten().flatten(message: 'as');
        final result = optimize(nested, rules: rules);
        check(result).isA<FlattenParser>()
          ..has('message', (p) => p.message).equals('as')
          ..has(
            'delegate',
            (p) => p.delegate,
          ).isA<PossessiveRepeatingParser<String>>();
      });
      test('keeps flatten with message on non-flatten delegate', () {
        final parser = char('a').plus().flatten(message: 'letters');
        check(optimize(parser, rules: rules)).identicalTo(parser);
      });
    });
    group('simplify combinators', () {
      const rules = [SimplifyCombinatorsOptimizerRule()];
      test('simplifies nullable optional, empty skip, and double trim', () {
        final opt = char('a').star().optional();
        check(optimize(opt, rules: rules))
            .isA<PossessiveRepeatingParser<String>>();

        final skipped = char('a').skip();
        check(optimize(skipped, rules: rules)).isA<SingleCharacterParser>();

        final trimmed = char('a').trim().trim();
        final result = optimize(trimmed, rules: rules);
        check(result)
            .isA<TrimmingParser<String>>()
            .has('delegate', (p) => p.delegate)
            .isA<SingleCharacterParser>();
      });
      test('keeps optional around a nullable parser that can fail', () {
        final parser = char('a').starGreedy(char('b')).optional();
        final result = optimize(parser, rules: rules);
        check(result).identicalTo(parser);
        check(result).parse('c').isSuccess;
      });
      test('keeps non-trivial optional, skip, and asymmetric trim', () {
        final opt = char('a').optional();
        check(optimize(opt, rules: rules)).identicalTo(opt);

        final skipped = char('a').skip(before: char('['));
        check(optimize(skipped, rules: rules)).identicalTo(skipped);

        final trimmed = char('a').trim(char(' ')).trim(char('\t'));
        check(optimize(trimmed, rules: rules)).identicalTo(trimmed);
      });
    });
    group('chained rules', () {
      test('FlattenChoice and RemoveDelegate', () {
        final inner = [string('2'), string('3')].toChoiceParser();
        final parser = [string('1'), inner].toChoiceParser().settable();
        final result = optimize(parser);
        check(result).isA<ChoiceParser<String>>();
        check(result.children).length.equals(3);
        check(result).parse('2').isSuccess
          ..isAtEnd
          ..value.equals('2');
      });
      test('RemoveDelegate and RemoveDuplicate', () {
        final a1 = digit().settable();
        final a2 = digit().settable();
        final parser = seq2(a1, a2);
        final result = optimize(parser);
        check(result.children.first).identicalTo(result.children.last);
        check(result.children.first).isA<CharacterParser>();
      });
      test('fixpoint composes multiple passes', () {
        final parser = [
          char('a').settable(),
          [char('b'), char('c')].toChoiceParser(),
        ].toChoiceParser().plus().flatten().flatten(message: 'abc');
        final result = optimize(parser);
        check(result).isA<RepeatingCharacterParser>()
          ..has('min', (p) => p.min).equals(1)
          ..has('message', (p) => p.message).equals('abc');
        check(result).parse('cba').isSuccess.value.equals('cba');
      });
      test('preserveLabels keeps labels while optimizing inner graphs', () {
        final innerA = [char('a'), char('b')].toChoiceParser().labeled('ab');
        final innerB = [char('c'), char('d')].toChoiceParser().labeled('cd');
        final root = seq3(
          innerA.settable(),
          innerB,
          [char('a'), char('b')].toChoiceParser().labeled('ab'),
        );
        final result = optimize(root, preserveLabels: true);
        check(result.children[0]).isA<LabelParser<String>>()
          ..has('label', (p) => p.label).equals('ab')
          ..has('delegate', (p) => p.delegate).isA<SingleCharacterParser>();
        check(result.children[1]).isA<LabelParser<String>>()
          ..has('label', (p) => p.label).equals('cd')
          ..has('delegate', (p) => p.delegate).isA<SingleCharacterParser>();
        check(result.children[2]).identicalTo(result.children[0]);

        final explicitRules = optimize(
          char('a').labeled('keep').settable(),
          rules: allOptimizerRules,
          preserveLabels: true,
        );
        check(explicitRules).isA<LabelParser<String>>()
          ..has('label', (p) => p.label).equals('keep')
          ..has('delegate', (p) => p.delegate).isA<SingleCharacterParser>();

        final rejected = optimize(
          char('a').labeled('keep'),
          rules: [
            PluggableOptimizerRule(<R>(rule, analyzer, parser, replace) {
              if (parser is LabelParser<R> && parser.label == 'keep') {
                replace(parser, parser.delegate);
                replace(parser, parser.delegate.labeled('other'));
              }
            }),
          ],
          preserveLabels: true,
        );
        check(rejected)
            .isA<LabelParser<String>>()
            .has('label', (p) => p.label)
            .equals('keep');

        final accepted = optimize(
          char('a').labeled('keep'),
          rules: [
            PluggableOptimizerRule(<R>(rule, analyzer, parser, replace) {
              if (parser is LabelParser<R> &&
                  parser.label == 'keep' &&
                  parser.delegate.accept('a')) {
                replace(parser, char('b').labeled('keep') as Parser<R>);
              }
            }),
          ],
          preserveLabels: true,
        );
        check(accepted).isA<LabelParser<String>>()
          ..has('label', (p) => p.label).equals('keep')
          ..parse('b').isSuccess.value.equals('b');
      });
    });
  });
}
