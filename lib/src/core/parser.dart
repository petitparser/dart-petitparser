import 'package:meta/meta.dart';

import '../shared/pragma.dart';
import 'context.dart';
import 'result.dart';

/// Abstract base class of all parsers that produce a parse result of type [R].
@optionalTypeArgs
abstract class Parser<R> {
  /// Creates a [Parser].
  new();

  /// Parses the given [context].
  ///
  /// Overridden in concrete subclasses to implement the parser-specific logic.
  /// Takes a parse [context] and returns the resulting context, which is either
  /// a [Success] or [Failure] context.
  ///
  /// Parsers and user callbacks invoked during parsing must not throw
  /// exceptions; parse errors are returned as a [Failure].
  Result<R> parseOn(Context context);

  /// Parses [buffer] starting at [position] without allocating a [Result].
  ///
  /// An optimized version of [parseOn] that gains its speed advantage by
  /// avoiding unnecessary memory allocations.
  ///
  /// Overridden in most concrete subclasses to implement the optimized logic.
  /// Takes a [buffer] and the current [position] in that buffer. Returns a new
  /// (non-negative) position in case of a successful parse, or `-1` in case of a
  /// failure.
  ///
  /// Subclasses do not necessarily have to override this method, since it is
  /// emulated using [parseOn].
  int fastParseOn(String buffer, int position) {
    final result = parseOn(Context(buffer, position));
    return result is Failure ? -1 : result.position;
  }

  /// Parses the [input] and returns the parse result.
  ///
  /// Creates a default parse context on the [input] starting at [start] and
  /// calls the internal parsing logic of this parser.
  ///
  /// For example, `letter().plus().parse('abc')` results in an instance of
  /// [Success], where [Context.position] is `3` and [Success.value] is
  /// `[a, b, c]`.
  ///
  /// Similarly, `letter().plus().parse('123')` results in an instance of
  /// [Failure], where [Context.position] is `0` and [Failure.message] is
  /// `'letter expected'`.
  @nonVirtual
  Result<R> parse(String input, {int start = 0}) {
    RangeError.checkValueInInterval(start, 0, input.length, 'start');
    return parseOn(Context(input, start));
  }

  /// Creates a shallow copy of this parser.
  ///
  /// Overridden in subclasses to return an instance of the specific parser type.
  Parser<R> copy();

  /// Tests if this parser is structurally equal to [other].
  ///
  /// Automatically deals with recursive parsers and parsers that refer to other
  /// parsers. Do not override this method; instead customize
  /// [hasEqualProperties] and [children].
  @nonVirtual
  bool isEqualTo(
    Parser other, [
    @Deprecated('Do not pass `seen`; cycle detection is handled automatically')
    Set<Parser>? seen,
  ]) => _isEqualTo(this, other);

  /// Compares the properties of this parser with [other].
  ///
  /// Overridden in subclasses that add new state.
  @protected
  @mustCallSuper
  bool hasEqualProperties(covariant Parser other) => true;

  /// Returns a shallow structural hash code consistent with [isEqualTo].
  ///
  /// Whenever `a.isEqualTo(b)` is `true`, `a.equalHash == b.equalHash` must
  /// hold. Subclasses that override [hasEqualProperties] may override this
  /// getter (combining `super.equalHash` with those properties) to improve
  /// hash distribution, though overriding is optional for correctness.
  ///
  /// Implementations must not recurse into [children]'s [equalHash], because
  /// parser graphs can be cyclic.
  @mustCallSuper
  int get equalHash => Object.hash(runtimeType, children.length);

  /// Compares the children of this parser with [other].
  ///
  /// Normally does not need to be overridden, as it works generically on
  /// [children].
  @protected
  @nonVirtual
  @Deprecated('Do not call `hasEqualChildren`; use `isEqualTo` instead')
  bool hasEqualChildren(covariant Parser other, Set<Parser> seen) {
    final thisChildren = children, otherChildren = other.children;
    if (thisChildren.length != otherChildren.length) {
      return false;
    }
    final pairs = <({Parser first, Parser second})>{
      (first: this, second: other),
    };
    for (var i = 0; i < thisChildren.length; i++) {
      if (!_isEqualTo(thisChildren[i], otherChildren[i], pairs)) {
        return false;
      }
    }
    return true;
  }

  /// The list of directly referenced parsers.
  ///
  /// For example, `letter().children` returns the empty collection `[]`,
  /// because the letter parser is a primitive or leaf parser that does not
  /// depend on or call any other parser.
  ///
  /// In contrast, `[letter(), digit()].toChoiceParser().children` returns a
  /// collection containing both the `letter()` and `digit()` parser.
  ///
  /// Override this getter and [replace] in all subclasses that reference other
  /// parsers.
  List<Parser> get children => const [];

  /// Replaces [source] with [target] in this parser.
  ///
  /// Does nothing if [source] does not exist in [children].
  ///
  /// The following example creates a letter parser and then defines a parser
  /// called `example` that accepts one or more letters. Eventually the parser
  /// `example` is modified by replacing the `letter` parser with a new
  /// parser that accepts a digit. The resulting `example` parser accepts one
  /// or more digits:
  ///
  /// ```dart
  /// final inner = letter();
  /// final example = inner.plus();
  /// example.replace(inner, digit());
  /// ```
  ///
  /// Override this method and [children] in all subclasses that reference other
  /// parsers.
  @mustCallSuper
  void replace(Parser source, Parser target) {}

  // Captures the generic parse result type `R`.
  //
  // Passes this parser to `callback` with its generic result type `R` captured
  // as type parameter `S`. This makes it possible to wrap the parser without
  // losing type information.
  @internal
  @nonVirtual
  @preferInline
  T captureResultGeneric<T>(T Function<S>(Parser<S> self) callback) =>
      callback<R>(this);

  @override
  String toString() => '$runtimeType';
}

// Structurally compares `first` and `second` using pair-based cycle detection.
bool _isEqualTo(
  Parser first,
  Parser second, [
  Set<({Parser first, Parser second})>? seen,
]) {
  while (true) {
    if (first == second) {
      return true;
    }
    if (first.runtimeType != second.runtimeType ||
        !first.hasEqualProperties(second)) {
      return false;
    }
    final firstChildren = first.children, secondChildren = second.children;
    final length = firstChildren.length;
    if (length != secondChildren.length) {
      return false;
    }
    if (length == 0) {
      return true;
    }
    if (!(seen ??= {}).add((first: first, second: second))) {
      return true;
    }
    for (var i = 0; i < length - 1; i++) {
      if (!_isEqualTo(firstChildren[i], secondChildren[i], seen)) {
        return false;
      }
    }
    first = firstChildren[length - 1];
    second = secondChildren[length - 1];
  }
}
