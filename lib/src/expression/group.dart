import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/action/map.dart';
import 'builder.dart';
import 'internal/result.dart';

/// Models a group of operators of the same precedence.
class ExpressionGroup<T> {
  // Constructs an `ExpressionGroup` associated with `ExpressionBuilder`.
  @internal
  new(this._builder);

  final ExpressionBuilder<T> _builder;

  /// Defines a new wrapper using [left] and [right] parsers, that are typically
  /// used for parentheses.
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
  /// Evaluates the [callback] with the parsed operator and value.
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
  /// Evaluates the [callback] with the parsed value and operator.
  void postfix<O>(Parser<O> parser, T Function(T value, O operator) callback) =>
      postfixes.add(
        parser.map(
          (operator) => ExpressionResultPostfix<T, O>(operator, callback),
        ),
      );

  @internal
  final List<Parser<ExpressionResultPostfix<T, void>>> postfixes = [];

  /// Adds a right-associative operator [parser].
  ///
  /// Evaluates the [callback] with the parsed left term, operator, and right
  /// term.
  void right<O>(
    Parser<O> parser,
    T Function(T left, O operator, T right) callback,
  ) => rights.add(
    parser.map((operator) => ExpressionResultInfix<T, O>(operator, callback)),
  );

  @internal
  final List<Parser<ExpressionResultInfix<T, void>>> rights = [];

  /// Adds a left-associative operator [parser].
  ///
  /// Evaluates the [callback] with the parsed left term, operator, and right
  /// term.
  void left<O>(
    Parser<O> parser,
    T Function(T left, O operator, T right) callback,
  ) => lefts.add(
    parser.map((operator) => ExpressionResultInfix<T, O>(operator, callback)),
  );

  @internal
  final List<Parser<ExpressionResultInfix<T, void>>> lefts = [];

  /// Makes the group optional and instead returns the provided [value].
  void optional(T value) {
    assert(optionalValue == null, 'At most one optional value expected');
    optionalValue = (value: value);
  }

  @internal
  ({T value})? optionalValue;
}
