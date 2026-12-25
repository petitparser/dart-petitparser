import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';

// Güting, Erwig, Übersetzerbau, Springer (p.63)
Map<Symbol, Parser> createUebersetzerbau() {
  final grammar = <Symbol, Parser>{};
  grammar[#a] = char('a');
  grammar[#b] = char('b');
  grammar[#c] = char('c');
  grammar[#d] = char('d');
  grammar[#e] = epsilon();
  grammar[#B] = [grammar[#b]!, grammar[#e]!].toChoiceParser();
  grammar[#A] = [grammar[#a]!, grammar[#B]!].toChoiceParser();
  grammar[#S] = seq4(grammar[#A]!, grammar[#B]!, grammar[#c]!, grammar[#d]!);
  return grammar;
}

// The canonical grammar to exercise first- and follow-set calculation,
// likely originally from the dragon-book.
Map<Symbol, Parser> createDragon() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#E, #Ep, #T, #Tp, #F]) symbol: undefined(),
  };
  grammar[#E]!.set(seq2(grammar[#T]!, grammar[#Ep]!));
  grammar[#Ep]!.set(seq3(char('+'), grammar[#T]!, grammar[#Ep]!).optional());
  grammar[#T]!.set(seq2(grammar[#F]!, grammar[#Tp]!));
  grammar[#Tp]!.set(seq3(char('*'), grammar[#F]!, grammar[#Tp]!).optional());
  grammar[#F]!.set(
    [seq3(char('('), grammar[#E]!, char(')')), char('i')].toChoiceParser(),
  );
  return grammar;
}

// A highly ambiguous grammar by Saichaitanya Jampana. Exploring the problem of
// ambiguity in context-free grammars.
Map<Symbol, Parser> createAmbiguous() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#S, #A, #a, #B, #b]) symbol: undefined(),
  };
  grammar[#S]!.set(
    <Parser<dynamic>>[
      seq2(grammar[#A]!, grammar[#B]!),
      grammar[#a]!,
    ].toChoiceParser(),
  );
  grammar[#A]!.set(
    <Parser<dynamic>>[
      seq2(grammar[#S]!, grammar[#B]!),
      grammar[#b]!,
    ].toChoiceParser(),
  );
  grammar[#a]!.set(char('a'));
  grammar[#B]!.set(
    <Parser<dynamic>>[
      seq2(grammar[#B]!, grammar[#A]!),
      grammar[#a]!,
    ].toChoiceParser(),
  );
  grammar[#b]!.set(char('b'));
  return grammar;
}

// A highly recursive parser.
Map<Symbol, Parser> createRecursive() {
  final grammar = <Symbol, SettableParser<dynamic>>{
    for (final symbol in [#S, #P, #p, #+]) symbol: undefined(),
  };
  grammar[#S]!.set([grammar[#P]!, grammar[#p]!].toChoiceParser());
  grammar[#P]!.set(seq3(grammar[#S]!, grammar[#+]!, grammar[#S]!));
  grammar[#p]!.set(char('p'));
  grammar[#+]!.set(char('+'));
  return grammar;
}

// A parser that references itself.
Parser<void> createSelfReference() {
  // ignore: petitparser_tools/left_recursion, petitparser_tools/unnecessary_resolvable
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
