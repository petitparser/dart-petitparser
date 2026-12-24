import '../predicate.dart';

class SingleCharPredicate extends CharacterPredicate {
  const new(this.charCode);

  final int charCode;

  @override
  bool test(int charCode) => identical(this.charCode, charCode);

  @override
  bool isEqualTo(CharacterPredicate other) =>
      other is SingleCharPredicate && charCode == other.charCode;

  @override
  int get equalHash => Object.hash(super.equalHash, charCode);

  @override
  String toString() => '${super.toString()}($charCode)';
}
