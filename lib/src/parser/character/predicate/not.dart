import '../predicate.dart';

class NotCharPredicate extends CharacterPredicate {
  const new(this.predicate);

  final CharacterPredicate predicate;

  @override
  bool test(int charCode) => !predicate.test(charCode);

  @override
  bool isEqualTo(CharacterPredicate other) =>
      other is NotCharPredicate && predicate.isEqualTo(other.predicate);

  @override
  int get equalHash => Object.hash(super.equalHash, predicate.equalHash);

  @override
  String toString() => '${super.toString()}($predicate)';
}
