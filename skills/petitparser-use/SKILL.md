---
name: petitparser-use
description: Executes, evaluates, and integrates PetitParser combinators within Dart application code, covering parsing, fast validation, occurrence scanning, Pattern interoperability, and chunked streaming via package:petitparser/stream.dart.
---

# Parser Execution & Pattern Integration

## Trigger Conditions

- Invoking parsers to evaluate user input or deserialize structured documents.
- Implementing fast form or input validation without AST allocation overhead.
- Finding, extracting, or streaming occurrences of structured tokens across arbitrary text.
- Using PetitParser as a composable, maintainable replacement for Dart's native `RegExp` in `String` operations (`split`, `replaceAll`, `replaceAllMapped`).

## Primary Execution (`parse`)

Execute a parser against an input string to obtain a sealed `Result<T>` (`Success<T>` or `Failure`):

```dart
final result = parser.parse(input);
switch (result) {
  case Success(:final value, :final position):
    print('Parsed value: $value up to offset $position');
  case Failure(:final message, :final position):
    final [line, column] = Token.lineAndColumnOf(input, position);
    print('Syntax error at $line:$column: $message');
}
```

### Result Inspection & Error Reporting

1. **Direct Value Access (`result.value`)**:
   - Throws `ParserException` on `Failure`.
   - Idiomatic for CLI entrypoints, unit tests, and APIs where parse failures are exceptional:

   ```dart
   T parseOrThrow<T>(Parser<T> parser, String input) => parser.parse(input).value;
   ```

2. **Non-Throwing Pattern Matching**:
   - Preferred when failures are expected control flow (e.g. IDE diagnostics, user form validation).
   - Use Dart 3 switch expressions or `if (result case Success(:final value))`.

3. **User-Facing Error Formatting (Avoiding Minified Strings)**:
   - Avoid printing `result.toString()` or exception `toString()` in web or client-facing UIs: compiled JavaScript or Wasm minifies class names (e.g. `minified:dH[6:1]: message expected`).
   - Format user messages explicitly using `result.message` and `Token.lineAndColumnOf(input, result.position)`.

### Zero-Copy Slicing

Use the optional `{int start = 0}` parameter to begin parsing at an arbitrary offset without creating substring copies:

```dart
final sliceResult = parser.parse(largeBuffer, start: 1024);
```

### Fast Syntax Validation (`accept`)

Validate whether input conforms to a grammar without constructing ASTs or allocating `Result`/`Context` objects:

```dart
final isValid = parser.accept(input);
```

- **Performance**: Short-circuits immediately on failure and avoids allocating intermediate token or AST objects.
- **Use Cases**: Ideal for UI form field validation, pre-commit guards, and schema acceptance checks.

### Occurrence Scanning & Extraction (`allMatches`)

Search for and extract repeated patterns within arbitrary unparsed or unstructured text using `allMatches`:

```dart
final integer = digit().plusString().map(int.parse);

// Scans text and yields successful matches, skipping non-matching interstitial characters:
final numbers = integer.allMatches('item 10 costs \$25 and 99 cents');
// numbers.toList() == [10, 25, 99]
```

- **`allMatches(input, {int start = 0, bool overlapping = false}) -> Iterable<T>`**:
  - Lazily streams parsed values found in the input.
  - Automatically advances through the input, skipping non-matching characters until a match is found.
  - Set `overlapping: true` to attempt matches at every consecutive index rather than advancing past matched tokens.

### Streaming & Chunked Parsing (`package:petitparser/stream.dart`)

Use `package:petitparser/stream.dart` instead of `allMatches()` when you need lazy contiguous token iteration, `Stream<String>` chunk-boundary buffering, or `Converter<String, List<R>>` pipelines (for non-contiguous string scanning, use `allMatches()`):

- **In-memory iteration & async streams**:
  - `parser.parseIterable(input, {onMatch, onError, onClose})`
  - `parser.parseStream(input, {onMatch, onError, onClose})`
  - `ParseIterator<R>` for direct `Iterator<R>` wrappers over in-memory strings.
- **Chunked `Stream<String>` pipelines**:
  - `parser.parseStreamChunks(stream, {onMatch, onError, onClose})` or `stream.parseWith(parser, {onMatch, onError, onClose})`
  - `parser.toConverter({onMatch, onError, onClose})` (`ParseDecoder`) and `ParseDecoderSink` for `Stream.transform(...)` pipelines.

Matches are parsed contiguously; unmatched input invokes `onError` or throws `ParserException`. To skip noise or comments in a stream, model them explicitly in a choice parser with `.trim()` or an explicit skipping branch and filter the parsed values.

```dart
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/stream.dart';

final tag = seq3(char('<'), word().plus(), char('>')).flatten();
final chunks = Stream.fromIterable(['<al', 'pha><be', 'ta>']);
final results = await chunks.parseWith(tag).toList();
// results == ['<alpha>', '<beta>']
```

- **Chunk-Boundary Grammar Rules**:
  - Parsers that succeed at the end of a non-final chunk (e.g. `letter().plus()`) emit immediately without waiting for subsequent chunks. Give multi-chunk tokens an explicit closing delimiter (e.g. `'}'`, `'>'`, `';'`).
  - Avoid bare catch-all fallbacks (e.g. `any()`) after multi-chunk tokens in a choice grammar, as they consume the opening prefix of a truncated token at chunk boundaries; disambiguate skipped branches with a positive non-matching character.
  - Never append `.end()` to parsers used in chunked streaming (`endOfInput()` triggers at each chunk boundary).
  - In chunked `onMatch` / `onError` callbacks, `start`, `stop`, and `Failure.position` are global stream offsets, while `buffer` is only the active chunk window—do not index `buffer` with those offsets.

### Dart Standard Library `Pattern` Interoperability

Convert any parser into a standard Dart `Pattern` using `toPattern()`:

```dart
final delimiter = [char(';'), char(',')].toChoiceParser();
final pattern = delimiter.toPattern();

// 1. Splitting strings:
final parts = 'apple,banana;orange'.split(pattern);
// parts == ['apple', 'banana', 'orange']

// 2. Replacing strings:
final sanitized = 'hello   world'.replaceAll(whitespace().plus().toPattern(), ' ');
// sanitized == 'hello world'

// 3. Contextual replacement:
final capitalized = 'dart petitparser'.replaceAllMapped(
  letter().plusString().toPattern(),
  (match) => match.group(0)!.toUpperCase(),
);
// capitalized == 'DART PETITPARSER'

// 4. Substring presence check:
final hasDigits = 'abc 123'.contains(digit().toPattern());
```

## Critical Heuristics & Anti-Patterns

- **Intentional Anchoring vs. Prefix Scanning**:
  - Neither `parse()` nor `accept()` automatically check that the entire input is consumed.
  - A parser for `'foo'` successfully matches `'foo bar'` and consumes 3 characters.
  - Append `.end()` when complete input consumption is mandatory. Omit `.end()` intentionally when implementing prefix scanning, token streaming, or substring matching.
- **Allocating Results for Pure Validation**:
  - Never do `parser.parse(input) is Success` for simple boolean validation.
  - Use `parser.accept(input)` instead to eliminate intermediate object allocations.
- **AST vs. String Matching in `toPattern()`**:
  - `toPattern()` interfaces with Dart's `Match` API, which works on matched character ranges (`Match.start`, `Match.end`, `Match.group(0)`).
  - When parsed AST structures or mapped objects are needed, use `allMatches()` or `parse()` instead of `toPattern()`.
