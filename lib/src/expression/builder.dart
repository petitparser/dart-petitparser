import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/combinator/sequence.dart';
import '../parser/combinator/settable.dart';
import 'group.dart';
import 'internal/build.dart';

/// A builder that allows the simple definition of expression grammars with
/// prefix, postfix, and left- and right-associative infix operators.
///
/// The following code creates the empty expression builder producing values of
/// type [num]:
///
/// ```dart
/// final builder = ExpressionBuilder<num>();
/// ```
///
/// Every [ExpressionBuilder] needs to define at least one primitive type to
/// parse. In this example these are the literal numbers. The mapping function
/// converts the string input into an actual number.
///
/// ```dart
/// builder.primitive(digit()
///     .plus()
///     .then(char('.').then(digit().plus()).optional())
///     .flatten()
///     .trim()
///     .map(num.parse));
/// ```
///
/// Delimited wrappers such as parentheses are defined directly on the builder.
/// The mapping function receives the opening parenthesis, the value, and the
/// closing parenthesis as arguments:
///
/// ```dart
/// builder.wrapper(
///     char('(').trim(), char(')').trim(), (left, value, right) => value);
/// ```
///
/// Then we define the operator-groups in descending precedence. We are using
/// [cascade notation](https://dart.dev/language/operators#cascade-notation)
/// to define multiple operators on the same precedence-group. The mapping
/// functions receive the terms and the parsed operator in the order they
/// appear in the parsed input:
///
/// ```dart
/// // Power is right-associative.
/// builder.group()
///   .right(char('^').trim(), (left, operator, right) => math.pow(left, right));
///
/// // Negation is a prefix operator.
/// builder.group()
///   .prefix(char('-').trim(), (operator, value) => -value);
///
/// // Multiplication and addition are left-associative, multiplication has
/// // higher priority than addition.
/// builder.group()
///   ..left(char('*').trim(), (left, operator, right) => left * right)
///   ..left(char('/').trim(), (left, operator, right) => left / right);
/// builder.group()
///   ..left(char('+').trim(), (left, operator, right) => left + right)
///   ..left(char('-').trim(), (left, operator, right) => left - right);
/// ```
///
/// Finally we can build the parser:
///
/// ```dart
/// final parser = builder.build();
/// ```
///
/// After executing the above code we get an efficient parser that correctly
/// evaluates expressions like:
///
/// ```dart
/// parser.parse('-8').value;      // -8
/// parser.parse('1+2*3').value;   // 7
/// parser.parse('1*2+3').value;   // 5
/// parser.parse('8/4/2').value;   // 1
/// parser.parse('2^2^3').value;   // 256
/// parser.parse('-2^2').value;    // -4
/// parser.parse('2^-3').value;    // 0.125
/// parser.parse('2^-2^3').value;  // 0.00390625
/// ```
///
/// ## Precedence and Evaluation Rules
///
/// * Registered [wrapper] parsers are tried in declaration order before
///   registered [primitive] parsers.
/// * Groups created via [group] are stratified from highest precedence (first)
///   to lowest precedence (last); see [ExpressionGroup] for intra-group order.
/// * Lower-precedence prefix operators remain valid on the right-hand side of
///   higher-precedence infix operators (`-2^2` is `-(2^2)` and `2^-2^3` is
///   `2^(-(2^3))`).
/// * Apply `.trim()` (or custom trivia trimming) consistently across
///   primitives, wrappers, and operators in whitespace-insensitive grammars,
///   and omit trimming when whitespace is significant (such as regexes).
///
/// ## Recursive Operators with [loopback]
///
/// For recursive constructs such as array indexing, function calls, array
/// literals, and ternary conditional operators, reference [loopback] inside
/// [primitive], [ExpressionGroup.postfix], or [ExpressionGroup.right]:
///
/// ```dart
/// // Array literals as a primitive:
/// builder.primitive(
///   builder.loopback
///       .starSeparated(char(',').trim())
///       .skip(before: char('[').trim(), after: char(']').trim())
///       .map((list) => ArrayLiteral(list.elements)),
/// );
///
/// // Indexing and calls in the highest-precedence postfix group:
/// builder.group()
///   ..postfix(
///     builder.loopback.skip(before: char('[').trim(), after: char(']').trim()),
///     (target, index) => IndexAccess(target, index),
///   )
///   ..postfix(
///     builder.loopback
///         .starSeparated(char(',').trim())
///         .skip(before: char('(').trim(), after: char(')').trim()),
///     (target, args) => FunctionCall(target, args.elements),
///   );
///
/// // Right-associative ternary conditional (`cond ? thenExpr : elseExpr`):
/// builder.group().right(
///   builder.loopback.skip(before: char('?').trim(), after: char(':').trim()),
///   (condition, thenExpr, elseExpr) =>
///       Conditional(condition, thenExpr, elseExpr),
/// );
/// ```
///
/// To restrict assignment targets (lvalues such as variables or indexed
/// expressions, while rejecting `a + 2 = 1`), validate the parsed left-hand
/// side in a post-parse semantic check or guard a statement-level assignment
/// rule with `.where(...)` rather than duplicating the primary and postfix
/// grammar.
class ExpressionBuilder<T> {
  /// Creates an empty expression builder.
  new();

  /// The parser for this expression builder.
  ///
  /// Embed [loopback] after a leading delimiter or token to parse nested
  /// sub-expressions without left-recursion. Calling [build] rewires it
  /// directly to the resulting parser with no indirection nodes.
  Parser<T> get loopback => _loopback;

  final SettableParser<T> _loopback = undefined();

  /// Defines a new primitive, literal, or value [parser].
  ///
  /// Primitives are tried in registration order after [wrapper]s, so register
  /// longer or more specific prefixes first.
  void primitive(Parser<T> parser) => _primitives.add(parser);

  final List<Parser<T>> _primitives = [];

  /// Defines a new wrapper using [left] and [right] parsers, typically used
  /// for parenthesized sub-expressions.
  ///
  /// Parses [left], then a recursive expression, then [right], passing
  /// `(left, value, right)` to [callback]. Ensure [left] consumes input to
  /// avoid left-recursion.
  void wrapper<L, R>(
    Parser<L> left,
    Parser<R> right,
    T Function(L left, T value, R right) callback,
  ) => _wrappers.add(seq3(left, _loopback, right).map3(callback));

  final List<Parser<T>> _wrappers = [];

  /// Creates the next lower-precedence [ExpressionGroup] on this builder.
  ///
  /// Empty groups have no effect.
  @useResult
  ExpressionGroup<T> group() {
    final group = ExpressionGroup<T>(this);
    _groups.add(group);
    return group;
  }

  final List<ExpressionGroup<T>> _groups = [];

  /// Builds the expression parser.
  ///
  /// Compiles a stratified, left-recursion-free [Parser] requiring at least
  /// one [primitive] (asserted in checked mode). Repeated calls produce
  /// independent parsers; append `.end()` when full-input consumption is
  /// required.
  @useResult
  Parser<T> build() => buildExpression(
    loopback: _loopback,
    primitives: _primitives,
    wrappers: _wrappers,
    groups: _groups,
  );
}
