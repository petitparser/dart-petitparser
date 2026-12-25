// ignore_for_file: petitparser_tools/prefer_typed_ref

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  Parser<String> numberToken() => seq3(
    char('-').optional(),
    digit().plus(),
    seq2(char('.'), digit().plus()).optional(),
  ).flatten().trim();
  Parser<num> number() => ref0(numberToken).map(num.parse);
  Parser<List<num>> numberList([String separator = ',']) =>
      ref0(number)
          .plusSeparated(separator.toParser())
          .map((list) => list.elements);
  Parser<String> token(Parser parser) => parser.flatten().trim();

  test('reference without parameters', () {
    final firstReference = ref0(number);
    final secondReference = ref0(number);
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..equals(secondReference);
  });
  test('reference with different production', () {
    final firstReference = ref0(number);
    final secondReference = ref0(numberToken);
    check<Object>(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..not(.it()..equals(secondReference));
  });
  test('reference with same parameters', () {
    final firstReference = ref1(numberList, ',');
    final secondReference = ref1(numberList, ',');
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..equals(secondReference);
  });
  test('reference with different parameters', () {
    final firstReference = ref1(numberList, ',');
    final secondReference = ref1(numberList, ';');
    check(firstReference)
      ..not(.it()..identicalTo(secondReference))
      ..not(.it()..equals(secondReference));
  });
  test('reference equality, structural equality, hashCode, and toString', () {
    final noArgA = ref0(number);
    final noArgB = ref0(number);
    check(noArgA == noArgA).isTrue;
    check<Object>(noArgA).not(.it()..equals(char('1')));
    check(noArgA.hashCode).equals(noArgB.hashCode);
    check(noArgA.toString()).contains('Closure');

    final numRef = ref0<num>(number);
    final objRef = ref0<Object>(number);
    check(numRef == objRef).isFalse;
    check(numRef.hashCode).not(.it()..equals(objRef.hashCode));

    final strArgA = ref1(numberList, ',');
    final strArgB = ref1(numberList, ',');
    final strArgC = ref1(numberList, ';');
    check(strArgA.hashCode).equals(strArgB.hashCode);
    check(strArgA.hashCode).not(.it()..equals(strArgC.hashCode));
    check(strArgA.toString()).contains('[,]');

    final parserArgA = ref1(token, digit().plus());
    final parserArgB = ref1(token, digit().plus());
    final parserArgC = ref1(token, letter().plus());
    check(parserArgA)
      ..equals(parserArgB)
      ..isDeepEqualTo(parserArgB)
      ..not(.it()..equals(parserArgC))
      ..not(.it()..isDeepEqualTo(parserArgC));
    check(parserArgA.hashCode).equals(parserArgB.hashCode);

    final refArgA = ref1(token, ref0(number));
    final refArgB = ref1(token, ref0(number));
    final refArgC = ref1(token, ref0(numberToken));
    check(refArgA)
      ..equals(refArgB)
      ..isDeepEqualTo(refArgB)
      ..not(.it()..equals(refArgC))
      ..not(.it()..isDeepEqualTo(refArgC));
    check(refArgA.hashCode).equals(refArgB.hashCode);

    final both = ref1(
      token,
      ref0(numberList).trim(),
    ).seq(ref1(token, ref0(number).trim())).end();
    final resolved = resolve(both);
    check(resolved).parse('1,2 3').isSuccess
      ..isAtEnd
      ..value.deepEquals(['1,2 ', '3']);

    Parser<String> nullable([String? value]) =>
        value?.toParser() ?? epsilonWith('none');
    check(resolve(ref1(nullable, null))).parse('').isSuccess
      ..isAtEnd
      ..value.equals('none');
    // ignore: deprecated_member_use_from_same_package
    check(resolve(ref<String>(nullable, null))).parse('').isSuccess
      ..isAtEnd
      ..value.equals('none');
  });
  test('reference unsupported methods', () {
    final reference = ref0(number);
    check(reference.copy).throws<UnsupportedError>();
    check(() => reference.parse('0')).throws<UnsupportedError>();
    check(() => reference.fastParseOn('0', 0)).throws<UnsupportedError>();
  });
  test('references typed', () {
    Parser<List<String>> f9(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
      int a8,
      int a9,
    ) => [
      a1,
      a2,
      a3,
      a4,
      a5,
      a6,
      a7,
      a8,
      a9,
    ].map((value) => value.toString().toParser()).toSequenceParser();
    Parser<List<String>> f8(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
      int a8,
    ) => ref9(f9, a1, a2, a3, a4, a5, a6, a7, a8, 9);
    Parser<List<String>> f7(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
    ) => ref8(f8, a1, a2, a3, a4, a5, a6, a7, 8);
    Parser<List<String>> f6(int a1, int a2, int a3, int a4, int a5, int a6) =>
        ref7(f7, a1, a2, a3, a4, a5, a6, 7);
    Parser<List<String>> f5(int a1, int a2, int a3, int a4, int a5) =>
        ref6(f6, a1, a2, a3, a4, a5, 6);
    Parser<List<String>> f4(int a1, int a2, int a3, int a4) =>
        ref5(f5, a1, a2, a3, a4, 5);
    Parser<List<String>> f3(int a1, int a2, int a3) => ref4(f4, a1, a2, a3, 4);
    Parser<List<String>> f2(int a1, int a2) => ref3(f3, a1, a2, 3);
    Parser<List<String>> f1(int a1) => ref2(f2, a1, 2);
    Parser<List<String>> f0() => ref1(f1, 1);
    Parser<List<String>> start() => ref0(f0);
    check(resolve(start())).parse('123456789').isSuccess
      ..isAtEnd
      ..value.deepEquals('123456789'.split(''));
  });
  test('references untyped (deprecated)', () {
    Parser<List<String>> f9(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
      int a8,
      int a9,
    ) => [
      a1,
      a2,
      a3,
      a4,
      a5,
      a6,
      a7,
      a8,
      a9,
    ].map((value) => value.toString().toParser()).toSequenceParser();
    Parser<List<String>> f8(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
      int a8,
      // ignore: deprecated_member_use_from_same_package
    ) => ref(f9, a1, a2, a3, a4, a5, a6, a7, a8, 9);
    Parser<List<String>> f7(
      int a1,
      int a2,
      int a3,
      int a4,
      int a5,
      int a6,
      int a7,
    ) =>
        // ignore: deprecated_member_use_from_same_package
        ref(f8, a1, a2, a3, a4, a5, a6, a7, 8);
    Parser<List<String>> f6(int a1, int a2, int a3, int a4, int a5, int a6) =>
        // ignore: deprecated_member_use_from_same_package
        ref(f7, a1, a2, a3, a4, a5, a6, 7);
    Parser<List<String>> f5(int a1, int a2, int a3, int a4, int a5) =>
        // ignore: deprecated_member_use_from_same_package
        ref(f6, a1, a2, a3, a4, a5, 6);
    Parser<List<String>> f4(int a1, int a2, int a3, int a4) =>
        // ignore: deprecated_member_use_from_same_package
        ref(f5, a1, a2, a3, a4, 5);
    // ignore: deprecated_member_use_from_same_package
    Parser<List<String>> f3(int a1, int a2, int a3) => ref(f4, a1, a2, a3, 4);
    // ignore: deprecated_member_use_from_same_package
    Parser<List<String>> f2(int a1, int a2) => ref(f3, a1, a2, 3);
    // ignore: deprecated_member_use_from_same_package
    Parser<List<String>> f1(int a1) => ref(f2, a1, 2);
    // ignore: deprecated_member_use_from_same_package
    Parser<List<String>> f0() => ref(f1, 1);
    // ignore: deprecated_member_use_from_same_package
    Parser<List<String>> start() => ref(f0);
    check(resolve(start())).parse('123456789').isSuccess
      ..isAtEnd
      ..value.deepEquals('123456789'.split(''));
  });
}
