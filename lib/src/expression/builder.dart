import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/combinator/sequence.dart';
import '../parser/combinator/settable.dart';
import 'build.dart';
import 'group.dart';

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
/// [cascade notation](https://dart.dev/guides/language/language-tour#cascade-notation)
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
class ExpressionBuilder<T> {
  /// The parser for this expression builder.
  ///
  /// Can be used to loop back to this parser.
  Parser<T> get loopback => _loopback;

  final SettableParser<T> _loopback = undefined();

  /// Defines a new primitive, literal, or value [parser].
  void primitive(Parser<T> parser) => _primitives.add(parser);

  final List<Parser<T>> _primitives = [];

  /// Defines a new wrapper using [left] and [right] parsers, that are typically
  /// used for parentheses.
  ///
  /// Evaluates the [callback] with the parsed [left] delimiter, the value, and
  /// [right] delimiter.
  void wrapper<L, R>(
    Parser<L> left,
    Parser<R> right,
    T Function(L left, T value, R right) callback,
  ) => _wrappers.add(seq3(left, _loopback, right).map3(callback));

  final List<Parser<T>> _wrappers = [];

  /// Creates a new group of operators that share the same priority.
  @useResult
  ExpressionGroup<T> group() {
    final group = ExpressionGroup<T>(this);
    _groups.add(group);
    return group;
  }

  final List<ExpressionGroup<T>> _groups = [];

  /// Builds the expression parser.
  @useResult
  Parser<T> build() => buildExpression(
    loopback: _loopback,
    primitives: _primitives,
    wrappers: _wrappers,
    groups: _groups,
  );
}
