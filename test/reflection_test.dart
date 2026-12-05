import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/digit.dart';
import 'package:petitparser/src/parser/character/predicate/letter.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/lowercase.dart';
import 'package:petitparser/src/parser/character/predicate/not.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';
import 'package:petitparser/src/parser/character/predicate/uppercase.dart';
import 'package:petitparser/src/parser/character/predicate/whitespace.dart';
import 'package:petitparser/src/parser/character/predicate/word.dart';
import 'package:petitparser/src/reflection/internal/character_predicate.dart';
import 'package:petitparser/src/reflection/internal/linter_rules.dart'
    as linter_rules;
import 'package:petitparser/src/reflection/internal/optimize_rules.dart'
    as optimize_rules;
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

class _CustomCharPredicate extends CharacterPredicate {
  const new();

  @override
  bool test(int charCode) => charCode == 42;

  @override
  bool isEqualTo(CharacterPredicate other) => other is _CustomCharPredicate;
}

// Güting, Erwig, Übersetzerbau, Springer (p.63)
Map<Symbol, Parser> createUebersetzerbau() {
  final grammar = <Symbol, Parser>{};
  grammar[#a] = char('a');
  grammar[#b] = char('b');
  grammar[#c] = char('c');
  grammar[#d] = char('d');
  grammar[#e] = epsilon();
  grammar[#B] = grammar[#b]! | grammar[#e]!;
  grammar[#A] = grammar[#a]! | grammar[#B]!;
  grammar[#S] = grammar[#A]! & grammar[#B]! & grammar[#c]! & grammar[#d]!;
  return grammar;
}

// The canonical grammar to exercise first- and follow-set calculation,
// likely originally from the dragon-book.
Map<Symbol, Parser> createDragon() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#E, #Ep, #T, #Tp, #F]) symbol: undefined(),
  };
  grammar[#E]!.set(grammar[#T]! & grammar[#Ep]!);
  grammar[#Ep]!.set((char('+') & grammar[#T]! & grammar[#Ep]!).optional());
  grammar[#T]!.set(grammar[#F]! & grammar[#Tp]!);
  grammar[#Tp]!.set((char('*') & grammar[#F]! & grammar[#Tp]!).optional());
  grammar[#F]!.set((char('(') & grammar[#E]! & char(')')) | char('i'));
  return grammar;
}

// A highly ambiguous grammar by Saichaitanya Jampana. Exploring the problem of
// ambiguity in context-free grammars.
Map<Symbol, Parser> createAmbiguous() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#S, #A, #a, #B, #b]) symbol: undefined(),
  };
  grammar[#S]!.set((grammar[#A]! & grammar[#B]!) | grammar[#a]!);
  grammar[#A]!.set((grammar[#S]! & grammar[#B]!) | grammar[#b]!);
  grammar[#a]!.set(char('a'));
  grammar[#B]!.set((grammar[#B]! & grammar[#A]!) | grammar[#a]!);
  grammar[#b]!.set(char('b'));
  return grammar;
}

// A highly recursive parser.
Map<Symbol, Parser> createRecursive() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#S, #P, #p, #+]) symbol: undefined(),
  };
  grammar[#S]!.set(grammar[#P]! | grammar[#p]!);
  grammar[#P]!.set(grammar[#S]! & grammar[#+]! & grammar[#S]!);
  grammar[#p]!.set(char('p'));
  grammar[#+]!.set(char('+'));
  return grammar;
}

// A parser that references itself.
Parser<void> createSelfReference() {
  final parser = undefined<void>();
  parser.set(parser);
  return parser;
}

void expectTerminals(Iterable<Parser> parsers, Iterable<String> inputs) {
  final expectedInputs = {...inputs};
  final actualInputs = {
    for (final parser in [for (final parser in parsers) parser.end()])
      for (final character in [
        for (var code = 32; code <= 126; code++) String.fromCharCode(code),
        '',
      ])
        if (parser.accept(character)) character,
  };
  check(actualInputs).deepEquals(expectedInputs);
}

class PluggableLinterRule extends LinterRule {
  const new(super.type, super.title, this._run);

  final void Function(LinterRule rule, Analyzer, Parser, LinterCallback) _run;

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) =>
      _run(this, analyzer, parser, callback);
}

class PluggableOptimizeRule extends OptimizeRule {
  const new(this._run);

  final void Function<R>(
    OptimizeRule rule,
    Analyzer analyzer,
    Parser<R> parser,
    ReplaceParser<R> replace,
  )
  _run;

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) =>
      _run<R>(this, analyzer, parser, replace);
}

void main() {
  group('analyzer', () {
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
        final parser = inner1 & inner2;
        final analyzer = Analyzer(parser);
        check(analyzer.allChildren(parser)).deepEquals({inner1, inner2});
        check(analyzer.allChildren(inner1)).isEmpty;
        check(analyzer.allChildren(inner2)).isEmpty;
      });
      test('repeated', () {
        final inner1 = char('a');
        final inner2 = char('b');
        final parser = inner1 | inner2 | inner2;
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
        check(analyzer.allChildren(parser))
            .deepEquals({inner1, inner2, parser});
        check(analyzer.allChildren(inner1)).isEmpty;
        check(analyzer.allChildren(inner2))
            .deepEquals({inner1, inner2, parser});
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
        final parser = terminal | terminal;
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
        final parser = repeated | terminal;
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
        final parser = terminal.star() | terminal;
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
        check(Analyzer(plusNullableLimit).isNullable(plusNullableLimit))
            .isFalse;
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
        final parser = delegate.trim(left, right) & char('z');
        final analyzer = Analyzer(parser);
        expectTerminals(analyzer.followSet(left), [' ', 'a']);
        expectTerminals(analyzer.followSet(delegate), ['!', 'z']);
        expectTerminals(analyzer.followSet(right), ['!', 'z']);
      });
      test('trimming (nullable delegate)', () {
        final left = char(' ');
        final delegate = char('a').optional();
        final right = char('!');
        final parser = delegate.trim(left, right) & char('z');
        final analyzer = Analyzer(parser);
        expectTerminals(analyzer.followSet(left), [' ', 'a', '!', 'z']);
        expectTerminals(analyzer.followSet(delegate), ['!', 'z']);
        expectTerminals(analyzer.followSet(right), ['!', 'z']);
      });
      test('separated repeating', () {
        final element = char('a');
        final separator = char(',');
        final parser = element.plusSeparated(separator) & char('z');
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
        c.set(b | char('c'));
        b.set(c | a);
        a.set(b | char('a'));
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
  });
  group('iterable', () {
    test('single', () {
      final parser1 = lowercase();
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1]);
    });
    test('nested', () {
      final parser3 = lowercase();
      final parser2 = parser3.star();
      final parser1 = parser2.flatten();
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1, parser2, parser3]);
    });
    test('branched', () {
      final parser3 = lowercase();
      final parser2 = uppercase();
      final parser1 = parser2.seq(parser3);
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1, parser2, parser3]);
    });
    test('duplicated', () {
      final parser2 = uppercase();
      final parser1 = parser2.seq(parser2);
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1, parser2]);
    });
    test('knot', () {
      final parser1 = undefined<void>();
      parser1.set(parser1);
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1]);
    });
    test('looping', () {
      final parser1 = undefined<void>();
      final parser2 = undefined<void>();
      final parser3 = undefined<void>();
      parser1.set(parser2);
      parser2.set(parser3);
      parser3.set(parser1);
      final parsers = allParser(parser1).toList();
      check(parsers).deepEquals([parser1, parser2, parser3]);
    });
  });
  group('character predicate analysis', () {
    test('extracts ranges for all built-in predicates', () {
      check(characterPredicateRanges(ConstantCharPredicate.any)!).length
          .equals(1);
      check(characterPredicateRanges(ConstantCharPredicate.none)!).isEmpty;
      check(characterPredicateRanges(const SingleCharPredicate(65))!).length
          .equals(1);
      check(characterPredicateRanges(const RangeCharPredicate(65, 90))!).length
          .equals(1);
      check(
        characterPredicateRanges(
          RangesCharPredicate.fromRanges(const [RangeCharPredicate(65, 90)]),
        )!,
      ).length.equals(1);
      check(
        characterPredicateRanges(
          RangesCharPredicate.fromRanges(const [
            RangeCharPredicate(65, 67),
            RangeCharPredicate(66, 68),
            RangeCharPredicate(65, 70),
            RangeCharPredicate(80, 82),
          ]),
        )!,
      ).length.equals(2);
      check(
        characterPredicateRanges(
          LookupCharPredicate.fromRanges(const [
            RangeCharPredicate(48, 50),
            RangeCharPredicate(55, 57),
          ]),
        )!,
      ).length.equals(2);
      check(characterPredicateRanges(const DigitCharPredicate())!).length
          .equals(1);
      check(characterPredicateRanges(const LowercaseCharPredicate())!).length
          .equals(1);
      check(characterPredicateRanges(const UppercaseCharPredicate())!).length
          .equals(1);
      check(characterPredicateRanges(const LetterCharPredicate())!).length
          .equals(2);
      check(characterPredicateRanges(const WordCharPredicate())!).length
          .equals(4);
      check(characterPredicateRanges(const WhitespaceCharPredicate())!).length
          .equals(11);
      check(
        characterPredicateRanges(const NotCharPredicate(DigitCharPredicate()))!,
      ).length.equals(2);
      check(
        characterPredicateRanges(
          const NotCharPredicate(ConstantCharPredicate.any),
        )!,
      ).isEmpty;
      check(
        characterPredicateRanges(
          const NotCharPredicate(ConstantCharPredicate.none),
        )!,
      ).length.equals(1);
      check(
        characterPredicateRanges(
          const NotCharPredicate(_CustomCharPredicate()),
        ),
      ).isNull;
      check(characterPredicateRanges(const _CustomCharPredicate())).isNull;
    });
    test('checks subsumption', () {
      check(
        characterPredicateSubsumes(
          ConstantCharPredicate.any,
          const DigitCharPredicate(),
        ),
      ).isTrue;
      check(
        characterPredicateSubsumes(
          const WordCharPredicate(),
          const DigitCharPredicate(),
        ),
      ).isTrue;
      check(
        characterPredicateSubsumes(
          const WordCharPredicate(),
          const LowercaseCharPredicate(),
        ),
      ).isTrue;
      check(
        characterPredicateSubsumes(
          const LetterCharPredicate(),
          const WordCharPredicate(),
        ),
      ).isFalse;
      check(
        characterPredicateSubsumes(
          const LowercaseCharPredicate(),
          const DigitCharPredicate(),
        ),
      ).isFalse;
      check(
        characterPredicateSubsumes(
          const RangeCharPredicate(65, 90),
          const SingleCharPredicate(97),
        ),
      ).isFalse;
      check(
        characterPredicateSubsumes(
          const DigitCharPredicate(),
          const RangeCharPredicate(48, 60),
        ),
      ).isFalse;
      check(
        characterPredicateSubsumes(
          const _CustomCharPredicate(),
          const DigitCharPredicate(),
        ),
      ).isFalse;
      check(
        characterPredicateSubsumes(
          const DigitCharPredicate(),
          const _CustomCharPredicate(),
        ),
      ).isFalse;
    });
  });
  group('linter', () {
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
          final parser = seq2(
            digit(message: 'first'),
            digit(message: 'second'),
          );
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
          check(linter(charNonAlphaToIgnoreCase, rules: rules)).length
              .equals(1);
        });
        test('character subsumption', () {
          final parser = [any(), digit()].toChoiceParser();
          check(linter(parser, rules: rules)).length.equals(1);
          final wordDigit = [word(), digit()].toChoiceParser();
          check(linter(wordDigit, rules: rules)).length.equals(1);
        });
        test('sequence prefix', () {
          final parser = [
            char('a'),
            seq2(char('a'), char('b')),
          ].toChoiceParser();
          check(linter(parser, rules: rules)).length.equals(1);
        });
        test('without issue', () {
          check(
            linter([string('<='), char('<')].toChoiceParser(), rules: rules),
          ).isEmpty;
          check(
            linter(
              [string('ifdef'), string('if')].toChoiceParser(),
              rules: rules,
            ),
          ).isEmpty;
          check(
            linter(
              [
                string('if'),
                string('ifdef', ignoreCase: true),
              ].toChoiceParser(),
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
              [
                string('ifdef', ignoreCase: true),
                string('if'),
              ].toChoiceParser(),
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
  });
  group('transform', () {
    test('copy', () {
      final input = lowercase().settable();
      final output = transformParser(input, <T>(parser) => parser);
      check<Parser>(input)
        ..not(.it()..equals(output))
        ..isDeepEqualTo(output);
      check(input.children.single).not(.it()..equals(output.children.single));
    });
    test('root', () {
      final source = lowercase();
      final input = source;
      final target = uppercase();
      final output = transformParser(
        input,
        <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
      );
      check(input)
        ..not(.it()..equals(output))
        ..not(.it()..isDeepEqualTo(output))
        ..equals(source);
      check(output).equals(target);
    });
    test('single', () {
      final source = lowercase();
      final input = source.settable();
      final target = uppercase();
      final output = transformParser(
        input,
        <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
      );
      check<Parser>(input)
        ..not(.it()..equals(output))
        ..not(.it()..isDeepEqualTo(output));
      check(input.children.single).equals(source);
      check(output.children.single).equals(target);
    });
    test('double', () {
      final source = lowercase();
      final input = source & source;
      final target = uppercase();
      final output = transformParser(
        input,
        <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
      );
      check(input)
        ..not(.it()..equals(output))
        ..not(.it()..isDeepEqualTo(output))
        ..isDeepEqualTo(source & source);
      check(input.children.first).equals(input.children.last);
      check(output).isDeepEqualTo(target & target);
      check(output.children.first).equals(output.children.last);
    });
    test('loop (existing)', () {
      final inner = failure<void>().settable();
      final outer = inner.settable().settable();
      inner.set(outer);
      final output = transformParser(outer, <T>(parser) => parser);
      check<Parser>(outer)
        ..not(.it()..equals(output))
        ..isDeepEqualTo(output);
      final inputs = allParser(outer).toSet();
      final outputs = allParser(output).toSet();
      for (final input in inputs) {
        check(outputs).not(.it()..contains(input));
      }
      for (final output in outputs) {
        check(inputs).not(.it()..contains(output));
      }
    });
    test('loop (new)', () {
      final source = lowercase();
      final input = source;
      final inner = failure<String>().settable();
      final outer = inner.settable().settable();
      inner.set(outer);
      final output = transformParser(
        input,
        <T>(parser) => source.isEqualTo(parser) ? outer as Parser<T> : parser,
      );
      check<Parser>(input)
        ..not(.it()..equals(output))
        ..not(.it()..isDeepEqualTo(output));
      check(output).isDeepEqualTo(outer);
    });
  });
  group('optimize', () {
    test('rules called on all parsers', () {
      final seen = <Parser>{};
      final input = char('a') | char('b');
      final rule = PluggableOptimizeRule(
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
      final rule = PluggableOptimizeRule(<R>(rule, analyzer, parser, replace) {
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
      final cyclicRule = PluggableOptimizeRule(<R>(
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
      final rule = PluggableOptimizeRule(<R>(rule, analyzer, parser, replace) {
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
    group('rules', () {
      group('character repeater', () {
        const rules = [optimize_rules.CharacterRepeater()];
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
        const rules = [optimize_rules.MergeCharacterChoice()];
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
        const rules = [optimize_rules.MergeStringSequence()];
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

          final nonLiteral = seq2(
            char('a'),
            digit(),
          ).flatten(message: 'a+digit');
          check(optimize(nonLiteral, rules: rules)).identicalTo(nonLiteral);
        });
      });
      group('nested choice', () {
        const rules = [optimize_rules.FlattenChoice()];
        test('with issue', () {
          final parser = [
            char('1'),
            [
              char('2'),
              char('3'),
            ].toChoiceParser(failureJoiner: selectFarthest),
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
            ..has(
              'failureJoiner',
              (p) => p.failureJoiner,
            ).equals(selectFarthest);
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
            [
              char('2'),
              char('3'),
            ].toChoiceParser(failureJoiner: selectFarthest),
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
        const rules = [optimize_rules.PruneChoice()];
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
        test('keeps duplicates for selectFarthestJoined', () {
          final parser = [
            char('1'),
            char('1'),
          ].toChoiceParser(failureJoiner: selectFarthestJoined);
          check(optimize(parser, rules: rules)).identicalTo(parser);
        });
      });
      group('remove delegate', () {
        const rules = [optimize_rules.RemoveDelegate()];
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
        const rules = [optimize_rules.RemoveDuplicate()];
        test('with duplicate', () {
          final parser = seq2(digit(), digit());
          final result = optimize(parser, rules: rules);
          check(result.children.first).identicalTo(result.children.last);
        });
        test('without duplicate', () {
          final parser = seq2(
            digit(message: 'first'),
            digit(message: 'second'),
          );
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
        const rules = [optimize_rules.RemoveUnnecessaryFlatten()];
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
        const rules = [optimize_rules.SimplifyCombinators()];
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
      });
    });
  });
}
