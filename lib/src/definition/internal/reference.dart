import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../../parser/utils/resolvable.dart';

// Internal implementation of a reference parser.
@internal
@immutable
final class ReferenceParser<R> extends Parser<R>
    implements ResolvableParser<R> {
  new(this.function, this.arguments, {this._resolver});

  final Function function;
  final List<Object?> arguments;
  final Parser<R> Function()? _resolver;

  @override
  Parser<R> resolve() => _resolver != null
      ? _resolver()
      : Function.apply(function, arguments) as Parser<R>;

  @override
  Result<R> parseOn(Context context) => _throwUnsupported();

  @override
  ReferenceParser<R> copy() => _throwUnsupported();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ReferenceParser || other.runtimeType != runtimeType) {
      return false;
    }
    if (function != other.function ||
        arguments.length != other.arguments.length) {
      return false;
    }
    for (var i = 0; i < arguments.length; i++) {
      final a = arguments[i], b = other.arguments[i];
      if (a is Parser &&
          a is! ReferenceParser &&
          b is Parser &&
          b is! ReferenceParser) {
        // For parsers do a deep equality check.
        if (!a.isEqualTo(b)) {
          return false;
        }
      } else {
        // For everything else just do standard equality.
        if (a != b) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  bool hasEqualProperties(ReferenceParser<R> other) =>
      super.hasEqualProperties(other) && this == other;

  @override
  int get equalHash => Object.hash(super.equalHash, hashCode);

  @override
  int get hashCode {
    var result = Object.hash(runtimeType, function);
    for (final argument in arguments) {
      result = Object.hash(
        result,
        argument is Parser && argument is! ReferenceParser
            ? argument.runtimeType
            : argument,
      );
    }
    return result;
  }

  @override
  String toString() => arguments.isEmpty
      ? '$runtimeType($function)'
      : '$runtimeType($function, $arguments)';
}

Never _throwUnsupported() =>
    throw UnsupportedError('Unsupported operation on parser reference');
