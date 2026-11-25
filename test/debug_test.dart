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
      check(parser.parse('ab123')).isA<Success<dynamic>>();
      check(frames).matchesInOrder([
        .it()..isProfileFrame(parser: identifier, count: 1),
        .it()..isProfileFrame(parser: identifier.children[0], count: 1),
        .it()..isProfileFrame(parser: identifier.children[1], count: 1),
        .it()..isProfileFrame(
          parser: identifier.children[1].children[0],
          count: 5,
        ),
      ]);
    });
    test('labeled', () {
      final frames = <ProfileFrame>[];
      final parser = profile(
        labeledIdentifier,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(parser.parse('ab123')).isA<Success<dynamic>>();
      check(frames).matchesInOrder([
        .it()..isProfileFrame(
          parser: labeledIdentifier.children[0],
          toString: .it()..contains('first'),
          count: 1,
        ),
        .it()..isProfileFrame(
          parser: labeledIdentifier.children[1],
          toString: .it()..contains('remaining'),
          count: 1,
        ),
      ]);
    });
    test('failure', () {
      final frames = <ProfileFrame>[];
      final parser = profile(identifier, output: frames.add);
      check(parser.parse('1')).isA<Failure>();
      check(frames).matchesInOrder([
        .it()..isProfileFrame(parser: identifier, count: 1),
        .it()..isProfileFrame(parser: identifier.children[0], count: 1),
        .it()..isProfileFrame(parser: identifier.children[1]),
        .it()..isProfileFrame(parser: identifier.children[1].children[0]),
      ]);
    });
    test('recursive', () {
      final frames = <ProfileFrame>[];
      final rec = undefined<String>();
      rec.set(
        [(char('(') & rec & char(')')).flatten(), char('a')].toChoiceParser(),
      );
      final profiled = profile(rec, output: frames.add);
      check(profiled.parse('((a))')).isSuccess(value: '((a))');
      check(frames.first.count).equals(3);
      final before = frames.first.elapsed;
      // Elapsed must be stopped when parse completes.
      check(frames.first.elapsed).equals(before);
    });
  });
  group('progress', () {
    test('success', () {
      final frames = <ProgressFrame>[];
      final parser = progress(identifier, output: frames.add);
      check(parser.parse('ab123')).isA<Success<dynamic>>();
      check(frames).matchesInOrder([
        .it()..isProgressFrame(
          parser: identifier,
          position: 0,
          toString: .it()..startsWith('* '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[0],
          position: 0,
          toString: .it()..startsWith('* '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1],
          position: 1,
          toString: .it()..startsWith('** '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1].children[0],
          position: 1,
          toString: .it()..startsWith('** '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1].children[0],
          position: 2,
          toString: .it()..startsWith('*** '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1].children[0],
          position: 3,
          toString: .it()..startsWith('**** '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1].children[0],
          position: 4,
          toString: .it()..startsWith('***** '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[1].children[0],
          position: 5,
          toString: .it()..startsWith('****** '),
        ),
      ]);
    });
    test('labeled', () {
      final frames = <ProgressFrame>[];
      final parser = progress(
        labeledIdentifier,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(parser.parse('ab123')).isA<Success<dynamic>>();
      check(frames).matchesInOrder([
        .it()..isProgressFrame(
          parser: labeledIdentifier.children[0],
          toString: .it()
            ..startsWith('* ')
            ..contains('first'),
          position: 0,
        ),
        .it()..isProgressFrame(
          parser: labeledIdentifier.children[1],
          toString: .it()
            ..startsWith('** ')
            ..contains('remaining'),
          position: 1,
        ),
      ]);
    });
    test('failure', () {
      final frames = <ProgressFrame>[];
      final parser = progress(identifier, output: frames.add);
      check(parser.parse('1')).isA<Failure>();
      check(frames).matchesInOrder([
        .it()..isProgressFrame(
          parser: identifier,
          position: 0,
          toString: .it()..startsWith('* '),
        ),
        .it()..isProgressFrame(
          parser: identifier.children[0],
          position: 0,
          toString: .it()..startsWith('* '),
        ),
      ]);
    });
  });
  group('trace', () {
    test('success', () {
      final events = <TraceEvent>[];
      final parser = trace(identifier, output: events.add);
      check(parser.parse('a')).isA<Success<dynamic>>();
      check(events).matchesInOrder([
        .it()..isTraceEvent(parser: identifier, result: null, level: 0),
        .it()..isTraceEvent(
          parser: identifier.children[0],
          result: null,
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[0],
          whichResult: .it()..isSuccess(value: 'a'),
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[1],
          result: null,
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[1].children[0],
          result: null,
          level: 2,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[1].children[0],
          whichResult: .it()..isFailure(message: 'letter or digit expected'),
          level: 2,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[1],
          whichResult: .it()..isSuccess(value: []),
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier,
          whichResult: .it()..isSuccess(),
          level: 0,
        ),
      ]);
    });
    test('labeled', () {
      final events = <TraceEvent>[];
      final parser = trace(
        labeledIdentifier,
        output: events.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(parser.parse('ab123')).isA<Success<dynamic>>();
      check(events).matchesInOrder([
        .it()..isTraceEvent(
          parser: labeledIdentifier.children[0],
          result: null,
          level: 0,
        ),
        .it()..isTraceEvent(
          parser: labeledIdentifier.children[0],
          whichResult: .it()..isSuccess(value: 'a'),
          level: 0,
        ),
        .it()..isTraceEvent(
          parser: labeledIdentifier.children[1],
          result: null,
          level: 0,
        ),
        .it()..isTraceEvent(
          parser: labeledIdentifier.children[1],
          whichResult: .it()..isSuccess(value: 'b123'.split('')),
          level: 0,
        ),
      ]);
    });
    test('failure', () {
      final events = <TraceEvent>[];
      final parser = trace(identifier, output: events.add);
      check(parser.parse('1')).isA<Failure>();
      check(events).matchesInOrder([
        .it()..isTraceEvent(parser: identifier, result: null, level: 0),
        .it()..isTraceEvent(
          parser: identifier.children[0],
          result: null,
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier.children[0],
          whichResult: .it()..isFailure(message: 'letter expected'),
          level: 1,
        ),
        .it()..isTraceEvent(
          parser: identifier,
          whichResult: .it()..isFailure(message: 'letter expected'),
          level: 0,
        ),
      ]);
    });
  });
}
