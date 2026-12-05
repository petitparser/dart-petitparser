import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/digit.dart';
import 'package:petitparser/src/parser/character/predicate/letter.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/lowercase.dart';
import 'package:petitparser/src/parser/character/predicate/not.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';
import 'package:petitparser/src/parser/character/predicate/uppercase.dart';
import 'package:petitparser/src/parser/character/predicate/whitespace.dart';
import 'package:petitparser/src/parser/character/predicate/word.dart';
import 'package:petitparser/src/reflection/internal/character_predicate.dart';
import 'package:test/scaffolding.dart';

class _CustomCharPredicate extends CharacterPredicate {
  const new();

  @override
  bool test(int charCode) => charCode == 42;

  @override
  bool isEqualTo(CharacterPredicate other) => other is _CustomCharPredicate;
}

void main() {
  test('extracts ranges for all built-in predicates', () {
    check(characterPredicateRanges(ConstantCharPredicate.any)!).length
        .equals(1);
    check(characterPredicateRanges(ConstantCharPredicate.none)!).isEmpty;
    check(characterPredicateRanges(const SingleCharPredicate(65))!).length
        .equals(1);
    check(characterPredicateRanges(const RangeCharPredicate(65, 90))!).length
        .equals(1);
    check(
      characterPredicateRanges(
        RangesCharPredicate.fromRanges(const [RangeCharPredicate(65, 90)]),
      )!,
    ).length.equals(1);
    check(
      characterPredicateRanges(
        RangesCharPredicate.fromRanges(const [
          RangeCharPredicate(65, 67),
          RangeCharPredicate(66, 68),
          RangeCharPredicate(65, 70),
          RangeCharPredicate(80, 82),
        ]),
      )!,
    ).length.equals(2);
    check(
      characterPredicateRanges(
        LookupCharPredicate.fromRanges(const [
          RangeCharPredicate(48, 50),
          RangeCharPredicate(55, 57),
        ]),
      )!,
    ).length.equals(2);
    check(characterPredicateRanges(const DigitCharPredicate())!).length
        .equals(1);
    check(characterPredicateRanges(const LowercaseCharPredicate())!).length
        .equals(1);
    check(characterPredicateRanges(const UppercaseCharPredicate())!).length
        .equals(1);
    check(characterPredicateRanges(const LetterCharPredicate())!).length
        .equals(2);
    check(characterPredicateRanges(const WordCharPredicate())!).length
        .equals(4);
    check(characterPredicateRanges(const WhitespaceCharPredicate())!).length
        .equals(11);
    check(
      characterPredicateRanges(const NotCharPredicate(DigitCharPredicate()))!,
    ).length.equals(2);
    check(
      characterPredicateRanges(
        const NotCharPredicate(ConstantCharPredicate.any),
      )!,
    ).isEmpty;
    check(
      characterPredicateRanges(
        const NotCharPredicate(ConstantCharPredicate.none),
      )!,
    ).length.equals(1);
    check(
      characterPredicateRanges(const NotCharPredicate(_CustomCharPredicate())),
    ).isNull;
    check(characterPredicateRanges(const _CustomCharPredicate())).isNull;
  });
  test('checks subsumption', () {
    check(
      characterPredicateSubsumes(
        ConstantCharPredicate.any,
        const DigitCharPredicate(),
      ),
    ).isTrue;
    check(
      characterPredicateSubsumes(
        const WordCharPredicate(),
        const DigitCharPredicate(),
      ),
    ).isTrue;
    check(
      characterPredicateSubsumes(
        const WordCharPredicate(),
        const LowercaseCharPredicate(),
      ),
    ).isTrue;
    check(
      characterPredicateSubsumes(
        const LetterCharPredicate(),
        const WordCharPredicate(),
      ),
    ).isFalse;
    check(
      characterPredicateSubsumes(
        const LowercaseCharPredicate(),
        const DigitCharPredicate(),
      ),
    ).isFalse;
    check(
      characterPredicateSubsumes(
        const RangeCharPredicate(65, 90),
        const SingleCharPredicate(97),
      ),
    ).isFalse;
    check(
      characterPredicateSubsumes(
        const DigitCharPredicate(),
        const RangeCharPredicate(48, 60),
      ),
    ).isFalse;
    check(
      characterPredicateSubsumes(
        const _CustomCharPredicate(),
        const DigitCharPredicate(),
      ),
    ).isFalse;
    check(
      characterPredicateSubsumes(
        const DigitCharPredicate(),
        const _CustomCharPredicate(),
      ),
    ).isFalse;
  });
}
