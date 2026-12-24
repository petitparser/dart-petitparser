import 'package:meta/meta.dart';

/// Abstract class for character predicates.
@immutable
abstract class CharacterPredicate {
  /// Constructs a [CharacterPredicate].
  const new();

  /// Tests if the [charCode] satisfies the predicate.
  bool test(int charCode);

  /// Compares the predicate and [other] for equality.
  bool isEqualTo(CharacterPredicate other);

  /// Returns a hash code consistent with [isEqualTo].
  ///
  /// Whenever `a.isEqualTo(b)` is `true`, `a.equalHash == b.equalHash` must
  /// hold. Subclasses may override this getter (combining `super.equalHash`
  /// with their state) to improve hash distribution.
  @mustCallSuper
  int get equalHash => runtimeType.hashCode;

  @override
  String toString() => '$runtimeType';
}
