import 'package:checks/checks.dart';
import 'package:meta/meta.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import 'checks.dart';

/// Shared invariants for all parsers.
void checkParserInvariants<T>(Parser<T> parser) {
  test('copy', () {
    final copy = parser.copy();
    check(copy)
      ..not(.it()..identicalTo(parser))
      ..stringRepresentation.equals(parser.toString())
      ..has('runtimeType', (p) => p.runtimeType).equals(parser.runtimeType)
      ..isDeepEqualTo(parser);
    check(copy.children).pairwiseMatches(
      parser.children,
      (expected) => .it()..identicalTo(expected),
      'identical children',
    );
  });
  test('transform', () {
    final copy = transformParser(parser, <P>(parser) => parser);
    check(copy)
      ..not(.it()..identicalTo(parser))
      ..stringRepresentation.equals(parser.toString())
      ..has('runtimeType', (p) => p.runtimeType).equals(parser.runtimeType)
      ..isDeepEqualTo(parser);
    check(copy.children).pairwiseMatches(
      parser.children,
      (expected) => .it()
        ..not(.it()..identicalTo(expected))
        ..stringRepresentation.equals(expected.toString())
        ..has('runtimeType', (p) => p.runtimeType).equals(expected.runtimeType),
      'transformed children',
    );
  });
  test('isEqualTo', () {
    final copy = parser.copy();
    check(copy).isDeepEqualTo(parser);
    check(copy).isDeepEqualTo(copy);
    check(parser).isDeepEqualTo(copy);
  });
  test('replace', () {
    final copy = parser.copy();
    final replaced = <Parser>[];
    for (var i = 0; i < copy.children.length; i++) {
      final source = copy.children[i];
      final target = source.copy();
      check(source).not(.it()..identicalTo(target));
      copy.replace(source, target);
      check(copy.children[i]).identicalTo(target);
      replaced.add(target);
    }
    check(copy.children).pairwiseMatches(
      replaced,
      (expected) => .it()..identicalTo(expected),
      'replaced children',
    );
  });
  test('toString', () {
    check(parser.toString())
        .isCustomToString(name: parser.runtimeType.toString());
    if (parser case CharacterParser(predicate: final predicate)) {
      check(predicate.toString())
          .isCustomToString(name: predicate.runtimeType.toString());
    }
  });
}

/// Shared invariants for character parser variations.
@isTestGroup
void variation<P extends CharacterParser>(
  String label,
  Parser<String> parser, {
  Iterable<String> accept = const [],
  Iterable<String> reject = const [],
  String? message,
  CharacterPredicate? predicate,
  Condition<CharacterPredicate>? whichPredicate,
}) {
  group(label, () {
    checkParserInvariants(parser);
    if (accept.isNotEmpty) {
      test('accept', () {
        for (final char in accept) {
          check(parser).parse(char).isSuccess
            ..isAtEnd
            ..value.equals(char);
        }
      });
    }
    if (reject.isNotEmpty) {
      test('reject', () {
        for (final char in reject) {
          if (message != null) {
            check(parser).parse(char).isFailure
              ..isAtStart
              ..message.equals(message);
          } else {
            check(parser).parse(char).isFailure.isAtStart;
          }
        }
      });
    }
    test('empty', () {
      if (message != null) {
        check(parser).parse('').isFailure
          ..isAtStart
          ..message.equals(message);
      } else {
        check(parser).parse('').isFailure.isAtStart;
      }
    });
    test('state', () {
      final parserSubject = check(parser).isA<P>();
      if (message != null) {
        parserSubject.message.equals(message);
      }
      if (predicate != null) {
        parserSubject.predicate.isEqualToPredicate(predicate);
      }
      if (whichPredicate != null) {
        parserSubject.predicate.which(whichPredicate);
      }
    });
  });
}
