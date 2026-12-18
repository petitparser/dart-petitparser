# Binary Parsing Extensions for PetitParser: Architecture & Trade-Off Analysis

## 1. Executive Summary & Historical Context

Early versions of PetitParser accepted a dynamic/list input buffer so the same combinators could parse both `String` characters and arbitrary `List` elements. In July 2018 (commit `fc6d961`, *"Drop support for parsing Lists"*), PetitParser removed `List` buffer support and specialized `Context.buffer`, `Parser.fastParseOn`, `Token`, and `Result` exclusively on `String`. That specialization enabled PetitParser's modern performance model: monomorphic `String` field access, allocation-free `fastParseOn(String buffer, int position)`, `@noBoundsChecks` indexing via `codeUnitAt`, and zero-overhead `String.substring` flattening.

Today, adding binary parsing (`Uint8List` / `ByteData`) to PetitParser poses a sharp design constraint:

> **Goal:** Reuse as much of PetitParser's grammar authoring (`GrammarDefinition`, `ExpressionBuilder`), static analysis (`reflection`, `Analyzer`, `linter`, `optimize`), debugging (`trace`, `profile`, `progress`, `backtrack`), and combinator ecosystem as possible — **without paying any runtime performance penalty on text parsing or sacrificing native `Uint8List`/`ByteData` throughput on binary parsing.**

### Headline Recommendation

A **two-tier approach** best serves both immediate needs and long-term library quality:

