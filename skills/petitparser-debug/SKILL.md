---
name: petitparser-debug
description: Identifies, diagnoses, and remediates parser failures, infinite execution loops, stack overflows, and subtle PEG grammar design flaws using tracing, profiling, backtracking detection, farthest-failure diagnostics, and minimal reproduction workflows.
---

# Diagnostics & Debugging

## Trigger Conditions

- Parser throws `StackOverflowError` during initialization or execution.
- Execution hangs or enters an infinite loop on specific input strings.
- Valid input unexpectedly yields `Failure`, or outer choice combinators mask deep errors with shallow failure positions.
- Diagnosing grammar performance bottlenecks, redundant re-parsing, or unreached productions.

## Choosing a Debug Tool

Import `package:petitparser/debug.dart` alongside your grammar. All five instrumentation helpers wrap existing parser graphs non-invasively via `transformParser` and share `{output = print, predicate}` options:

| Tool | Use Case | When Emitted | Across `.parse()` Calls | Frame / Event Type |
| :--- | :--- | :--- | :--- | :--- |
| `diagnose` | Deep failures hidden by outer choices | On completion (`Failure` only) | Resets per parse | `DiagnosticFrame` |
| `trace` | Step-by-step combinator decisions & hangs | Streaming (entry & exit) | Stateless stream | `TraceEvent` |
| `profile` | Timing hotspots, failure rates, dead rules | On completion (every parse) | Accumulates counts & time | `ProfileFrame` |
| `backtrack` | Redundant re-parsing at identical offsets | On completion (`duplicateCount > 0`) | Resets per parse | `BacktrackFrame` |
| `progress` | Input cursor advancement & backward jumps | Streaming (on entry) | Stateless stream | `ProgressFrame` |

### Filtering with `predicate` and Labels

In large grammars, pass `predicate` (often paired with `.labeled('name')` rules) to reduce noise and focus on structural productions:

```dart
final filtered = trace(
  rootParser,
  predicate: (parser) => parser is LabeledParser,
);

// Or exclude leaf character matchers:
final structural = profile(
  rootParser,
  predicate: (parser) => parser is! CharacterParser,
);
```

Each tool accepts a custom `output` callback to collect frames programmatically instead of printing to stdout (note that instrumentation creates a transformed copy and adds wrapper overhead, so use it in tests and diagnostics rather than production hot paths).

## Debugging & Profiling Tools

### Farthest-Failure Diagnostics (`diagnose`)

In ordered choices (`a | b | c`), if every branch fails, PetitParser returns the failure of the last alternative—often masking a much deeper syntax error at position 0. `diagnose()` tracks the active parser call stack and emits only failures that occurred at the furthest reached input offset (`maxPosition`):

```dart
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';

final group = (char('(') & digit().plus() & char(')')).labeled('group');
final parser = (group | char('a')).labeled('root');
diagnose(parser).parse('(12x)');
```

Even though `parser.parse('(12x)')` fails at `1:1: "a" expected`, `diagnose()` outputs every expected continuation at the furthest position (`1:4`):

```text
1:4: digit expected (LabelParser<dynamic>[root] > ChoiceParser<dynamic> > LabelParser<List<dynamic>>[group] > SequenceParser<dynamic> > PossessiveRepeatingParser<String>[1..*] > SingleCharacterParser[digit expected])
1:4: ")" expected (LabelParser<dynamic>[root] > ChoiceParser<dynamic> > LabelParser<List<dynamic>>[group] > SequenceParser<dynamic> > SingleCharacterParser[")" expected])
```

- **`DiagnosticFrame` fields**:
  - `parser`: Innermost instrumented parser that failed at `position`.
  - `failure`: The `Failure` object (`failure.message`, `failure.buffer`).
  - `stack`: Unmodifiable `List<Parser>` from outermost instrumented ancestor down to `parser`.
  - `position` / `location`: 0-based byte/code-unit offset and 1-based `({int line, int column})` record.
- **Behavior**: Emits nothing when the root parse returns `Success`; emits multiple frames when distinct branches tie at `maxPosition`; resets internal state automatically on each `.parse()` call.
- **Programmatic collection**:

  ```dart
  final frames = <DiagnosticFrame>[];
  final instrumented = diagnose(
    parser,
    output: frames.add,
    predicate: (p) => p is LabeledParser,
  );
  ```

### Execution Tracing (`trace`)

`trace()` streams an indented activation tree on parser entry and exit, making it ideal for pinning down exact combinator decisions or observing infinite loops before parsing terminates:

```dart
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';

final parser = seq2(letter(), word().starString());
trace(parser).parse('f1');
```

Output visualization (`'  ' * level`):

```text
SequenceParser2<String, String>
  SingleCharacterParser[letter expected]
  Success<String>[1:2]: f
  RepeatingCharacterParser[letter or digit expected, 0..*]
  Success<String>[1:3]: 1
Success<(String, String)>[1:3]: (f, 1)
```

