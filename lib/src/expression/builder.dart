import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/combinator/settable.dart';
import '../reflection/analyzer.dart';
import 'group.dart';
import 'utils.dart';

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
/// Then we define the operator-groups in descending precedence. The highest
/// precedence have parentheses. The mapping function receives the opening
/// parenthesis, the value, and the closing parenthesis as arguments:
///
/// ```dart
/// builder.group().wrapper(
///     char('(').trim(), char(')').trim(), (left, value, right) => value);
/// ```
///
/// Then come the normal arithmetic operators. We are using
/// [cascade notation](https://dart.dev/guides/language/language-tour#cascade-notation)
/// to define multiple operators on the same precedence-group. The mapping
/// functions receive the terms and the parsed operator in the order they
/// appear in the parsed input:
///
/// ```dart
/// // Power is right-associative.
/// builder.group().right(char('^').trim(), (left, operator, right) => math.pow(left, right));
///
/// // Negation is a prefix operator.
/// builder.group().prefix(char('-').trim(), (operator, value) => -value);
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
/// ```
class ExpressionBuilder<T> {
  final List<Parser<T>> _primitives = [];
  final List<ExpressionGroup<T>> _groups = [];
  final SettableParser<T> _loopback = undefined();

  /// The parser for this expression builder.
  ///
  /// Can be used to loop back to this parser.
  Parser<T> get loopback => _loopback;

  /// Defines a new primitive, literal, or value [parser].
  void primitive(Parser<T> parser) => _primitives.add(parser);

  /// Creates a new group of operators that share the same priority.
  @useResult
  ExpressionGroup<T> group() {
    final group = ExpressionGroup<T>(_loopback);
    _groups.add(group);
    return group;
  }

  /// Builds the expression parser.
  @useResult
  Parser<T> build() {
    assert(_primitives.isNotEmpty, 'At least one primitive parser expected');
    final parser = _groups.fold<Parser<T>>(
      buildChoice(_primitives),
      (parser, group) => group.build(parser),
    );
    // Replace all uses of `_loopback` with `result`. Copy all parsers that
    // transitively depend on `_loopback` so repeated `build()` calls remain
    // independent without copying leaves or unresolved `ReferenceParser`s.
    final analyzer = Analyzer(parser);
    final mapping = Map<Parser, Parser>.identity();
    for (final each in analyzer.parsers) {
      if (analyzer.allChildren(each).contains(_loopback)) {
        mapping[each] = each.copy();
      }
    }
    final result = (mapping[parser] ?? parser) as Parser<T>;
    for (final copy in mapping.values) {
      for (final child in copy.children) {
        final replacement = identical(child, _loopback)
            ? result
            : mapping[child];
        if (replacement != null) {
          copy.replace(child, replacement);
        }
      }
    }
    // Also update the `_loopback` parser, just in case somebody keeps a
    // reference to it (not that anybody should do that).
    _loopback.set(result);
    return result;
  }
}