1. **Production Architecture — Shared Graph Core (`ParserBase<R>`) + Code-Generated Monomorphic Execution (`ByteParser<R>`):**
   - Extract a lightweight, buffer-agnostic `ParserBase<R>` containing only the parser graph protocol (`children`, `replace`, `copy`, `isEqualTo`, `hasEqualProperties`, `captureResultGeneric`, and optional nullability/terminal metadata). All graph infrastructure (`definition/`, `reflection/`, `Analyzer`, `resolve()`, `transformParser()`, and buffer-agnostic `linter`/`optimize` rules) is **shared 100% with zero runtime cost**.
   - Keep `Parser<R>` and `Context` specialized strictly on `String` (0.0% regression, 100% backwards compatibility).
   - Introduce a parallel monomorphic execution hierarchy (`ByteContext`, `ByteParser<R>`, `ByteResult<R>`, `ByteToken<R>`) specialized on `Uint8List` + cached `ByteData`, with the pure control-flow combinators (`Choice`, `Sequence`, `Sequence2..9`, `Repeating`, `Map`, `Skip`, `Optional`, `And`, `Not`, `Continuation`, etc.) **code-generated from a single template** (extending `petitparser`'s existing `bin/generate_sequence.dart` pattern).
   - Expose this either as `package:petitparser/binary.dart` inside `petitparser` (mirroring `indent.dart` and `stream.dart`) or as a workspace sibling package `petitparser_binary` sharing a tiny `petitparser_core` graph package.
2. **Zero-Change Prototyping Fallback — Latin-1 Byte-String Bridge (`String.fromCharCodes`):**
   - For lightweight experiments (such as the binary formats cataloged in `petitparser_examples`'s `IDEAS.md`), `Uint8List` can be mapped 1:1 to a Latin-1 `String` and parsed with existing `Parser<R>`. This works immediately without modifying `petitparser`, but incurs an upfront O(N) copy (2× memory on web targets), non-zero float/int decoding overhead, and leaky `String`-centric APIs (`Token`, `line:column`, `FlattenParser`).

---

## 2. Empirical Coupling Audit of `petitparser` (`7.3.0`)

Auditing every file in `lib/src/` (**133 files, 10,111 LOC**) reveals a clean structural split: **roughly 70% of PetitParser's implementation never inspects `context.buffer` at all** or only forwards it untouched.

```mermaid
flowchart TB
  subgraph Tier1["Tier 1: Graph & Metadata Only (~31 files, ~3,115 LOC)"]
    Def["definition/ (472 LOC)"]
    Expr["expression/ (620 LOC)"]
    Refl["reflection/ (1,897 LOC)"]
    Utils["parser/utils/ & shared/ (126 LOC)"]
  end

  subgraph Tier2["Tier 2: Pure Control-Flow Forwarding (~41 files, ~3,936 LOC)"]
    Comb["parser/combinator/ (2,118 LOC)"]
    ActCF["parser/action/ (8 of 11 files, ~450 LOC)"]
    RepCF["parser/repeater/ (7 of 8 files)"]
    Debug["debug/ (543 LOC)"]
  end

  subgraph Tier3["Tier 3: Buffer-Touching Core (~18 files, ~1,285 LOC)"]
    Core["core/ (context, parser, result, token, exception)"]
    EndTrim["flatten, token, trim, end"]
    MatchStream["matcher/ & stream/"]
  end

  subgraph Tier4["Tier 4: Inherently Text-Only (~43 files, ~1,775 LOC)"]
    Char["parser/character/ (760 LOC)"]
    Pred["parser/predicate/ (512 LOC)"]
    TextOnly["indent/, newline, location, pattern"]
  end

  Tier1 --> Tier2
  Tier2 --> Tier3
  Tier3 --> Tier4
```

### Breakdown by Coupling Tier

| Tier | Subsystems (`lib/src/`) | Size | Relationship to `String` Buffer | Reuse Strategy for Binary |
| :--- | :--- | :--- | :--- | :--- |
| **1. Graph & Metadata Only** | `definition/` (5 files, 472 LOC), `expression/` (5 files, 620 LOC), `reflection/` (15 files, 1,897 LOC), `parser/utils/` (5 files, 106 LOC), `shared/` (1 file, 20 LOC) | **31 files (~3,115 LOC, 31%)** | Never accesses `Context.buffer`. `resolve()`, `transformParser()`, `Analyzer`, `firstSet`/`followSet`/`cycleSet`, and 12 of 18 linter rules operate strictly on the `Parser` graph. *(Exceptions: `utilities.dart`'s `isNullable`/`isTerminal`, 5 text-specific linter rules, and 4 text-specific optimize rules inspect concrete `StringParser`/`SingleCharacterParser`/`FlattenParser` classes.)* | **100% direct reuse** once graph API lives on `ParserBase<R>` (and `isDirectlyNullable` / capability mixins replace concrete text class checks in `Analyzer`). |
| **2. Pure Control-Flow Forwarding** | `parser/combinator/` (17 files, 2,118 LOC — 8 already generated), 8 of 11 `parser/action/` (`map`, `cast`, `cast_list`, `constant`, `permute`, `pick`, `where`, `continuation`), 7 of 8 `parser/repeater/` (`possessive`, `greedy`, `lazy`, `separated`, etc.), 4 of 6 `parser/misc/` (`epsilon`, `failure`, `label`, `position`), `debug/` (5 files, 543 LOC) | **41 files (~3,936 LOC, 39%)** | In `parseOn(context)`, combinators never touch `context.buffer`. In `fastParseOn(buffer, position)`, they merely pass `buffer` through to child parsers. `debug/` uses `transformParser`, `callCC`, `context.position`, and `context.toString()`. | **Single-source code generation** produces identical monomorphic `Parser<R>` (`String`) and `ByteParser<R>` (`Uint8List`) implementations with zero hand-duplication. |
| **3. Buffer-Touching Core** | `core/` (`context`, `parser`, `result`, `token`, `exception`: 457 LOC), `parser/action/` (`flatten`, `token`, `trim`), `parser/misc/end.dart` (53 LOC), `matcher/` (`accept`, `matches`), `stream/` (5 files, 481 LOC) | **18 files (~1,285 LOC, 13%)** | Reads `buffer.length`, slices via `buffer.substring(...)`, or returns `String` tokens/slices (`FlattenParser`, `Token`). | **Binary-native equivalents** (`ByteContext`, `ByteParser<R>`, `ByteToken<R>`, `ByteFlattenParser` returning `Uint8List.sublistView`, `ByteEndOfInputParser`, `ByteParseDecoderSink`). |
| **4. Inherently Text-Only** | `parser/character/` (27 files, 760 LOC), `parser/predicate/` (7 files, 512 LOC), `parser/misc/newline.dart`, `parser/repeater/character.dart`, `indent/` (113 LOC), `core/location.dart` (50 LOC), `matcher/pattern/` (`Pattern` interface) | **43 files (~1,775 LOC, 18%)** | Built around UTF-16 code units, Unicode categories, `String.startsWith`, `RegExp`/`Pattern`, and `\r`/`\n` line/column scanning. | **Replaced by binary primitives**: `byte`, `uint16/32/64`, `float32/64`, `vlq`, `leb128`, `magic`, `bytes`, `bitField`, `utf8String`, etc. |

**Key takeaway:** Almost **70% of the codebase** (Tiers 1 + 2) has no semantic dependency on text or UTF-16 strings. Only ~13% needs binary counterparts, and the remaining ~18% is text-specific domain primitives.

---

## 3. What Binary Parsing Requires Beyond Text Parsing

A binary parser extension is not just "`String` swapped for `Uint8List`." Binary protocols and file formats have structural requirements that do not arise in text grammars:

### 3.1 Dual `Uint8List` + Cached `ByteData` Access
- **`Uint8List`** is ideal for single-byte indexing (`buffer[pos]`), O(1) zero-copy slicing (`Uint8List.sublistView(buffer, start, stop)`), and fast magic-byte comparison.
- **`ByteData`** is required for multi-byte signed/unsigned integers (`getUint16`, `getInt32`, `getUint64`) and IEEE-754 floats (`getFloat32`, `getFloat64`).
- Calling `ByteData.sublistView(buffer, pos, pos + 4)` on every primitive read allocates a `ByteData` wrapper per number. Instead, `ByteContext` should hold both `final Uint8List buffer` and a **single lazily or eagerly created `ByteData`** (`ByteData.sublistView(buffer)`) whose byte offsets align 1:1 with `position` (`0 .. buffer.length - 1`) — even if `buffer` itself is already a slice of a larger `Uint8List` (`ByteData.sublistView` properly preserves `offsetInBytes`).

### 3.2 Dependent & Length-Prefixed Combinators
Text grammars rely heavily on delimiter matching (`char('{') ... char('}')`) and lookahead. Binary formats overwhelmingly rely on **count-prefixed** and **length-prefixed** structures:
- **`flatMap` (monadic bind):** `lengthParser.flatMap((len) => bytes(len))` where the second parser depends dynamically on the value parsed by the first.
- **`lengthPrefixed(lengthParser, payloadParser)` (bounded sub-parse):** Reads `len` bytes, creates a zero-copy `Uint8List.sublistView(buffer, pos, pos + len)`, and runs `payloadParser` inside that bounded view. This guarantees `endOfInput()`, `star()`, and trailing-garbage checks (`payloadParser.end()`) stop strictly at the chunk boundary without mutating global bounds.
- **`countPrefixed(countParser, elementParser)`:** Reads `N`, then runs `elementParser` exactly `N` times without allocating an intermediate `List` during backtracking unless needed.
- **`tagSwitch(tagParser, cases, {orElse})`:** Binary formats (PNG chunks, Wasm opcodes, MIDI events, TLV records) dispatch on 1-, 2-, or 4-byte integer tags or FourCC codes. A `Map<K, ByteParser<R>>` dispatch combinator gives **O(1) dispatch** and crisp error messages instead of O(N) linear `ChoiceParser` backtracking across 50+ opcodes.

### 3.3 Bit-Level Parsing (Scoped vs. Global)
Formats like DNS headers, MP3 frames, JPEG Huffman streams, PNG bit-depths, and TCP headers pack fields across bit boundaries. Two designs exist:
- **Option A — Global bit-indexed `Context` (`bitPosition = (byteOffset << 3) | bitOffset`):** Every byte-aligned parser (`uint32`, `bytes(n)`, `magic`) must verify `(bitPos & 7) == 0` or handle unaligned shifts on every call, hurting 99% of byte-aligned reads and capping safe SMI/JS-int offsets at $2^{50}$ bytes (53-bit JS numbers).
- **Option B — Scoped bit-field sub-parsers (`bitField` / `BitParser<R>`):** Byte-level parsing remains strictly byte-aligned. When entering bit-packed structures, `bits(byteCount, bitParser)` or `bitReader(parser)` interprets a fixed byte slice (or reads bit-by-bit inside a scoped `BitContext` / `extension type BitOffset(int value)`).
- **Recommendation:** Use **Option B (scoped bit-fields)**. It keeps the primary byte fast path completely clean while supporting arbitrary bit widths (`uintBits(n)`, `boolBit()`, `signedBits(n)`, MSB/LSB bit ordering) cleanly.

### 3.4 Dynamic Endianness, Alignment, and Random Access
- **Static & dynamic endianness:** `uint16BE()` / `uint16LE()` / `uint16(Endian.little)` cover static formats; formats like TIFF (`II` vs. `MM`), ELF, and Mach-O declare endianness inside their file header. Supporting a contextual `Endian` (either via a tiny `flatMap` over the header magic or an immutable context field / reader argument) avoids duplicating entire grammar definitions for big- vs. little-endian variants.
- **Alignment & padding:** `align(int boundary)` (advances `position` to the next multiple of `boundary`, optionally verifying zero padding) and `skip(int byteCount)` without allocating discarded `Uint8List` slices.
- **Offset-based random access:** Formats like TrueType (`.ttf`), ZIP (Central Directory / EOCD), ELF section headers, and DNS name-pointer compression (`0xC0 <offset>`) use byte offsets and pointers. Helpers like `atOffset(int offset, ByteParser<R> parser)` or `pointer(offsetParser, targetParser)` let grammars jump safely (with bounds and cycle checks) without breaking top-down composition.

### 3.5 Cross-Domain Embedded Text Interop
Real binary formats regularly embed UTF-8, ASCII, JSON, or XML payloads (e.g., PNG `tEXt`/`iTXt`, ZIP filenames, MIDI lyrics, Protobuf strings):
- `asciiString(int length)` / `utf8String(int length, {bool allowMalformed = false})`
- `nullTerminatedString({Encoding encoding = utf8})`
- `decodeText<R>(int length, Parser<R> textParser)` (decodes a byte slice with `utf8`/`latin1` and invokes a standard PetitParser text `Parser<R>` directly on the decoded `String`).

### 3.6 Binary Diagnostics & Streaming
- **Hex offset error formatting:** `ByteContext.toPositionString()` should report byte offsets in decimal and hex (e.g., `0x004A (byte 74)`) instead of scanning for `\n` line endings.
- **Chunked binary streaming:** Mirroring `package:petitparser/stream.dart`, a `ByteParseDecoderSink<R>` extending `ByteConversionSinkBase` (`dart:convert`) can parse framed streams (network packets, RIFF/PNG chunks, G-code/STL). Unlike `ParseDecoderSink`, binary framing parsers benefit from distinguishing **incomplete input** (hit end-of-buffer mid-frame → carry bytes and wait for next chunk) from **corrupt syntax** (bad magic byte or invalid tag → fail immediately without buffering gigabytes until EOF).

---

## 4. Architectural Approaches: Deep Trade-Off Analysis

### Approach 1: External Latin-1 Byte-String Bridge (`String.fromCharCodes`)

No changes to `petitparser`. Binary `Uint8List` data is converted upfront via `String.fromCharCodes(bytes)` (mapping `0x00..0xFF` 1:1 to UTF-16 code units `U+0000..U+00FF`). Custom leaf `Parser<T>` subclasses read `context.buffer.codeUnitAt(pos)`.

```dart
final class Uint32BEParser extends Parser<int> {
  @override
  Result<int> parseOn(Context context) {
    final buf = context.buffer;
    final pos = context.position;
    if (pos + 4 > buf.length) return context.failure('uint32BE expected');
    final value = (buf.codeUnitAt(pos) << 24) |
        (buf.codeUnitAt(pos + 1) << 16) |
        (buf.codeUnitAt(pos + 2) << 8) |
        buf.codeUnitAt(pos + 3);
    return context.success(value, pos + 4);
  }

  @override
  int fastParseOn(String buffer, int position) =>
      position + 4 <= buffer.length ? position + 4 : -1;
}
```

- **Reuse:** ~100% of `petitparser` works as-is (`GrammarDefinition`, `ExpressionBuilder`, `linter`, `trace`, `profile`, `optimize`).
- **Performance & Memory Reality:**
  - **Upfront O(N) copy:** Every parse must convert the entire `Uint8List` to a `String`. On the **Dart VM**, if all bytes are `<= 0xFF`, `String.fromCharCodes` allocates a `OneByteString` (1 byte/byte); on **dart2js / dart2wasm**, JavaScript/Wasm strings are UTF-16 (2 bytes/byte) and `String.fromCharCodes` loops through code units.
  - **No zero-copy slices:** `bytes(n)` via `buffer.codeUnits` or `Uint8List.fromList` copies `n` bytes again rather than creating an O(1) `Uint8List.sublistView`.
  - **No native `ByteData`:** Reading IEEE-754 `float32`/`float64` requires allocating a temporary 4/8-byte `ByteData` buffer (or writing bit-level IEEE-754 math) on every float read.
  - **Leaky `String` API:** `FlattenParser` returns `String` instead of `Uint8List`; `Token.input` allocates a `String`; `Failure.toPositionString()` scans the binary payload for `0x0A` (`\n`) and reports bogus `line:column` numbers; **browser hazard:** using JS `TextDecoder('latin1')` silently maps `0x80..0x9F` to Windows-1252 and corrupts binary files.
- **Pros:** Zero upstream changes, instant prototyping, zero text performance impact.
- **Cons:** O(N) upfront copy, 2× memory on web, no zero-copy slices, slow float/varint paths, leaky `String` semantics.

---

### Approach 2: External `Context` Subclassing / Side-Channel Hack *(Why It Fails)*

One might attempt to keep `petitparser` untouched by passing an empty `String` to `parse('')` while hiding a `Uint8List` inside a `class BinaryContext extends Context` (or a global/zone side-channel). **Inspection of `petitparser`'s source proves this breaks immediately:**

1. `Context.success` (`lib/src/core/context.dart:25`) constructs a plain `Success<R>(buffer, position ?? this.position, result)` — **stripping any `BinaryContext` subclass on the very first combinator step**.
2. `Result<R>` (`lib/src/core/result.dart:6`) is a `sealed class Result<R> extends Context`, so external packages **cannot** subclass `Success` or `Failure`.
3. `Parser.fastParseOn(String buffer, int position)` (`lib/src/core/parser.dart:35`) passes only `String buffer` and `int position` — any subclassed `Context` disappears inside `flatten(message: ...)`, `trim()`, `and()`, `not()`, `star()`, etc.
4. Passing a dummy `String` breaks `Parser.parse` bounds checks (`RangeError.checkValueInInterval(start, 0, input.length, 'start')`), `EndOfInputParser` (`context.position < context.buffer.length`), and `Token` assertions (`stop <= buffer.length`).

**Verdict:** Non-viable.

---

### Approach 3: Parameterize Core Over Generic Input (`Parser<I, R>` / `Context<I>`)

Make the buffer type a type parameter across `petitparser`: `Context<I>`, `Result<I, R>`, `Parser<I, R>`, `Token<I, R>`, with `typedef StringParser<R> = Parser<String, R>` or similar.

```dart
abstract class Parser<I, R> {
  Result<I, R> parseOn(Context<I> context);
  int fastParseOn(I buffer, int position);
}
```

- **Why this hurts performance in Dart (JIT, AOT, dart2js, dart2wasm):**
  1. **Dart generics are reified, not C++/Rust-monomorphized.** Making `Context<I>`, `Success<I, R>`, and `Failure<I>` generic over `I` attaches a runtime `_TypeArguments` slot to every `Context`/`Result` object and passes hidden type arguments in calls. Notably, `Failure` today is **non-generic** (`class Failure extends Result<Never>`).
  2. **Covariant parameter type checks on every `fastParseOn` call.** Because `buffer` appears in contravariant position in `int fastParseOn(I buffer, int position)` (`Parser<I, R>`), Dart's sound type system emits a runtime type check (`buffer as I`) at the entry of `fastParseOn` whenever a `Parser` reference isn't statically proven invariant, **plus** type argument checks inside `SequenceParser2<I, R1, R2>`, `ChoiceParser<I, R>`, etc.
  3. **Polymorphic / megamorphic dispatch penalty.** As soon as an application or test suite uses *both* `Parser<String, ...>` and `Parser<Uint8List, ...>`, Dart's AOT Global Type Flow Analysis (TFA) and VM JIT inline caches see multiple concrete implementations of `I` (`_OneByteString`, `_TwoByteString`, `_Uint8List`, `UnmodifiableUint8ListView`), inhibiting devirtualization and type-check elimination across combinators.
  4. **Massive breaking API change:** Dart has no default type parameters (`Parser<R, I = String>` is invalid syntax). Every existing user annotation `Parser<Expression>`, `GrammarDefinition<Ast>`, `TransformHandler`, and `Token<String>` breaks unless renamed (e.g., `Parser<R>` → `InputParser<I, R>`), and text-only combinators (`EndOfInputParser`, `FlattenParser`, `TokenParser`, `TrimmingParser`) still cannot share buffer-length/slice implementations without either runtime `switch (buffer)` or an `InputAdapter` wrapper (re-introducing virtual dispatch on every character!).
- **Pros:** Single conceptual `Parser<I, R>` hierarchy if API breakage didn't matter.
- **Cons:** Reintroduces the exact runtime cost `fc6d961` eliminated, breaks 100% of existing Dart code using `Parser<R>`, and forces `Parser<I, R>` noise onto every text grammar.

---

### Approach 4: Core `Object` / Abstract `InputBuffer` / Dart 3 `extension type` Revisited

Why not keep `Parser<R>` as-is and change `Context.buffer` back to `Object` (the modern typed equivalent of pre-2018 `dynamic`), or wrap `String` / `Uint8List` in an `extension type InputBuffer(Object raw)` or abstract `ByteOrStringView` interface?

- **Pre-2018 `Object` / `dynamic` buffer:** Even with `Object`, every text leaf parser (`SingleCharacterParser`, `StringParser`, `EndOfInputParser`, `FlattenParser`) must downcast `(buffer as String)` on the hot path. On the Dart VM, `String` is not a single concrete class — it is `_OneByteString` or `_TwoByteString` (or external strings), so an `as String` check is a multi-class/subtype check rather than a free no-op, and `Token.input` / `FlattenParser` lose static guarantees (`String` vs. `Uint8List`).
- **Abstract `InputBuffer` interface:** Wraps `String` or `Uint8List` in a heap-allocated wrapper object with virtual `operator [](int i)`, `length`, `slice(start, stop)`. Virtual dispatch on every byte/character access inside tight loops (`star()`, `digit().plus()`, `SingleCharacterParser`) severely regresses hot loops and prevents `@noBoundsChecks` optimization on raw `String`/`Uint8List`.
- **Dart 3 `extension type`:** An `extension type InputBuffer(Object _raw)` has zero wrapper allocation, **but** extension types use static dispatch only and erase to `Object`. Calling `.length` or `[i]` inside shared parsers still requires a runtime `switch (_raw) { case String s => ..., case Uint8List b => ... }` branch on every access, and removes static type safety distinguishing a text parser from a binary parser.

**Verdict:** Fails the zero-cost performance and static type-safety requirements.

---

### Approach 5: Independent Parallel Binary Library (`ByteParser<R>`)

Build a standalone binary parser combinator library (either external `petitparser_binary` or `package:petitparser/binary.dart`) with `ByteContext`, `ByteParser<R>`, `ByteResult<R>`, and binary combinators, completely independent of `Parser<R>`.

- **Pros:**
  - **0.0% impact on text `Parser<R>`** — `core/context.dart`, `core/parser.dart`, and `fastParseOn(String, int)` stay completely untouched.
  - **Maximum binary performance** — `ByteContext` holds `Uint8List` + cached `ByteData`, `fastParseOn(Uint8List buffer, int position)` is 100% monomorphic, zero-copy `sublistView` everywhere, `@noBoundsChecks` on `Uint8List`.
  - **100% idiomatic binary API** — no leaky `String` methods (`trim()`, `flatten() → String`, `line:column`).
- **Cons:**
  - If hand-written from scratch, **duplicates ~70% of PetitParser** (~7,000 LOC across `definition/`, `expression/`, `reflection/`, `debug/`, `combinator/`, `repeater/`, `action/`) and creates permanent maintenance drift for bug fixes, new combinators (like `.then()`), and `linter()`/`optimize()` rules.

---

### Approach 6: Shared Graph Core (`ParserBase<R>`) + Code-Generated Monomorphic Execution *(Recommended)*

Approach 6 captures **100% of Approach 5's runtime performance and API cleanliness** while **eliminating Approach 5's code duplication** by combining two techniques PetitParser already uses:

#### Technique A: Extract a Buffer-Agnostic Graph Layer (`ParserBase<R>`)
Notice that `definition/`, `expression/`, `reflection/`, and graph-level `Analyzer` never execute `parseOn` or `fastParseOn`, and never mention `String` or `Context`:

```dart
/// Buffer-agnostic parser graph node shared by text [Parser] and [ByteParser].
@optionalTypeArgs
abstract class ParserBase<R> {
  new();

  List<ParserBase> get children => const [];

  @mustCallSuper
  void replace(ParserBase source, ParserBase target) {}

  ParserBase<R> copy();

  @nonVirtual
  bool isEqualTo(ParserBase other) => _isEqualTo(this, other);

  @protected
  @mustCallSuper
  bool hasEqualProperties(covariant ParserBase other) => true;

  @internal
  @nonVirtual
  @preferInline
  T captureResultGeneric<T>(T Function<S>(ParserBase<S> self) callback) =>
      callback<R>(this);

  /// Structural metadata for `Analyzer` without hardcoding concrete subclasses.
  @internal
  bool get isDirectlyNullable => false;

  @internal
  bool get isResultProducing => false;
}
```

Then `abstract class Parser<R> extends ParserBase<R>` (text, `String`) and `abstract class ByteParser<R> extends ParserBase<R>` (binary, `Uint8List` + `ByteData`) become **sibling execution families** under the same graph model:
- `GrammarDefinition<R>` can stay typed (`GrammarDefinition<R>` for `Parser<R>`, or parameterized/shared via `ResolvableParserBase` and `resolve<P extends ParserBase>()`), or expose a sibling `BinaryGrammarDefinition<R>` reusing the exact same `ref0..ref5` and `resolve()` engine.
- `ExpressionBuilder` can be backed by a single shared implementation or thin typed wrapper over `ParserBase`.
- `Analyzer`, `allParser`, `transformParser`, `firstSet`, `followSet`, `cycleSet`, and all **12 graph-only linter rules** + **5 graph-only optimize rules** work identically on both text `Parser` and binary `ByteParser` graphs without knowing `String` or `Uint8List` exists!
- Replacing concrete subclass checks in `reflection/internal/utilities.dart` (`isNullable`, `isResultProducing`) with `@internal` getters on `ParserBase` even cleans up `reflection/`'s internal coupling today.

#### Technique B: Code-Generate Monomorphic Control-Flow Combinators
PetitParser **already** uses Dart code generation in `bin/generate_sequence.dart` (455 LOC) to generate `SequenceParser2..9` and their tests without runtime overhead. Extending this pattern to a compact generator script (`bin/generate_combinators.dart`) parameterized over target `(Parser, Context, Result, String)` vs. `(ByteParser, ByteContext, ByteResult, Uint8List)`:

- Generates the ~25 pure control-flow combinators (`Choice`, `Sequence`, `Sequence2..9`, `PossessiveRepeating`, `GreedyRepeating`, `LazyRepeating`, `SeparatedRepeating`, `Optional`, `And`, `Not`, `Skip`, `Settable`, `Map`, `Cast`, `CastList`, `Constant`, `Permute`, `Pick`, `Where`, `Continuation`, `Label`, `Epsilon`, `Failure`, `Position`) **and their unit tests** in both monomorphic families from **one canonical definition**.
- Each family keeps completely monomorphic `parseOn(Context)` / `fastParseOn(String, int)` and `parseOn(ByteContext)` / `fastParseOn(Uint8List, int)` signatures — **zero extra generic arguments, zero covariant casts, zero wrapper allocations, zero virtual buffer indirection**.

#### Packaging Option under Approach 6: Core Sub-Library vs. External Package

| Dimension | Option 6A: Inside `petitparser` (`package:petitparser/binary.dart`) | Option 6B: External Package (`petitparser_binary` + `petitparser_core`) |
| :--- | :--- | :--- |
| **Consistency with `petitparser`** | Matches `indent.dart`, `stream.dart`, `reflection.dart`, `debug.dart` — zero new package in `pubspec.yaml` (`dart:typed_data` is in the Dart SDK). | Requires splitting `petitparser` (or exposing `@internal` graph hooks) and coordinating two/three pub packages (mitigated by a Dart pub workspace). |
| **Internal API access** | Full access to `@internal` primitives (`pragma.dart` `@preferInline` / `@noBoundsChecks`, `Analyzer` internals, `SequenceGenerator`, `transformParser`). | External package either duplicates `@internal` helpers or forces `petitparser` to make internal optimization/reflection hooks public. |
| **Bundle size & tree-shaking** | **Zero impact** on existing users: Dart's tree-shaker excludes `binary.dart` completely unless imported. | Same when unused; separate `pub.dev` versioning allows independent release cadence if binary APIs iterate rapidly. |
| **Discoverability** | Immediately available to every `petitparser` user (`import 'package:petitparser/binary.dart';`). | Users must discover and add a second dependency. |
| **Recommendation** | **Preferred long-term home** once binary APIs stabilize. | Good **incubation strategy** if iterating experimentally on binary combinators before committing to `petitparser` semver stability. |

---

## 5. Side-by-Side Comparison Matrix

| Approach | Text Perf Cost | Binary Throughput | Zero-Copy / Memory | Code Reuse | Backwards Compat | Static Type Safety | Maintenance Cost |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1. Latin-1 `String` Bridge** | **0%** | Medium (copy + float overhead) | Poor (O(N) copy, 2× on Web) | ~100% | 100% | Weak (`String` leaks) | Very Low |
| **2. `Context` Subclass Hack** | N/A | Broken | Broken | Broken | Broken | Broken | — |
| **3. Generic `Parser<I, R>`** | **Regression** (reified checks + poly) | Good (check overhead) | Good (via `ByteData` cache) | ~82% | **Breaking** | Strong | Medium |
| **4. `Object` / `InputBuffer` / Ext Type** | **Regression** (casts / virtual / branches) | Medium–Poor | Good–Medium | ~82% | Mostly compat | Weak / Mixed | Medium |
| **5. Independent `ByteParser`** | **0%** | **Peak** (native monomorphic) | **Peak** (`sublistView`) | ~0% | 100% | **Peak** | High (duplicates ~70%) |
| **6. `ParserBase` + Generated Mono** | **0%** | **Peak** (native monomorphic) | **Peak** (`sublistView`) | **~85–90%** (shared + generated) | **100%** | **Peak** | **Low** (single source) |

---

## 6. Concrete API & Architecture Blueprint (Approach 6)

### 6.1 Core Binary Execution Types

```dart
import 'dart:typed_data';

@immutable
class ByteContext {
  @preferInline
  const ByteContext(this.buffer, this.bytes, this.position);

  /// Convenience constructor creating a single cached [ByteData] view.
  factory ByteContext.root(Uint8List buffer, [int position = 0]) =>
      ByteContext(buffer, ByteData.sublistView(buffer), position);

  final Uint8List buffer;
  final ByteData bytes;
  final int position;

  @useResult
  @preferInline
  ByteSuccess<R> success<R>(R result, [int? position]) =>
      ByteSuccess<R>(buffer, bytes, position ?? this.position, result);

  @useResult
  @preferInline
  ByteFailure failure(String message, [int? position]) =>
      ByteFailure(buffer, bytes, position ?? this.position, message);

  String toPositionString() =>
      '0x${position.toRadixString(16).padLeft(4, '0')} ($position)';
}

sealed class ByteResult<R> extends ByteContext {
  const ByteResult(super.buffer, super.bytes, super.position);
  R get value;
  String get message;
}

abstract class ByteParser<R> extends ParserBase<R> {
  ByteResult<R> parseOn(ByteContext context);

  int fastParseOn(Uint8List buffer, ByteData bytes, int position) {
    final result = parseOn(ByteContext(buffer, bytes, position));
    return result is ByteFailure ? -1 : result.position;
  }

  @nonVirtual
  ByteResult<R> parse(Uint8List input, {int start = 0}) {
    RangeError.checkValueInInterval(start, 0, input.length, 'start');
    return parseOn(ByteContext.root(input, start));
  }
}

@immutable
class ByteToken<R> {
  const ByteToken(this.value, this.buffer, this.start, this.stop);
  final R value;
  final Uint8List buffer;
  final int start;
  final int stop;

  /// O(1) zero-copy view of the matched bytes.
  Uint8List get input => Uint8List.sublistView(buffer, start, stop);
  int get length => stop - start;
}
```

### 6.2 Core Binary Primitive & Combinator Catalog

| Category | Primitives / Combinators | Notes |
| :--- | :--- | :--- |
| **Single Byte** | `anyByte()`, `byte(int value)`, `byteRange(int min, int max)`, `byteIn(Iterable<int>)`, `byteWhere(bool Function(int), String msg)` | Allocation-free `int` parsers (`0..255`); `anyByte()` returns `int`. |
| **Literals & Slices** | `magic(List<int> bytes)` / `asciiMagic(String s)`, `bytes(int length)`, `takeUntilByte(int sentinel)` | `bytes(n)` returns a **zero-copy** `Uint8List.sublistView`. |
| **Fixed Integers & Floats** | `uint8()`, `int8()`, `uint16([Endian])`, `int16([Endian])`, `uint32([Endian])`, `int32([Endian])`, `uint64([Endian])`, `int64([Endian])`, `float32([Endian])`, `float64([Endian])` | Convenience `BE`/`LE` aliases (`uint16BE()`, `uint32LE()`). Uses cached `context.bytes`. |
| **Variable-Length Integers** | `vlq()` (MIDI 7-bit continuation), `uleb128()`, `sleb128()` (Wasm/DWARF), `varint64()` / `zigZag32()` (Protobuf) | Essential for MIDI, Wasm, Protobuf, and compact binary protocols. |
| **Dependent & Framed** | `flatMap(fn)`, `lengthPrefixed(lenParser, payloadParser)`, `countPrefixed(countParser, itemParser)`, `tagSwitch(tagParser, map, {orElse})` | `lengthPrefixed` executes `payloadParser` on a bounded `sublistView` so `.end()` works per-chunk. |
| **Bit-Fields (Scoped)** | `bitField(int byteCount, BitParser<R> parser)`, `bits(int width)` (`uintBits`, `signedBits`, `boolBit`) | Keeps main byte path byte-aligned while cleanly unpacking DNS/MP3/frame headers. |
| **Positioning & Alignment** | `skip(int n)`, `align(int boundary, {int? fillByte})`, `atOffset(int offset, ByteParser<R> p)`, `remaining()` | Supports padded structs (`RIFF` even-byte padding) and random-access tables (`TTF`, `ZIP`). |
| **Embedded Text** | `asciiString(int n)`, `utf8String(int n)`, `cstring({Encoding})`, `decodeText(int n, Parser<R> textParser)` | Bridges binary containers cleanly to existing `petitparser` text grammars. |

### 6.3 Example: PNG Chunk Grammar Sketch

```dart
class PngDefinition extends BinaryGrammarDefinition<PngFile> {
  @override
  ByteParser<PngFile> start() => seq2(
    magic(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
    ref0(chunk).plus(),
  ).end().map2((_, chunks) => PngFile(chunks));

  ByteParser<PngChunk> chunk() => uint32BE().flatMap((length) => seq3(
    asciiString(4),
    bytes(length),
    uint32BE(),
  ).map3((type, data, crc) => PngChunk(type, data, crc)));
}
```

### 6.4 Binary-Specific `linter()` & `optimize()` Rules

Sharing `Analyzer` allows binary grammars to get `LeftRecursion`, `NullableRepeater`, `DuplicateParser`, `OverlappingChoice`, and `UnreachableChoice` checks for free, while adding binary-specific rules:
- **Linter warnings:**
  - `byte().times(n)` or `anyByte().times(n)` → suggest zero-copy `bytes(n)` (or `skip(n)` if inside `SkipParser`/`FlattenParser`) to avoid allocating a `List<int>`.
  - Repeated sequential `byte(b1).then(byte(b2))...` → suggest `magic([...])`.
  - Duplicate keys or unreachable `orElse` in `tagSwitch`.
- **Optimizer rewrites:**
  - `MergeMagicSequence`: collapse consecutive `byte(b1)`, `byte(b2)`, `magic(...)` sequences inside `flatten()`/`skip` into a single `MagicBytesParser(Uint8List)`.
  - `MergeByteChoice`: merge adjacent `byte()` / `byteRange()` choices into a single 256-bit `Uint32List(8)` lookup table (O(1) bit-test per byte).
  - `ByteRepeater`: fuse `anyByte().repeat(min, max).flatten()` into `ByteSliceRepeatParser` returning one zero-copy `Uint8List.sublistView`.

### 6.5 Phased Implementation Roadmap

1. **Phase 0 — Establish Baseline Benchmarks:** Add binary microbenchmarks and lock text baselines (`json`, `dart`, `math`, `xml` in `petitparser_examples`'s `bin/benchmark/`) across Dart VM, AOT, `dart2js`, and `dart2wasm`.
2. **Phase 1 — Extract `ParserBase<R>` in `petitparser`:** Move graph methods (`children`, `replace`, `copy`, `isEqualTo`, `hasEqualProperties`, `isDirectlyNullable`) onto `ParserBase<R>`; generalize `reflection/` and `resolve()` to `ParserBase`; verify **0.0% text benchmark regression** and 100% existing test pass rate.
3. **Phase 2 — Combinator Generator + `ByteParser` Core:** Extend `bin/generate_sequence.dart` into a dual-target combinator generator; implement `ByteContext`, `ByteResult`, `ByteParser`, `ByteToken`, `ByteFlattenParser`, `ByteEndOfInputParser`, and `BinaryGrammarDefinition`.
4. **Phase 3 — Binary Primitives, Streaming & Tooling:** Implement fixed ints/floats, VLQ/LEB128, `lengthPrefixed`/`countPrefixed`/`tagSwitch`, scoped `bitField`, `decodeText`, `ByteParseDecoderSink`, and binary `linter()`/`optimize()` rules with 100% unit test coverage.
5. **Phase 4 — Reference Examples in `petitparser_examples`:** Implement first binary demos (e.g., PNG chunk explorer, DNS wire dissector, MIDI piano roll + Web Audio; see `petitparser_examples`'s `IDEAS.md`).

---

## 7. Benchmarking & Verification Plan

Before committing to any core refactor, validate both invariants empirically across **Dart VM (JIT)**, **Dart AOT (`dart compile exe`)**, **`dart2js -O4`**, and **`dart2wasm`**:

1. **Text Zero-Regression Gate:**
   - Run `PetitParserExamples`'s existing `bin/benchmark/` suites (`json`, `dart`, `math`, `xml`, `regexp`, `gedcom`) before and after Phase 1 (`ParserBase<R>`) and Phase 2.
   - Criterion: median throughput and allocations within noise (< 1% variance), confirming `Parser<R>` remains completely monomorphic.
2. **Binary Throughput Comparison Matrix:**
   - Benchmark 4 representative workloads against a hand-written `ByteData` loop:
     1. *PNG chunk scanner* (4-byte length + FourCC + slice skip + CRC offset on a 5 MB PNG).
     2. *Protobuf / Wasm varint stream* (100k ULEB128 / ZigZag integers).
     3. *Float32 vector buffer* (100k IEEE-754 floats — tests `ByteData` caching vs. Latin-1).
     4. *Mixed text + binary workload* (e.g., parsing JSON and MIDI in the same process — specifically exposes Approach 3's generic `Parser<I, R>` polymorphic slowdown vs. Approach 6's monomorphic `Parser<R>` + `ByteParser<R>`).
3. **Correctness & Linter Gate:**
   - Run `dart analyze`, `dart format --output=none --set-exit-if-changed .`, and `dart test` across both `petitparser` and `petitparser_examples`, verifying every generated binary combinator passes `linter()` and edge-case slice tests (`Uint8List.sublistView` with non-zero `offsetInBytes`).
