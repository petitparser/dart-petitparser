# PetitParser for Dart

[![Pub Package](https://img.shields.io/pub/v/petitparser.svg)](https://pub.dev/packages/petitparser)
[![Install in VS Code](https://img.shields.io/badge/VS%20Code-Install%20PetitParser%20Tools-007ACC?logo=visualstudiocode&logoColor=white)](https://marketplace.visualstudio.com/items?itemName=lukas-renggli.petitparser-tools)
[![Build Status](https://github.com/petitparser/dart-petitparser/actions/workflows/dart.yml/badge.svg?branch=main)](https://github.com/petitparser/dart-petitparser/actions)
[![Code Coverage](https://codecov.io/gh/petitparser/dart-petitparser/branch/main/graph/badge.svg?token=2yW74MVgun)](https://codecov.io/gh/petitparser/dart-petitparser)
[![GitHub Issues](https://img.shields.io/github/issues/petitparser/dart-petitparser.svg)](https://github.com/petitparser/dart-petitparser/issues)
[![GitHub Forks](https://img.shields.io/github/forks/petitparser/dart-petitparser.svg)](https://github.com/petitparser/dart-petitparser/network)
[![GitHub Stars](https://img.shields.io/github/stars/petitparser/dart-petitparser.svg)](https://github.com/petitparser/dart-petitparser/stargazers)
[![GitHub License](https://img.shields.io/badge/license-MIT-blue.svg)](https://raw.githubusercontent.com/petitparser/dart-petitparser/main/LICENSE)

PetitParser makes writing parsers in Dart straightforward, fast, and type-safe.

Skip the fragile regexes and external code generators. Write parsers as plain Dart code: snap small, focused building blocks together to handle anything from config snippets to full programming languages.

Try live demos on the [PetitParser website](https://petitparser.github.io/) or browse full grammars in the [examples repository](https://github.com/petitparser/dart-petitparser-examples).

## Why PetitParser?

- **[Composable](#core-building-blocks)**: Build complex grammars from small, reusable parsers using plain Dart operators and methods.
- **[Type-Safe](#handling-results)**: Dart records, generics, and pattern matching from end to end, with no `dynamic` casts required.
- **[Fast](#grammar-linting-and-optimization)**: Specialized character predicates, grammar optimization, and allocation-free fast paths.
- **[Debuggable](#debugging-tracing-and-profiling)**: Built-in tracing, profiling, backtrack detection, and farthest-failure diagnostics.
- **[IDE and Static Analysis Tooling](#ide-and-static-analysis-tooling)**: Live grammar lints, quick fixes, Railroad & Dependency diagrams, and a time-travel debugger in [PetitParser Tools](https://github.com/petitparser/dart-petitparser-tools).
- **[Extensible](#transforming-results)**: Map raw input directly into typed models, ASTs, or domain objects while parsing.
- **[Open Source](#license) and [Battle-Tested](#history)**: MIT-licensed, 100% tested, and used in production Dart and Flutter apps for over a decade.

## Quick Start

Add PetitParser to your Dart or Flutter project:

```bash
dart pub add petitparser
```

Import the package, assemble your parser, and parse key-value pairs:

```dart
import 'package:petitparser/petitparser.dart';

void main() {
  // 1. Match a key of one or more letters:
  final key = letter().plus().flatten();

  // 2. Match a numeric value and convert it directly into an integer:
  final value = digit().plus().flatten().map(int.parse);

  // 3. Combine them: match key, discard '=', and match value:
  final entry = key.trim().skip(after: char('=')).then(value.trim());

  // 4. Transform the parsed pair into a typed Dart record:
  final parser = entry.map2((k, v) => (key: k, value: v));

  // 5. Parse the input:
  final result = parser.parse('port = 8080');

  print(result.value); // (key: port, value: 8080)
}
```

Step by step:

- `letter().plus()` matches one or more letters; `.flatten()` turns them into a `String`.
- `digit().plus()` matches digits; `.map(int.parse)` parses them straight into an `int`.
- `.skip(after: char('='))` consumes the separator and drops it from the result.
- `.then(...)` combines both sides into a typed `(String, int)` record.
- `.map2(...)` turns the positional record into a named one.

## Core Building Blocks

PetitParser boils down to three things: matching text, combining parsers, and transforming results.

### Matching Text

Primitive parsers recognize basic character patterns:

- `char('a')` matches an exact single character:

  ```dart
  char('a').parse('a').value; // 'a'
  ```

- `string('dart')` matches an entire string:

  ```dart
  string('dart').parse('dart').value; // 'dart'
  ```

- `digit()` matches any digit from 0 to 9:

  ```dart
  digit().parse('7').value; // '7'
  ```

- `letter()` matches any uppercase or lowercase letter:

  ```dart
  letter().parse('x').value; // 'x'
  ```

- `word()` matches a letter, digit, or underscore:

  ```dart
  word().parse('_').value; // '_'
  ```

- `whitespace()` matches spaces, tabs, and newlines:

  ```dart
  whitespace().parse(' ').value; // ' '
  ```

- `pattern('0-9a-fA-F')` matches any character within a range:

  ```dart
  pattern('0-9a-fA-F').parse('f').value; // 'f'
  ```

- `any()` matches any character:

  ```dart
  any().parse('!').value; // '!'
  ```

Most character parsers accept optional parameters such as `ignoreCase: true` for case-insensitive matching and `unicode: true` for full Unicode code-point support.

### Combining Parsers

Compose primitive parsers to describe structure:

- **Sequences**: Run parsers in order. `letter().then(digit())` returns a typed Dart record with each result:

  ```dart
  letter().then(digit()).parse('a1').value; // ('a', '1')
  ```

- **Choices**: Try options in order until one succeeds. `[letter(), digit()].toChoiceParser()` matches either a letter or a digit:

  ```dart
  [letter(), digit()].toChoiceParser().parse('a').value; // 'a'
  ```

- **Repetition**: Repeat patterns to collect multiple matches into a `List`:
  - `letter().star()` matches zero or more times:

    ```dart
    letter().star().parse('abc').value; // ['a', 'b', 'c']
    ```

  - `digit().plus()` matches one or more times:

    ```dart
    digit().plus().parse('123').value; // ['1', '2', '3']
    ```

  - `char('-').optional()` matches zero or one time, returning null when absent:

    ```dart
    char('-').optional().parse('-').value; // '-'
    char('-').optional().parse('+').value; // null
    ```

  - `letter().times(3)` matches an exact number of occurrences:

    ```dart
    letter().times(3).parse('abc').value; // ['a', 'b', 'c']
    ```

  - `digit().plusSeparated(char(','))` matches items separated by a delimiter:

    ```dart
    digit().plusSeparated(char(',')).parse('1,2,3').value.elements; // ['1', '2', '3']
    ```

### Transforming Results

Skip building a throwaway parse tree. Transform values inline as they match:

- `parser.flatten()` merges matched characters into a single `String`:

  ```dart
  digit().plus().flatten().parse('123').value; // '123'
  ```

- `parser.trim()` discards leading and trailing whitespace around a match:

  ```dart
  string('true').trim().parse('  true  ').value; // 'true'
  ```

- `parser.map(callback)` transforms the parsed value with a custom function:

  ```dart
  digit().plus().flatten().map(int.parse).parse('42').value; // 42
  ```

- `parser.map2(callback)` unpacks a two-element record and passes each value as an argument:

  ```dart
  letter().then(digit()).map2((l, d) => '$l:$d').parse('x9').value; // 'x:9'
  ```

- `parser.map3(callback)` similarly unpacks a three-element record:

  ```dart
  (letter(), char(':'), digit())
      .toSequenceParser()
      .map3((l, sep, d) => '$l$sep$d')
      .parse('a:1')
      .value; // 'a:1'
  ```

## Handling Results

`parse` returns a `Result`, which you can handle with Dart pattern matching:

```dart
final parser = digit().plus().flatten().map(int.parse);

void handleResult(Result<int> result) {
  switch (result) {
    case Success(value: final value):
      print('Parsed $value');
    case Failure(message: final message, position: final position):
      print('Error at $position: $message');
  }
}

handleResult(parser.parse('123')); // Parsed 123
handleResult(parser.parse('abc')); // Error at 0: digit expected
```

If you only need a yes/no check, call `accept`:

```dart
if (parser.accept('123')) {
  print('Valid input');
}
```

To pull every match out of a larger string, call `allMatches`:

```dart
final words = letter().plus().flatten();
final matches = words.allMatches('two words 123');

print(matches); // (two, words)
```

## Practical Examples

### Delimited Lists

Parse a comma-separated list of integers like `'1, 2, 3'` into a `List<int>`:

```dart
final number = digit().plus().flatten().map(int.parse);
final numbers = number
    .plusSeparated(char(',').trim())
    .map((list) => list.elements);

final result = numbers.parse('1, 2, 3');
print(result.value); // [1, 2, 3]
```

`list.elements` gives you a typed `List<int>` with the commas already dropped.

### Expression Builder

Parse and evaluate math expressions with numbers, parentheses, unary minus, exponentiation, multiplication, division, addition, and subtraction:

```dart
import 'dart:math' as math;
import 'package:petitparser/petitparser.dart';

final builder = ExpressionBuilder<num>();

// Define primitives like floating-point or integer numbers:
builder.primitive(
  digit()
      .plus()
      .then(char('.').then(digit().plus()).optional())
      .flatten()
      .trim()
      .map(num.parse),
);

// Add parentheses as a wrapper:
builder.wrapper(
  char('(').trim(),
  char(')').trim(),
  (left, value, right) => value,
);

// Add right-associative power operator:
builder.group().right(
  char('^').trim(),
  (left, op, right) => math.pow(left, right),
);

// Add prefix operators:
builder.group().prefix(char('-').trim(), (op, value) => -value);

// Add left-associative multiplication and division:
builder.group()
  ..left(char('*').trim(), (left, op, right) => left * right)
  ..left(char('/').trim(), (left, op, right) => left / right);

// Add left-associative addition and subtraction:
builder.group()
  ..left(char('+').trim(), (left, op, right) => left + right)
  ..left(char('-').trim(), (left, op, right) => left - right);

final parser = builder.build().end();

print(parser.parse('1 + 2 * 3').value);   // 7
print(parser.parse('(1 + 2) * 3').value); // 9
print(parser.parse('2 ^ 2 ^ 3').value);   // 256
print(parser.parse('-2 ^ 2').value);      // -4
print(parser.parse('2 ^ -3').value);      // 0.125
print(parser.parse('2 ^ -2 ^ 3').value);  // 0.00390625
print(parser.parse('-8 + 2').value);      // -6
```

### Recursive Structures

Parse nested JSON-style number arrays like `'[1, [2, 3], 4]'`:

```dart
final value = undefined<Object>();

// An array contains zero or more values separated by commas:
final array = char('[')
    .trim()
    .then(value.starSeparated(char(',').trim()))
    .then(char(']').trim())
    .map3((open, elements, close) => elements.elements);

final number = digit().plus().flatten().map(int.parse);

// Wire the recursive definition into the placeholder:
value.set([number, array].toChoiceParser());

final parser = value.end();

print(parser.parse('[1, [2, 3], 4]').value); // [1, [2, 3], 4]
```

### Large Grammars

Once a grammar grows past a handful of rules, loose variables get messy. Subclass `GrammarDefinition` to declare productions as methods on a class and let `resolve` wire up mutual recursion for you.

Here is an arithmetic expression evaluator written as a `GrammarDefinition`:

```dart
class ExpressionGrammarDefinition extends GrammarDefinition<num> {
  @override
  Parser<num> start() => ref0(term).end();

  Parser<num> term() => [ref0(add), ref0(prod)].toChoiceParser();

  Parser<num> add() => ref0(prod)
      .then(char('+').trim())
      .then(ref0(term))
      .map3((left, _, right) => left + right);

  Parser<num> prod() => [ref0(mul), ref0(prim)].toChoiceParser();

  Parser<num> mul() => ref0(prim)
      .then(char('*').trim())
      .then(ref0(prod))
      .map3((left, _, right) => left * right);

  Parser<num> prim() => [ref0(parens), ref0(number)].toChoiceParser();

  Parser<num> parens() => char('(')
      .trim()
      .then(ref0(term))
      .then(char(')').trim())
      .map3((_, value, _) => value);

  Parser<num> number() => digit().plus().flatten().trim().map(num.parse);
}
```

Rule references use `ref0(rule)` to keep types intact and defer recursive resolution until build time:

```dart
final definition = ExpressionGrammarDefinition();
final parser = definition.build();

print(parser.parse('1 + 2 * 3').value); // 7
print(parser.parse('(1 + 2) * 3').value); // 9
```

You can also build from any single production rule with `buildFrom`:

```dart
final numberParser = definition.buildFrom(ref0(definition.number));
print(numberParser.parse('42').value); // 42
```

Organizing grammars this way makes them easy to navigate, refactor, and test production by production in your IDE.

## Advanced Capabilities

### Source Positions and Tokens

Writing a compiler, linter, or highlighter? Wrap any parser with `.token()` to keep its start/stop offsets along with line and column numbers:

```dart
final id = letter().plus().flatten().token();
final token = id.parse('hello').value;

print(token.value);         // 'hello'
print(token.start);         // 0
print(token.stop);          // 5
print(token.startLocation); // (line: 1, column: 1)
print(token.stopLocation);  // (line: 1, column: 6)
```

### Lookaheads and Semantic Guards

Peek ahead without consuming input:

- `parser.and()` performs positive lookahead, succeeding only if `parser` matches next without advancing the input position.
- `parser.not()` performs negative lookahead, succeeding only if `parser` fails to match next.
- `parser.where(predicate)` rejects a match dynamically if a condition is not met.

For example, match a keyword like `let` only when it is not immediately followed by more word characters:

```dart
final keyword = string('let').skip(after: word().not());

print(keyword.parse('let').value); // 'let'
print(keyword.accept('letter'));   // false
```

### Lazy Repetition

Standard repeaters like `star()` are possessive and eat as much input as they can. For delimited content like block comments or quoted strings, use `starLazy` or `plusLazy` to stop as soon as the closing delimiter matches:

```dart
final comment = string('/*')
    .then(any().starLazy(string('*/')).flatten())
    .then(string('*/'))
    .map3((start, body, end) => body);

print(comment.parse('/* note */').value); // ' note '
```

### Indentation-Based Grammars

For languages like Python or YAML, `package:petitparser/indent.dart` provides `Indent`:

- `indent.same`: Matches and consumes the currently active indentation level.
- `indent.during(body)`: Increases indentation before running `body`, verifies deeper indentation, and restores the parent indentation level afterwards (with automatic rollback if `body` fails).

### Streaming and Iteration

For lazy, incremental, or chunked parsing over large inputs and streams, import `package:petitparser/stream.dart`:

- `parser.parseIterable(input)`: Lazily yields parsed tokens from a string as an `Iterable`.
- `parser.parseStream(input)`: Emits parsed results as an asynchronous `Stream`.
- `parser.parseStreamChunks(stream)` / `stream.parseWith(parser)`: Transforms a chunked `Stream<String>` (e.g. from network sockets or files) into parsed elements across chunk boundaries.
- `parser.toConverter()`: Produces a standard Dart `Converter<String, List<R>>` (`ParseDecoder`) for chunked stream pipelines.

Matches are parsed contiguously, and unmatched input triggers `onError` or throws a `ParserException`. Tokens meant to span chunk boundaries should have an explicit closing boundary, as greedy parsers emit as soon as they succeed at the end of a chunk:

```dart
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/stream.dart';

final tag = seq3(char('<'), word().plus(), char('>')).flatten();
final chunks = Stream.fromIterable(['<al', 'pha><be', 'ta>']);
final results = await chunks.parseWith(tag).toList();

print(results); // ['<alpha>', '<beta>']
```

### Grammar Linting and Optimization

Catch unreachable branches, infinite loops, and left recursion with the linter and optimizer in `package:petitparser/reflection.dart`:

```dart
import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

test('grammar verification', () {
  final parser = optimize(letter().plus());
  check(linter(parser)).isEmpty;
});
```

Use `optimize(parser)` to iteratively rewrite parser graphs to a fixpoint (merging character choices and string sequences, flattening and pruning choices, removing redundant delegates and duplicates, and specializing repeaters).

### Debugging, Tracing, and Profiling

When a parser surprises you on some input, wrap it with `trace` to watch every step:

```dart
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';

final parser = letter().then(digit());
trace(parser).parse('a1');
```

This prints the activation tree along with each success and failure:

```text
SequenceParser2<String, String>
  SingleCharacterParser[letter expected]
  Success<String>[1:2]: a
  SingleCharacterParser[digit expected]
  Success<String>[1:3]: 1
Success<(String, String)>[1:3]: (a, 1)
```

For deeper inspection, `package:petitparser/debug.dart` also provides `profile(parser)` (invocation, success, and failure counts plus elapsed time per parser), `backtrack(parser)` (per-position duplicate re-parsing hotspots), `progress(parser)` (cursor movement), and `diagnose(parser)` (farthest-failure diagnostics with active rule stacks).

## IDE and Static Analysis Tooling

[PetitParser Tools](https://github.com/petitparser/dart-petitparser-tools) brings live grammar lints, quick fixes, Railroad & Dependency diagrams, an interactive Run & time-travel debugger, and an MCP server right onto your plain Dart `GrammarDefinition` and `Parser` code.

[![Install in VS Code](https://img.shields.io/badge/VS%20Code-Install%20Extension-007ACC?logo=visualstudiocode&logoColor=white)](https://marketplace.visualstudio.com/items?itemName=lukas-renggli.petitparser-tools)

- **VS Code:** Install **[PetitParser Tools](https://marketplace.visualstudio.com/items?itemName=lukas-renggli.petitparser-tools)** and run **`PetitParser: Enable in Project`** to wire up the analyzer plugin.
- **CLI (any Dart or Flutter project):**

  ```bash
  dart pub global activate petitparser_tools
  petitparser_tools init
  ```

- **CI / IntelliJ / Android Studio (`analysis_options.yaml`):**

  ```yaml
  plugins:
    petitparser_tools: ^0.1.0
  ```

  No `pubspec.yaml` changes, no version conflicts. `dart analyze` and `flutter analyze` pick up the plugin automatically.

## Resources

- [Website](https://petitparser.github.io/): Interactive web demos and ports to other languages.
- [GitHub Repository](https://github.com/petitparser/dart-petitparser): Source code, discussions, and issue tracker.
- [API Documentation](https://pub.dev/documentation/petitparser/latest/): Detailed class and method reference.
- [Examples Repository](https://github.com/petitparser/dart-petitparser-examples): Full implementations for JSON, Lisp, Math, Smalltalk, and more.

## History

Static grammars are awkward to compose and reuse because ambiguities creep in fast. PetitParser blends [scannerless parsing](https://en.wikipedia.org/wiki/Scannerless_parsing), [parser combinators](https://en.wikipedia.org/wiki/Parser_combinator), [parsing expression grammars](https://en.wikipedia.org/wiki/Parsing_expression_grammar) (PEG), and packrat parsing so grammars are just objects you can compose and reconfigure at runtime.

PetitParser started in [Smalltalk](https://www.lukas-renggli.ch/smalltalk/helvetia/petitparser) and later got reimplemented in [Java](https://github.com/petitparser/java-petitparser) and [Dart](https://github.com/petitparser/dart-petitparser). All three share the same core design while leaning into each language's idioms.

## License

The MIT License, see [LICENSE](https://raw.githubusercontent.com/petitparser/dart-petitparser/main/LICENSE).