- **`TraceEvent` fields**:
  - `parent`: Enclosing `TraceEvent?` (`null` for the root parser).
  - `parser`: Activated `Parser`.
  - `context`: Activation `Context` (`context.position`, `context.location`).
  - `result`: `null` on parser entry; the `Success` or `Failure` result on exit.
  - `level`: Nesting depth (`0` at root), printed as two spaces per level.
- **Behavior**: Invokes `output` synchronously as parsers enter and exit, so output remains visible even if execution hangs or throws a `StackOverflowError`.

### Performance & Coverage Profiling (`profile`)

`profile()` measures activation counts, success/failure splits, and inclusive elapsed duration per parser node—useful both for finding slow rules and checking grammar rule coverage:

```dart
import 'package:petitparser/debug.dart';

final frames = <ProfileFrame>[];
final profiled = profile(rootParser, output: frames.add);
for (final sample in corpus) {
  profiled.parse(sample);
}
```

Default TSV output (`$count\t$successCount\t$failureCount\t${elapsed.inMicroseconds}\t$parser`):

```text
1	1	0	42	SequenceParser2<String, String>
1	1	0	12	SingleCharacterParser[letter expected]
1	1	0	18	PossessiveRepeatingParser<String>[0..*]
5	4	1	10	SingleCharacterParser[letter or digit expected]
```

- **`ProfileFrame` fields**:
  - `parser`: Profiled `Parser` node in traversal order.
  - `count`: Total number of activations.
  - `successCount`: Activations returning `Success`.
  - `failureCount`: Activations returning `Failure` (`count - successCount`).
  - `elapsed`: Total inclusive `Duration` spent inside `parser` and its descendants. Recursive re-entries use a nesting guard so `elapsed` is not double-counted.
- **Diagnostic queries**:
  - **Dead / unreached rules**: `frames.where((f) => f.count == 0)` reveals grammar branches never hit across a test corpus.
  - **High-failure speculative branches**: `frames.where((f) => f.failureCount > f.successCount)` highlights choices or predicates churning before succeeding or failing.
  - **Timing hotspots**: Sort `frames` by `elapsed` descending to locate slow productions (keep in mind `profile()` counters accumulate across multiple `.parse()` calls on the same instrumented parser, and `output` receives the cumulative list at the end of each call).

### Backtracking Hotspot Detection (`backtrack`)

`profile()` timings can be skewed by outer combinators or cheap checks; `backtrack()` isolates redundant work by counting how many times each parser is invoked at the **same input offset**. Parsers never re-visited at the same offset are omitted, and remaining hotspots are sorted worst-first:

```dart
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';

final atom = word().plus().labeled('atom');
final parser =
    (char('a') & atom & char('!')) | (char('a') & atom & char('?'));
backtrack(parser).parse('a12?');
```

Default TSV output (`$count\t$uniquePositions\t$duplicateCount\t$maxHits@$worstPosition\t$parser`):

```text
6	3	3	2@1	SingleCharacterParser[letter or digit expected]
2	1	1	2@1	LabelParser<List<String>>[atom]
2	1	1	2@1	PossessiveRepeatingParser<String>[1..*]
```

- **`BacktrackFrame` fields**:
  - `parser`: Re-invoked `Parser`.
  - `count`: Total activations across the parse.
  - `uniquePositions`: Number of distinct offsets at which `parser` ran.
  - `duplicateCount`: Redundant re-activations (`count - uniquePositions`).
  - `maxHits`: Highest activation count at a single offset.
  - `worstPosition`: Input offset with `maxHits` hits (helpful to inspect `input.locationAt(frame.worstPosition)` or surrounding source text).
- **Behavior**: Emits only frames with `duplicateCount > 0`, sorted descending by `duplicateCount` and tie-broken by `maxHits` descending; resets counts on every `.parse()` call.
- **Remediation**: Left-factor common prefixes (turn `(a & b) | (a & c)` into `a & (b | c)`), add lookahead guards, or reorder choice alternatives so failing branches fail earlier.

### Progress Visualization (`progress`)

`progress()` streams one line per parser entry whose leading asterisk count (`1 + position`) plots cursor advancement across the input buffer:

```dart
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';

final parser = letter() & word().star();
progress(parser).parse('f123');
```

Output visualization:

```text
* SequenceParser<dynamic>
* SingleCharacterParser[letter expected]
** PossessiveRepeatingParser<String>[0..*]
** SingleCharacterParser[letter or digit expected]
*** SingleCharacterParser[letter or digit expected]
**** SingleCharacterParser[letter or digit expected]
***** SingleCharacterParser[letter or digit expected]
```

- **`ProgressFrame` fields**:
  - `parser`: Activated `Parser`.
  - `context`: Activation `Context`.
  - `position`: Current 0-based cursor offset (`context.position`).
