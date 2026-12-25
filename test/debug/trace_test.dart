import 'package:checks/checks.dart';
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart' hide anyOf;
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

final identifier = seq2(letter(), word().star());
final labeledIdentifier = seq2(
  letter().labeled('first'),
  word().star().labeled('remaining'),
);

void main() {
  test('success', () {
    final events = <TraceEvent>[];
    final parser = trace(identifier, output: events.add);
    check(parser.parse('a')).isSuccess;
    check(events).matchesInOrder([
      .it()
        ..parser.isShallowEqualTo(identifier)
        ..result.isNull
        ..level.equals(0),
      .it()
        ..parser.isShallowEqualTo(identifier.children[0])
        ..result.isNull
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier.children[0])
        ..result.isNotNull().isSuccess.which(
          .it()
            ..isAtEnd
            ..value.equals('a'),
        )
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier.children[1])
        ..result.isNull
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier.children[1].children[0])
        ..result.isNull
        ..level.equals(2),
      .it()
        ..parser.isShallowEqualTo(identifier.children[1].children[0])
        ..result.isNotNull().isFailure.which(
          .it()
            ..position.equals(1)
            ..message.equals('letter or digit expected'),
        )
        ..level.equals(2),
      .it()
        ..parser.isShallowEqualTo(identifier.children[1])
        ..result.isNotNull().isSuccess.which(
          .it()
            ..isAtEnd
            ..value.isA<List<Object?>>().isEmpty,
        )
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier)
        ..result.isNotNull().isSuccess.isAtEnd
        ..level.equals(0),
    ]);
  });
  test('labeled', () {
    final events = <TraceEvent>[];
    final parser = trace(
      labeledIdentifier,
      output: events.add,
      predicate: (parser) => parser is LabeledParser,
    );
    check(parser.parse('ab123')).isSuccess;
    check(events).matchesInOrder([
      .it()
        ..parser.isShallowEqualTo(labeledIdentifier.children[0])
        ..result.isNull
        ..level.equals(0),
      .it()
        ..parser.isShallowEqualTo(labeledIdentifier.children[0])
        ..result.isNotNull().isSuccess.which(
          .it()
            ..position.equals(1)
            ..value.equals('a'),
        )
        ..level.equals(0),
      .it()
        ..parser.isShallowEqualTo(labeledIdentifier.children[1])
        ..result.isNull
        ..level.equals(0),
      .it()
        ..parser.isShallowEqualTo(labeledIdentifier.children[1])
        ..result.isNotNull().isSuccess.which(
          .it()
            ..isAtEnd
            ..value.isA<Iterable<Object?>>().deepEquals('b123'.split('')),
        )
        ..level.equals(0),
    ]);
  });
  test('failure', () {
    final events = <TraceEvent>[];
    final parser = trace(identifier, output: events.add);
    check(parser.parse('1')).isFailure;
    check(events).matchesInOrder([
      .it()
        ..parser.isShallowEqualTo(identifier)
        ..result.isNull
        ..level.equals(0),
      .it()
        ..parser.isShallowEqualTo(identifier.children[0])
        ..result.isNull
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier.children[0])
        ..result.isNotNull().isFailure.which(
          .it()
            ..isAtStart
            ..message.equals('letter expected'),
        )
        ..level.equals(1),
      .it()
        ..parser.isShallowEqualTo(identifier)
        ..result.isNotNull().isFailure.which(
          .it()
            ..isAtStart
            ..message.equals('letter expected'),
        )
        ..level.equals(0),
    ]);
  });
}
