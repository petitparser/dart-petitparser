import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';
import 'fixtures.dart';

class _EqualTagParser extends Parser<String> {
  new(this.tag);

  final String tag;

  @override
  Result<String> parseOn(Context context) => context.failure(tag);

  @override
  _EqualTagParser copy() => _EqualTagParser(tag);

  @override
  bool hasEqualProperties(_EqualTagParser other) =>
      super.hasEqualProperties(other) && tag == other.tag;
}

class _CustomDelegateParser extends DelegateParser<String, String> {
  new(super.delegate);

  @override
  Result<String> parseOn(Context context) => delegate.parseOn(context);

  @override
  _CustomDelegateParser copy() => _CustomDelegateParser(delegate);
}

void main() {
  test('root', () {
    final parser = char('a').plus();
    final analyzer = Analyzer(parser);
    check(analyzer.root).equals(parser);
  });
  test('parsers', () {
    final parser = char('a').plus();
    final analyzer = Analyzer(parser);
    check(analyzer.parsers).deepEquals({parser, parser.children.first});
  });
  group('allChildren', () {
    test('single', () {
      final inner = char('a');
      final parser = inner.plus();
      final analyzer = Analyzer(parser);
      check(analyzer.allChildren(parser)).deepEquals({inner});
      check(analyzer.allChildren(inner)).isEmpty;
    });
    test('multiple', () {
      final inner1 = char('a');
      final inner2 = char('b');
      final parser = seq2(inner1, inner2);
      final analyzer = Analyzer(parser);
      check(analyzer.allChildren(parser)).deepEquals({inner1, inner2});
      check(analyzer.allChildren(inner1)).isEmpty;
      check(analyzer.allChildren(inner2)).isEmpty;
    });
    test('repeated', () {
      final inner1 = char('a');
      final inner2 = char('b');
      final parser = [inner1, inner2, inner2].toChoiceParser();
      final analyzer = Analyzer(parser);
      check(analyzer.allChildren(parser)).deepEquals({inner1, inner2});
      check(analyzer.allChildren(inner1)).isEmpty;
      check(analyzer.allChildren(inner2)).isEmpty;
    });
    test('recursive', () {
      final inner1 = char('a');
      final inner2 = undefined<String>();
      final parser = [inner1, inner2].toChoiceParser();
      inner2.set(parser);
      final analyzer = Analyzer(parser);
      check(analyzer.allChildren(parser)).deepEquals({inner1, inner2, parser});
      check(analyzer.allChildren(inner1)).isEmpty;
      check(analyzer.allChildren(inner2)).deepEquals({inner1, inner2, parser});
    });
    test('übersetzerbau grammar', () {
      final parsers = createUebersetzerbau();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.allChildren(parsers[#S]!)).deepEquals({
        parsers[#A],
        parsers[#B],
        parsers[#a],
        parsers[#b],
        parsers[#c],
        parsers[#d],
        parsers[#e],
      });
      check(analyzer.allChildren(parsers[#A]!))
          .deepEquals({parsers[#B], parsers[#a], parsers[#b], parsers[#e]});
      check(analyzer.allChildren(parsers[#B]!))
          .deepEquals({parsers[#b], parsers[#e]});
      check(analyzer.allChildren(parsers[#a]!)).isEmpty;
      check(analyzer.allChildren(parsers[#b]!)).isEmpty;
      check(analyzer.allChildren(parsers[#c]!)).isEmpty;
      check(analyzer.allChildren(parsers[#d]!)).isEmpty;
      check(analyzer.allChildren(parsers[#e]!)).isEmpty;
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.allChildren(parsers[#S]!)).deepEquals(analyzer.parsers);
      check(analyzer.allChildren(parsers[#P]!)).deepEquals(analyzer.parsers);
      check(analyzer.allChildren(parsers[#p]!))
          .deepEquals({parsers[#p]!.children.first});
      check(analyzer.allChildren(parsers[#+]!))
          .deepEquals({parsers[#+]!.children.first});
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      check(analyzer.allChildren(parser)).deepEquals({parser});
    });
  });
  group('findPath', () {
    test('simple', () {
      final parser = char('a');
      final analyzer = Analyzer(parser);
      final path = analyzer.findPathTo(parser, parser)!;
      check(path.source).equals(parser);
      check(path.target).equals(parser);
      check(path.parsers).deepEquals([parser]);
      check(path.indexes).isEmpty;
      final paths = analyzer.findAllPathsTo(parser, parser).toList();
      check(paths).length.equals(1);
      check(paths[0].parsers).deepEquals([parser]);
      check(paths[0].indexes).isEmpty;
    });
    test('choice', () {
      final terminal = char('a');
      final parser = [terminal, terminal].toChoiceParser();
      final analyzer = Analyzer(parser);
      final path = analyzer.findPathTo(parser, terminal)!;
      check(path.source).equals(parser);
      check(path.target).equals(terminal);
      check(path.parsers).deepEquals([parser, terminal]);
      check(path.indexes).deepEquals([0]);
      final paths = analyzer.findAllPathsTo(parser, terminal).toList();
      check(paths).length.equals(2);
      check(paths[0].parsers).deepEquals([parser, terminal]);
      check(paths[0].indexes).deepEquals([0]);
      check(paths[1].parsers).deepEquals([parser, terminal]);
      check(paths[1].indexes).deepEquals([1]);
    });
    test('length', () {
      final terminal = char('a');
      final repeated = terminal.star();
      final parser = [repeated, terminal].toChoiceParser();
      final analyzer = Analyzer(parser);
      final path = analyzer.findPathTo(parser, terminal)!;
      check(path.source).equals(parser);
      check(path.target).equals(terminal);
      check(path.parsers).deepEquals([parser, terminal]);
      check(path.indexes).deepEquals([1]);
      final paths = analyzer.findAllPathsTo(parser, terminal).toList();
      check(paths).length.equals(2);
      check(paths[0].parsers).deepEquals([parser, repeated, terminal]);
      check(paths[0].indexes).deepEquals([0, 0]);
      check(paths[1].parsers).deepEquals([parser, terminal]);
      check(paths[1].indexes).deepEquals([1]);
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.findAllPaths(analyzer.root, (target) => false)).isEmpty;
    });
    test('findAllPaths supports partial and repeated iteration', () {
      final terminal = char('a');
      final parser = [terminal.star(), terminal].toChoiceParser();
      final analyzer = Analyzer(parser);
      final paths = analyzer.findAllPathsTo(parser, terminal);
      check(paths.first.indexes).deepEquals([0, 0]);
      check(paths).length.equals(2);
      check(paths.map((p) => p.indexes)).deepEquals([
        [0, 0],
        [1],
      ]);
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      check(analyzer.findAllPaths(analyzer.root, (target) => false)).isEmpty;
    });
    test('deep diamond DAG', () {
      var node = char('x');
      for (var i = 0; i < 25; i++) {
        node = [node, node].toChoiceParser();
      }
      final target = node.children.first;
      var leaf = node as Parser<dynamic>;
      while (leaf.children.isNotEmpty) {
        leaf = leaf.children.first;
      }
      final analyzer = Analyzer(node);
      final path = analyzer.findPathTo(node, leaf)!;
      check(path.length).equals(26);
      check(path.target).equals(leaf);
      check(analyzer.findPath(node, (p) => p.target == target)!.target)
          .equals(target);
    });
    test('ParserPath validates indexes assertion', () {
      final a = char('a');
      final b = char('b');
      final parent = [a, b].toChoiceParser();
      check(() => ParserPath([parent, a], [1])).throws<AssertionError>();
    }, skip: !hasAssertionsEnabled());
  });
  group('isAlwaysSuccessful', () {
    bool alwaysSuccessful(Parser parser) =>
        Analyzer(parser).isAlwaysSuccessful(parser);
    test('optional, star, and epsilon always succeed', () {
      check(alwaysSuccessful(char('a').optional())).isTrue;
      check(alwaysSuccessful(char('a').star())).isTrue;
      check(alwaysSuccessful(char('a').starSeparated(char(',')))).isTrue;
      check(alwaysSuccessful(epsilon())).isTrue;
      check(alwaysSuccessful(position())).isTrue;
      check(alwaysSuccessful(string(''))).isTrue;
    });
    test('limited repeaters can fail when the limit does not match', () {
      check(alwaysSuccessful(char('a').starLazy(char('b')))).isFalse;
      check(alwaysSuccessful(char('a').starGreedy(char('b')))).isFalse;
      check(alwaysSuccessful(char('a').plusLazy(char('b')))).isFalse;
    });
    test('where can fail even with an always-successful delegate', () {
      final parser = char('a').optional().where((value) => value != null);
      check(alwaysSuccessful(parser)).isFalse;
    });
    test('limited repeaters with min > 0 need delegate and limit', () {
      // The delegate always succeeds, but the limit can fail.
      check(alwaysSuccessful(char('a').optional().plusLazy(char('b')))).isFalse;
      check(alwaysSuccessful(char('a').optional().plusLazy(epsilon()))).isTrue;
      // The limit always succeeds, but the delegate can fail.
      check(alwaysSuccessful(char('a').plusLazy(epsilon()))).isFalse;
      check(alwaysSuccessful(char('a').optional().repeatLazy(char('b'), 2, 3)))
          .isFalse;
    });
    test('separated repeaters with min >= 2 need the separator', () {
      check(
        alwaysSuccessful(char('a').optional().repeatSeparated(char(','), 2, 3)),
      ).isFalse;
      check(
        alwaysSuccessful(char('a').optional().repeatSeparated(epsilon(), 2, 3)),
      ).isTrue;
      // With min == 1 the separator is never required.
      check(
        alwaysSuccessful(char('a').optional().repeatSeparated(char(','), 1, 3)),
      ).isTrue;
      check(alwaysSuccessful(char('a').repeatSeparated(epsilon(), 2, 3)))
          .isFalse;
    });
    test(
      'custom delegate parsers are conservatively not always successful',
      () {
        check(alwaysSuccessful(_CustomDelegateParser(epsilonWith('a'))))
            .isFalse;
        // Known transparent delegates still propagate their delegate.
        check(alwaysSuccessful(char('a').star().map((value) => value))).isTrue;
        check(alwaysSuccessful(char('a').star().constant(42))).isTrue;
        check(alwaysSuccessful(char('a').star().token())).isTrue;
        check(alwaysSuccessful(char('a').star().and())).isTrue;
      },
    );
    test('choice and sequence combine their children', () {
      check(alwaysSuccessful(char('a').or(epsilon()))).isTrue;
      check(alwaysSuccessful(char('a').or(char('b')))).isFalse;
      check(alwaysSuccessful(char('a').optional().seq(char('b').optional())))
          .isTrue;
      check(alwaysSuccessful(char('a').optional().seq(char('b')))).isFalse;
      check(alwaysSuccessful(char('a').star().labeled('x'))).isTrue;
      check(alwaysSuccessful(char('a').star().trim())).isTrue;
    });
    test('recursive grammars reach a fixpoint', () {
      final parser = undefined<dynamic>();
      parser.set(char('a').seq(parser).or(epsilonWith(<dynamic>[])));
      check(alwaysSuccessful(parser)).isTrue;
    });
  });
  group('isNullable', () {
    test('plus', () {
      final parser = char('a').plus();
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('star', () {
      final parser = char('a').star();
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isTrue;
    });
    test('optional', () {
      final parser = char('a').optional();
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isTrue;
    });
    test('choice', () {
      final parser = char('a').or(char('b'));
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('epsilon choice', () {
      final parser = char('a').or(epsilon());
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isTrue;
    });
    test('sequence', () {
      final parser = char('a').seq(char('b'));
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('epsilon sequence', () {
      final parser = epsilon().seq(char('a'));
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('optional sequence', () {
      final parser = char('a').optional().seq(char('b'));
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('übersetzerbau grammar', () {
      final parsers = createUebersetzerbau();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.isNullable(parsers[#S]!)).isFalse;
      check(analyzer.isNullable(parsers[#A]!)).isTrue;
      check(analyzer.isNullable(parsers[#B]!)).isTrue;
      check(analyzer.isNullable(parsers[#a]!)).isFalse;
      check(analyzer.isNullable(parsers[#b]!)).isFalse;
      check(analyzer.isNullable(parsers[#c]!)).isFalse;
      check(analyzer.isNullable(parsers[#d]!)).isFalse;
      check(analyzer.isNullable(parsers[#e]!)).isTrue;
    });
    test('dragon grammar', () {
      final parsers = createDragon();
      final analyzer = Analyzer(parsers[#E]!);
      check(analyzer.isNullable(parsers[#E]!)).isFalse;
      check(analyzer.isNullable(parsers[#Ep]!)).isTrue;
      check(analyzer.isNullable(parsers[#T]!)).isFalse;
      check(analyzer.isNullable(parsers[#Tp]!)).isTrue;
      check(analyzer.isNullable(parsers[#F]!)).isFalse;
    });
    test('ambiguous grammar', () {
      final parsers = createAmbiguous();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.isNullable(parsers[#S]!)).isFalse;
      check(analyzer.isNullable(parsers[#A]!)).isFalse;
      check(analyzer.isNullable(parsers[#B]!)).isFalse;
      check(analyzer.isNullable(parsers[#a]!)).isFalse;
      check(analyzer.isNullable(parsers[#b]!)).isFalse;
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.isNullable(parsers[#S]!)).isFalse;
      check(analyzer.isNullable(parsers[#P]!)).isFalse;
      check(analyzer.isNullable(parsers[#p]!)).isFalse;
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isFalse;
    });
    test('empty string', () {
      final parser = string('');
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isTrue;
    });
    test('trimming', () {
      final nonNullable = char('a').trim(char(' '), char('!'));
      final nullable = char('a').optional().trim(char(' '), char('!'));
      check(Analyzer(nonNullable).isNullable(nonNullable)).isFalse;
      check(Analyzer(nullable).isNullable(nullable)).isTrue;
    });
    test('limited repeating', () {
      final plusNullableLimit = char('a').plusLazy(epsilon());
      final plusNullableDelegate = char('a').optional().plusLazy(char('b'));
      final starLimited = char('a').starLazy(char('b'));
      check(Analyzer(plusNullableLimit).isNullable(plusNullableLimit)).isFalse;
      check(Analyzer(plusNullableDelegate).isNullable(plusNullableDelegate))
          .isTrue;
      check(Analyzer(starLimited).isNullable(starLimited)).isTrue;
    });
  });
  group('first-set', () {
    test('plus', () {
      final parser = char('a').plus();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a']);
    });
    test('star', () {
      final parser = char('a').star();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a', '']);
    });
    test('optional', () {
      final parser = char('a').optional();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a', '']);
    });
    test('choice', () {
      final parser = char('a').or(char('b'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a', 'b']);
    });
    test('epsilon choice', () {
      final parser = char('a').or(epsilon());
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a', '']);
    });
    test('sequence', () {
      final parser = char('a').seq(char('b'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a']);
    });
    test('epsilon sequence', () {
      final parser = epsilon().seq(char('a'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a']);
    });
    test('optional sequence', () {
      final parser = char('a').optional().seq(char('b'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['a', 'b']);
    });
    test('übersetzerbau grammar', () {
      final parsers = createUebersetzerbau();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.firstSet(parsers[#S]!), ['a', 'b', 'c']);
      expectTerminals(analyzer.firstSet(parsers[#A]!), ['a', 'b', '']);
      expectTerminals(analyzer.firstSet(parsers[#B]!), ['b', '']);
      expectTerminals(analyzer.firstSet(parsers[#a]!), ['a']);
      expectTerminals(analyzer.firstSet(parsers[#b]!), ['b']);
      expectTerminals(analyzer.firstSet(parsers[#c]!), ['c']);
      expectTerminals(analyzer.firstSet(parsers[#d]!), ['d']);
      expectTerminals(analyzer.firstSet(parsers[#e]!), ['']);
    });
    test('dragon grammar', () {
      final parsers = createDragon();
      final analyzer = Analyzer(parsers[#E]!);
      expectTerminals(analyzer.firstSet(parsers[#E]!), ['(', 'i']);
      expectTerminals(analyzer.firstSet(parsers[#Ep]!), ['+', '']);
      expectTerminals(analyzer.firstSet(parsers[#T]!), ['(', 'i']);
      expectTerminals(analyzer.firstSet(parsers[#Tp]!), ['*', '']);
      expectTerminals(analyzer.firstSet(parsers[#F]!), ['(', 'i']);
    });
    test('ambiguous grammar', () {
      final parsers = createAmbiguous();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.firstSet(parsers[#S]!), ['a', 'b']);
      expectTerminals(analyzer.firstSet(parsers[#A]!), ['a', 'b']);
      expectTerminals(analyzer.firstSet(parsers[#B]!), ['a']);
      expectTerminals(analyzer.firstSet(parsers[#a]!), ['a']);
      expectTerminals(analyzer.firstSet(parsers[#b]!), ['b']);
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.firstSet(parsers[#S]!), ['p']);
      expectTerminals(analyzer.firstSet(parsers[#P]!), ['p']);
      expectTerminals(analyzer.firstSet(parsers[#p]!), ['p']);
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), []);
    });
    test('empty string', () {
      final parser = string('');
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), ['']);
    });
    test('trimming (non-nullable delegate)', () {
      final parser = char('a').trim(char(' '), char('!'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), [' ', 'a']);
    });
    test('trimming (nullable delegate)', () {
      final parser = char('a').optional().trim(char(' '), char('!'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.firstSet(parser), [' ', 'a', '!', '']);
    });
    test('limited repeating', () {
      final plus = char('a').plusLazy(epsilon());
      expectTerminals(Analyzer(plus).firstSet(plus), ['a']);
      final star = char('a').starLazy(char('b'));
      expectTerminals(Analyzer(star).firstSet(star), ['a', 'b', '']);
    });
  });
  group('follow-set', () {
    test('plus', () {
      final parser = char('a').plus();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['a', '']);
    });
    test('star', () {
      final parser = char('a').star();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['a', '']);
    });
    test('optional', () {
      final parser = char('a').optional();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['']);
    });
    test('choice', () {
      final parser = char('a').or(char('b'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['']);
      expectTerminals(analyzer.followSet(parser.children[1]), ['']);
    });
    test('epsilon choice', () {
      final parser = char('a').or(epsilon());
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['']);
      expectTerminals(analyzer.followSet(parser.children[1]), ['']);
    });
    test('sequence', () {
      final parser = char('a').seq(char('b'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['b']);
      expectTerminals(analyzer.followSet(parser.children[1]), ['']);
    });
    test('epsilon sequence', () {
      final parser = epsilon().seq(char('a'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['a']);
      expectTerminals(analyzer.followSet(parser.children[1]), ['']);
    });
    test('optional sequence', () {
      final parser = char('a').seq(char('b').optional());
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
      expectTerminals(analyzer.followSet(parser.children[0]), ['b', '']);
      expectTerminals(analyzer.followSet(parser.children[1]), ['']);
    });
    test('übersetzerbau grammar', () {
      final parsers = createUebersetzerbau();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.followSet(parsers[#S]!), ['']);
      expectTerminals(analyzer.followSet(parsers[#A]!), ['b', 'c']);
      expectTerminals(analyzer.followSet(parsers[#B]!), ['b', 'c']);
      expectTerminals(analyzer.followSet(parsers[#a]!), ['b', 'c']);
      expectTerminals(analyzer.followSet(parsers[#b]!), ['b', 'c']);
      expectTerminals(analyzer.followSet(parsers[#c]!), ['d']);
      expectTerminals(analyzer.followSet(parsers[#d]!), ['']);
      expectTerminals(analyzer.followSet(parsers[#e]!), ['b', 'c']);
    });
    test('dragon grammar', () {
      final parsers = createDragon();
      final analyzer = Analyzer(parsers[#E]!);
      expectTerminals(analyzer.followSet(parsers[#E]!), [')', '']);
      expectTerminals(analyzer.followSet(parsers[#Ep]!), [')', '']);
      expectTerminals(analyzer.followSet(parsers[#T]!), [')', '+', '']);
      expectTerminals(analyzer.followSet(parsers[#Tp]!), [')', '+', '']);
      expectTerminals(analyzer.followSet(parsers[#F]!), [')', '+', '*', '']);
    });
    test('ambiguous grammar', () {
      final parsers = createAmbiguous();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.followSet(parsers[#S]!), ['a', '']);
      expectTerminals(analyzer.followSet(parsers[#A]!), ['a', 'b', '']);
      expectTerminals(analyzer.followSet(parsers[#B]!), ['a', 'b', '']);
      expectTerminals(analyzer.followSet(parsers[#a]!), ['a', 'b', '']);
      expectTerminals(analyzer.followSet(parsers[#b]!), ['a', 'b', '']);
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      expectTerminals(analyzer.followSet(parsers[#S]!), ['+', '']);
      expectTerminals(analyzer.followSet(parsers[#P]!), ['+', '']);
      expectTerminals(analyzer.followSet(parsers[#p]!), ['+', '']);
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(parser), ['']);
    });
    test('trimming (non-nullable delegate)', () {
      final left = char(' ');
      final delegate = char('a');
      final right = char('!');
      final parser = seq2(delegate.trim(left, right), char('z'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(left), [' ', 'a']);
      expectTerminals(analyzer.followSet(delegate), ['!', 'z']);
      expectTerminals(analyzer.followSet(right), ['!', 'z']);
    });
    test('trimming (nullable delegate)', () {
      final left = char(' ');
      final delegate = char('a').optional();
      final right = char('!');
      final parser = seq2(delegate.trim(left, right), char('z'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(left), [' ', 'a', '!', 'z']);
      expectTerminals(analyzer.followSet(delegate), ['!', 'z']);
      expectTerminals(analyzer.followSet(right), ['!', 'z']);
    });
    test('separated repeating', () {
      final element = char('a');
      final separator = char(',');
      final parser = seq2(element.plusSeparated(separator), char('z'));
      final analyzer = Analyzer(parser);
      expectTerminals(analyzer.followSet(element), [',', 'z']);
      expectTerminals(analyzer.followSet(separator), ['a']);
    });
    test('separated repeating (nullable element)', () {
      final element = epsilon();
      final separator = char(',');
      final parser = element.plusSeparated(separator);
      final analyzer = Analyzer(parser);
      check(analyzer.isNullable(parser)).isTrue;
      expectTerminals(analyzer.firstSet(parser), [',', '']);
      expectTerminals(analyzer.followSet(separator), [',', '']);
    });
  });
  group('cycle-set', () {
    test('übersetzerbau grammar', () {
      final parsers = createUebersetzerbau();
      final analyzer = Analyzer(parsers[#S]!);
      for (final parser in parsers.values) {
        check(analyzer.cycleSet(parser)).isEmpty;
      }
    });
    test('dragon grammar', () {
      final parsers = createDragon();
      final analyzer = Analyzer(parsers[#E]!);
      for (final parser in parsers.values) {
        check(analyzer.cycleSet(parser)).isEmpty;
      }
    });
    test('ambiguous grammar', () {
      final parsers = createAmbiguous();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.cycleSet(parsers[#S]!))
        ..length.equals(6)
        ..contains(parsers[#S]!)
        ..contains(parsers[#A]!);
      check(analyzer.cycleSet(parsers[#A]!))
        ..length.equals(6)
        ..contains(parsers[#S]!)
        ..contains(parsers[#A]!);
      check(analyzer.cycleSet(parsers[#B]!))
        ..length.equals(3)
        ..contains(parsers[#B]!);
      check(analyzer.cycleSet(parsers[#a]!)).isEmpty;
      check(analyzer.cycleSet(parsers[#b]!)).isEmpty;
    });
    test('recursive grammar', () {
      final parsers = createRecursive();
      final analyzer = Analyzer(parsers[#S]!);
      check(analyzer.cycleSet(parsers[#S]!))
        ..length.equals(4)
        ..contains(parsers[#S]!)
        ..contains(parsers[#P]!);
      check(analyzer.cycleSet(parsers[#P]!))
        ..length.equals(4)
        ..contains(parsers[#S]!)
        ..contains(parsers[#P]!);
      check(analyzer.cycleSet(parsers[#p]!)).isEmpty;
    });
    test('self reference', () {
      final parser = createSelfReference();
      final analyzer = Analyzer(parser);
      check(analyzer.cycleSet(parser))
        ..length.equals(1)
        ..contains(parser);
    });
    test('trimming left recursion', () {
      final rec = undefined<void>();
      final trimmed = char('a').trim(rec, char('b'));
      rec.set(trimmed);
      final analyzer = Analyzer(trimmed);
      check(analyzer.cycleSet(trimmed)).contains(trimmed);
    });
    test('overlapping strongly connected components', () {
      final a = undefined<dynamic>();
      final b = undefined<dynamic>();
      final c = undefined<dynamic>();
      c.set(<Parser<dynamic>>[b, char('c')].toChoiceParser());
      b.set(<Parser<dynamic>>[c, a].toChoiceParser());
      a.set(<Parser<dynamic>>[b, char('a')].toChoiceParser());
      final root = seq2(c, a);
      final analyzer = Analyzer(root);
      check(analyzer.cycleSet(a))
        ..isNotEmpty
        ..contains(a)
        ..contains(b)
        ..contains(c);
    });
    test('limited repeating left recursion', () {
      final recPlus = undefined<dynamic>();
      final plus = char('a').plusLazy(recPlus);
      recPlus.set(plus);
      check(Analyzer(plus).cycleSet(plus)).isEmpty;

      final recStar = undefined<dynamic>();
      final star = char('a').starLazy(recStar);
      recStar.set(star);
      check(Analyzer(star).cycleSet(star)).contains(star);
    });
  });
  group('equalParsers', () {
    test('groups singletons and duplicates in traversal order', () {
      final d1 = digit();
      final d2 = digit();
      final l1 = letter();
      final root = seq3(d1, l1, d2);
      final analyzer = Analyzer(root);
      check(analyzer.equalParsers(d1))
          .matchesInOrder([.it()..identicalTo(d1), .it()..identicalTo(d2)]);
      check(analyzer.equalParsers(d2))
          .matchesInOrder([.it()..identicalTo(d1), .it()..identicalTo(d2)]);
      check(analyzer.equalParsers(l1)).matchesInOrder([.it()..identicalTo(l1)]);
    });
    test('handles cyclic equal parsers', () {
      final rec1 = undefined<Object>();
      rec1.set(seq2(char('a'), rec1));
      final rec2 = undefined<Object>();
      rec2.set(seq2(char('a'), rec2));
      final root = seq2(rec1, rec2);
      final analyzer = Analyzer(root);
      check(analyzer.equalParsers(rec1))
          .matchesInOrder([.it()..identicalTo(rec1), .it()..identicalTo(rec2)]);
    });
    test('handles custom parsers without equalHash override', () {
      final a1 = _EqualTagParser('a');
      final a2 = _EqualTagParser('a');
      final b = _EqualTagParser('b');
      final root = seq3(a1, b, a2);
      final analyzer = Analyzer(root);
      check(analyzer.equalParsers(a1))
          .matchesInOrder([.it()..identicalTo(a1), .it()..identicalTo(a2)]);
      check(analyzer.equalParsers(b)).matchesInOrder([.it()..identicalTo(b)]);
    });
    test('handles ReferenceParser lookup consistency', () {
      Parser<String> rule() => char('x');
      final r1 = ref0(rule);
      final r2 = ref0(rule);
      final root = seq2(r1, r2);
      final analyzer = Analyzer(root);
      check(analyzer.equalParsers(r1)).matchesInOrder([.it()..equals(r1)]);
      check(analyzer.equalParsers(r2)).matchesInOrder([.it()..equals(r1)]);
    });
    test('matches brute-force isEqualTo on large recursive grammar', () {
      final root = _buildLargeGrammar();
      final analyzer = Analyzer(root);
      final all = analyzer.parsers.toList();
      check(all.length).isGreaterOrEqual(200);
      for (final parser in all) {
        final expected = all.where(parser.isEqualTo).toList();
        final actual = analyzer.equalParsers(parser).toList();
        check(actual.length).equals(expected.length);
        for (var i = 0; i < actual.length; i++) {
          check(actual[i]).identicalTo(expected[i]);
        }
      }
    });
  });
}

Parser<dynamic> _buildLargeGrammar() {
  final rec = undefined<dynamic>();
  final shared = seq3(char('['), digit().plusString(), char(']'));
  final branches = <Parser<dynamic>>[
    for (var i = 0; i < 40; i++)
      seq3(
        string('kw${i % 8}'),
        i.isEven ? shared : seq3(char('['), digit().plusString(), char(']')),
        i % 5 == 0 ? rec : word().starString().optional(),
      ),
    for (var i = 0; i < 20; i++)
      seq2(
        char(String.fromCharCode(65 + (i % 5))),
        (i % 3 == 0 ? letter() : digit()).repeat(1, 2 + (i % 3)).flatten(),
      ),
    epsilonWith(double.nan),
    epsilonWith(double.nan),
  ];
  final choice = branches.toChoiceParser();
  rec.set(choice);
  return choice;
}
