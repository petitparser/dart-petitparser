import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/action/map.dart';
import 'builder.dart';
import 'internal/result.dart';

/// Models a group of operators of the same precedence.
///
/// Instances are created via [ExpressionBuilder.group] in descending precedence
/// order. Within a group, operator kinds bind in the fixed order [prefix] >
/// [postfix] > [right] > [left] > [optional]; create separate groups if another
/// relative order is needed.
///
/// Operators of the same kind are tried in registration order, so register
/// longer prefixes (such as `'++'` before `'+'`) first. Mapping callbacks must
/// be pure and must not throw during parsing.
class ExpressionGroup<T> {
  // Constructs an `ExpressionGroup` associated with `ExpressionBuilder`.
  @internal
  new(this._builder);

  final ExpressionBuilder<T> _builder;

  /// Defines a new wrapper using [left] and [right] parsers, typically used for
  /// parentheses.
  ///
  /// Evaluates the [callback] with the parsed [left] delimiter, the value, and
  /// [right] delimiter.
  @Deprecated(
    'Define wrapper parsers directly on the builder using '
    '`ExpressionBuilder.wrapper`',
  )
  void wrapper<L, R>(
    Parser<L> left,
    Parser<R> right,
    T Function(L left, T value, R right) callback,
  ) => _builder.wrapper(left, right, callback);

  /// Adds a prefix operator [parser].
  ///
  /// Matches zero or more prefix operators and folds them right-to-left via
  /// [callback] (so `--x` applies the inner `-` first).
  void prefix<O>(Parser<O> parser, T Function(O operator, T value) callback) =>
      prefixes.add(
        parser.map(
          (operator) => ExpressionResultPrefix<T, O>(operator, callback),
        ),
      );

  @internal
  final List<Parser<ExpressionResultPrefix<T, void>>> prefixes = [];

  /// Adds a postfix operator [parser].
  ///
  /// Matches zero or more postfix operators and folds them left-to-right via
  /// [callback] (so `x++--` applies `++` first, and `a[0][1]` applies `[0]`
  /// first). Combine with [ExpressionBuilder.loopback] for parameterized forms
  /// such as array indexing or function calls.
  void postfix<O>(Parser<O> parser, T Function(T value, O operator) callback) =>
      postfixes.add(
        parser.map(
          (operator) => ExpressionResultPostfix<T, O>(operator, callback),
        ),
      );

  @internal
  final List<Parser<ExpressionResultPostfix<T, void>>> postfixes = [];

  /// Adds a right-associative infix operator [parser].
  ///
  /// Folds separated operands right-to-left via [callback] (so `a ^ b ^ c`
  /// associates as `a ^ (b ^ c)`). Combine with [ExpressionBuilder.loopback] to
  /// model ternary conditional operators.
  void right<O>(
    Parser<O> parser,
    T Function(T left, O operator, T right) callback,
  ) => rights.add(
    parser.map((operator) => ExpressionResultInfix<T, O>(operator, callback)),
  );

  @internal
  final List<Parser<ExpressionResultInfix<T, void>>> rights = [];

  /// Adds a left-associative infix operator [parser].
  ///
  /// Folds separated operands left-to-right via [callback] (so `a - b - c`
  /// associates as `(a - b) - c`). Pass `epsilon()` or `epsilonWith(...)` for
  /// implicit juxtaposition or concatenation:
  ///
  /// ```dart
  /// builder.group().left(epsilon(), (left, _, right) => Sequence(left, right));
  /// ```
  void left<O>(
    Parser<O> parser,
    T Function(T left, O operator, T right) callback,
  ) => lefts.add(
    parser.map((operator) => ExpressionResultInfix<T, O>(operator, callback)),
  );

  @internal
  final List<Parser<ExpressionResultInfix<T, void>>> lefts = [];

  /// Makes the group optional and instead returns the provided [value].
  ///
  /// When this group fails to match, returns [value] without consuming input
  /// for lower-precedence groups. May be called at most once per group
  /// (asserted in checked mode).
  void optional(T value) {
    assert(optionalValue == null, 'At most one optional value expected');
    optionalValue = (value: value);
  }

  @internal
  ({T value})? optionalValue;
}