- **Behavior**: Emits synchronously before executing each parser. Sudden drops from long asterisk lines back to short ones reveal deep backtracking sweeps visually (useful when diagnosing exponential blowup across large inputs).

## Failure Coordinate Mapping

When handling a `Failure` directly from `parser.parse(input)`:

- `failure.position`: 0-based character offset where the parser failed.
- `failure.message`: Descriptive reason for the failure.
- Convert any offset to a 1-based line and column:

  ```dart
  final (:line, :column) = failure.location;
  print('Failed at $line:$column: ${failure.message}');
  ```

- For standalone offsets (such as `BacktrackFrame.worstPosition`), use `input.locationAt(offset)` from `package:petitparser/petitparser.dart`.

## Common PEG Failure Modes

### Zero-Width Repetition Loops (Nullable Repeaters)

A major cause of hangs (or an `AssertionError` when assertions are enabled in debug mode) is wrapping a zero-width (nullable) matcher inside a repetition combinator (`star`, `plus`, `repeat`):

```dart
// BUG: Non-terminating loop! optional() matches "" with 0 characters consumed.
final badOptional = char('a').optional().star();

// BUG: Nested repetition! star() matches 0 characters on empty input, looping forever.
final badNested = char('a').star().plus();

// BUG: Lookahead predicate! and() succeeds without consuming any characters.
final badLookahead = char('a').and().star();
```

**Resolution**: Ensure that the repeated matcher strictly guarantees positive character consumption ($\ge 1$ character):

```dart
// FIXED:
final good1 = char('a').star(); // 0 or more characters directly
final good2 = char('a').plus(); // 1 or more characters directly
```

### Left-Recursion Elimination

PEG parsers are top-down recursive descent and cannot handle left-recursive rules directly.

#### Direct Left-Recursion

```dart
// BUG: Infinite call stack!
Parser<Expr> expr() => seq3(ref0(expr), char('+'), ref0(term)).map3(...);

// FIXED: Refactor to separated repetition:
Parser<Expr> expr() => ref0(term).plusSeparated(char('+')).map((list) => ...);
```

Alternatively, use `ExpressionBuilder` for operator expressions (see `petitparser-architecting`).

#### Indirect Left-Recursion

Direct reference cycles (`A -> ref0(B); B -> ref0(A)`) throw a `StateError` in `resolve()` during `build()`. When cycles pass through combinators (`A -> seq2(ref0(B), ...)`), `build()` succeeds and loops at runtime; run `linter(grammar.build())` from `package:petitparser/reflection.dart` to statically detect indirect left-recursive cycles before execution.

### Prefix Shadowing in Ordered Choice

Because PEG choices (`[a, b].toChoiceParser()`) commit to the first successful match, shorter prefixes declared before longer compound symbols mask the longer symbol:

```dart
// BUG: '<' greedily matches '<=' and '<>', leaving '=' or '>' as unexpected trailing input:
final comparison = [char('<'), string('<='), string('<>')].toChoiceParser();

// FIXED: Declare longer, more specific multi-character tokens before shorter prefixes:
final comparison = [string('<='), string('<>'), char('<')].toChoiceParser();
```

Run `linter(parser)` from `package:petitparser/reflection.dart` (`ShadowedChoice` / `UnreachableChoice`) to catch shadowed alternatives statically, and trace or diagnose unexpected failures immediately after operator/keyword tokens.

## Minimal Reproduction Workflow

1. **Extract to Unit Test**: When a full file fails to parse, copy the failing snippet into a test case.
2. **Binary Reduction**: Delete lines iteratively until the failure isolates to 1-2 lines.
3. **Dual Pair**: Create a passing example and failing example differing by a single token.
4. **Diagnose, Trace, or Profile**: Run `diagnose(production)` for hidden deep errors, `trace(production)` for exact step-by-step decisions, `backtrack(production)` for redundant re-parsing, or `profile(production)` for rule coverage and timing.
5. **Fix & Verify**: Fix the rule, re-run the minimal pair test, and only then evaluate against the full codebase.

## Critical Heuristics & Anti-Patterns

- **Inspect Before Refactoring**: Never speculate on why a rule failed or slowed down; use `diagnose()`, `trace()`, `backtrack()`, or `profile()` on minimal input to observe actual behavior.
- **Filter Large Grammars**: Pass `predicate: (p) => p is LabeledParser` (or `p is! CharacterParser`) so debug output highlights rule boundaries rather than character primitives.
- **Guarantee Loop Consumption**: Always verify that every rule passed to `star()` or `plus()` strictly consumes $\ge 1$ character on success.
- **Separate Structural & Runtime Checks**: Catch static bugs (left recursion, nullable repeaters/limits/lookaheads, shadowed choices) with `linter(parser)` first, then debug input-dependent issues at runtime.
