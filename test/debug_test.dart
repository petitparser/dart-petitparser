import 'package:checks/checks.dart';
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart' hide anyOf;
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

final identifier = letter() & word().star();
final labeledIdentifier =
    letter().labeled('first') & word().star().labeled('remaining');

void main() {
  group('profile', () {
    test('success', () {
      final frames = <ProfileFrame>[];
      final parser = profile(identifier, output: frames.add);
      check(parser.parse('ab123')).isSuccess;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(identifier)
          ..count.equals(1)
          ..successCount.equals(1)
          ..failureCount.equals(0),
        .it()
          ..parser.isShallowEqualTo(identifier.children[0])
          ..count.equals(1)
          ..successCount.equals(1)
          ..failureCount.equals(0),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1])
          ..count.equals(1)
          ..successCount.equals(1)
          ..failureCount.equals(0),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..count.equals(5)
          ..successCount.equals(4)
          ..failureCount.equals(1),
      ]);
    });
    test('labeled', () {
      final frames = <ProfileFrame>[];
      final parser = profile(
        labeledIdentifier,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(parser.parse('ab123')).isSuccess;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(labeledIdentifier.children[0])
          ..stringRepresentation.contains('first')
          ..count.equals(1)
          ..successCount.equals(1)
          ..failureCount.equals(0),
        .it()
          ..parser.isShallowEqualTo(labeledIdentifier.children[1])
          ..stringRepresentation.contains('remaining')
          ..count.equals(1)
          ..successCount.equals(1)
          ..failureCount.equals(0),
      ]);
    });
    test('failure', () {
      final frames = <ProfileFrame>[];
      final parser = profile(identifier, output: frames.add);
      check(parser.parse('1')).isFailure;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(identifier)
          ..count.equals(1)
          ..successCount.equals(0)
          ..failureCount.equals(1),
        .it()
          ..parser.isShallowEqualTo(identifier.children[0])
          ..count.equals(1)
          ..successCount.equals(0)
          ..failureCount.equals(1),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1])
          ..count.equals(0)
          ..successCount.equals(0)
          ..failureCount.equals(0),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..count.equals(0)
          ..successCount.equals(0)
          ..failureCount.equals(0),
      ]);
    });
    test('recursive', () {
      final frames = <ProfileFrame>[];
      final rec = undefined<String>();
      rec.set(
        [(char('(') & rec & char(')')).flatten(), char('a')].toChoiceParser(),
      );
      final profiled = profile(rec, output: frames.add);
      check(profiled.parse('((a))')).isSuccess
        ..isAtEnd
        ..value.equals('((a))');
      check(frames.first)
        ..count.equals(3)
        ..successCount.equals(3)
        ..failureCount.equals(0);
      final before = frames.first.elapsed;
      // Elapsed must be stopped when parse completes.
      check(frames.first.elapsed).equals(before);
    });
  });
  group('progress', () {
    test('success', () {
      final frames = <ProgressFrame>[];
      final parser = progress(identifier, output: frames.add);
      check(parser.parse('ab123')).isSuccess;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(identifier)
          ..position.equals(0)
          ..stringRepresentation.startsWith('* '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[0])
          ..position.equals(0)
          ..stringRepresentation.startsWith('* '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1])
          ..position.equals(1)
          ..stringRepresentation.startsWith('** '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..position.equals(1)
          ..stringRepresentation.startsWith('** '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..position.equals(2)
          ..stringRepresentation.startsWith('*** '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..position.equals(3)
          ..stringRepresentation.startsWith('**** '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..position.equals(4)
          ..stringRepresentation.startsWith('***** '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[1].children[0])
          ..position.equals(5)
          ..stringRepresentation.startsWith('****** '),
      ]);
    });
    test('labeled', () {
      final frames = <ProgressFrame>[];
      final parser = progress(
        labeledIdentifier,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(parser.parse('ab123')).isSuccess;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(labeledIdentifier.children[0])
          ..stringRepresentation.which(
            .it()
              ..startsWith('* ')
              ..contains('first'),
          )
          ..position.equals(0),
        .it()
          ..parser.isShallowEqualTo(labeledIdentifier.children[1])
          ..stringRepresentation.which(
            .it()
              ..startsWith('** ')
              ..contains('remaining'),
          )
          ..position.equals(1),
      ]);
    });
    test('failure', () {
      final frames = <ProgressFrame>[];
      final parser = progress(identifier, output: frames.add);
      check(parser.parse('1')).isFailure;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(identifier)
          ..position.equals(0)
          ..stringRepresentation.startsWith('* '),
        .it()
          ..parser.isShallowEqualTo(identifier.children[0])
          ..position.equals(0)
          ..stringRepresentation.startsWith('* '),
      ]);
    });
  });
  group('trace', () {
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
  });
}
