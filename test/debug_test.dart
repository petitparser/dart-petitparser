import 'package:checks/checks.dart';
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart' hide anyOf;
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

final identifier = letter() & word().star();
final labeledIdentifier =
    letter().labeled('first') & word().star().labeled('remaining');

void main() {
  group('backtrack', () {
    test('linear parse produces no frames', () {
      final frames = <BacktrackFrame>[];
      final parser = backtrack(identifier, output: frames.add);
      check(parser.parse('ab123')).isSuccess;
      check(frames).isEmpty;
    });
    test('detects re-parsed shared subparser', () {
      final frames = <BacktrackFrame>[];
      final atom = word().plus().labeled('atom');
      final parser =
          (char('a') & atom & char('!')) |
          (char('a') & atom & char('?')) |
          (char('b') & atom);
      final instrumented = backtrack(parser, output: frames.add);
      check(instrumented.parse('a12?')).isSuccess;
      check(frames.first)
        ..parser.isShallowEqualTo(word())
        ..count.equals(6)
        ..uniquePositions.equals(3)
        ..duplicateCount.equals(3)
        ..maxHits.equals(2);
      final atomFrame = frames.singleWhere(
        (frame) => frame.parser is LabeledParser,
      );
      check(atomFrame)
        ..parser.isShallowEqualTo(atom)
        ..count.equals(2)
        ..uniquePositions.equals(1)
        ..duplicateCount.equals(1)
        ..maxHits.equals(2)
        ..worstPosition.equals(1)
        ..stringRepresentation.contains('2\t1\t1\t2@1');
    });
    test('sorts by duplicateCount then maxHits with predicate', () {
      final frames = <BacktrackFrame>[];
      final hot = char('b').labeled('hot');
      final tie = char('a').labeled('tie');
      final top = char('z').labeled('top');
      // Input 'ab!' exercises:
      // - 'top' at pos 0 (x4) -> count: 4, unique: 1, dup: 3, maxHits: 4
      // - 'hot' at pos 1 (x3) and pos 0 (x1) -> count: 4, unique: 2, dup: 2, maxHits: 3
      // - 'tie' at pos 0 (x2) and pos 2 (x2) -> count: 4, unique: 2, dup: 2, maxHits: 2
      final parser =
          top & char('1') |
          top & char('2') |
          top & char('3') |
          top & char('4') |
          (char('a') & hot & char('1')) |
          (char('a') & hot & char('2')) |
          (char('a') & hot & char('3')) |
          (hot & char('4')) |
          (tie & char('x')) |
          (tie & char('y')) |
          (char('a') & char('b') & tie & char('1')) |
          (char('a') & char('b') & tie & char('2'));
      final instrumented = backtrack(
        parser,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(instrumented.parse('ab!')).isFailure;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(top)
          ..count.equals(4)
          ..uniquePositions.equals(1)
          ..duplicateCount.equals(3)
          ..maxHits.equals(4)
          ..worstPosition.equals(0),
        .it()
          ..parser.isShallowEqualTo(hot)
          ..count.equals(4)
          ..uniquePositions.equals(2)
          ..duplicateCount.equals(2)
          ..maxHits.equals(3)
          ..worstPosition.equals(1),
        .it()
          ..parser.isShallowEqualTo(tie)
          ..count.equals(4)
          ..uniquePositions.equals(2)
          ..duplicateCount.equals(2)
          ..maxHits.equals(2)
          ..worstPosition.equals(0),
      ]);
    });
    test('resets between parses', () {
      final frames = <BacktrackFrame>[];
      final leaf = char('a');
      final parser = backtrack((leaf & char('b')) | leaf, output: frames.add);
      check(parser.parse('a')).isSuccess;
      check(frames).length.equals(1);
      check(frames.single.duplicateCount).equals(1);
      frames.clear();
      check(parser.parse('a')).isSuccess;
      check(frames).length.equals(1);
      check(frames.single)
        ..count.equals(2)
        ..duplicateCount.equals(1);
    });
  });
  group('diagnose', () {
    test('success', () {
      final frames = <DiagnosticFrame>[];
      final parser = diagnose(identifier, output: frames.add);
      check(parser.parse('ab123')).isSuccess;
      check(frames).isEmpty;
    });
    test('deep failure hidden by outer choice', () {
      final frames = <DiagnosticFrame>[];
      final inner = (char('(') & digit().plus() & char(')')).labeled('group');
      final parser = (inner | char('a')).labeled('root');
      final instrumented = diagnose(parser, output: frames.add);
      final result = instrumented.parse('(12x)');
      check(result).isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(digit())
          ..position.equals(3)
          ..location.equals((line: 1, column: 4))
          ..failure.which(
            .it()
              ..position.equals(3)
              ..message.equals('digit expected'),
          )
          ..stack.matchesInOrder([
            .it()..isShallowEqualTo(parser),
            .it()..isShallowEqualTo(parser.children[0]),
            .it()..isShallowEqualTo(inner),
            .it()..isShallowEqualTo(inner.children[0]),
            .it()..isShallowEqualTo(inner.children[0].children[1]),
            .it()..isShallowEqualTo(digit()),
          ]),
        .it()
          ..parser.isShallowEqualTo(char(')'))
          ..position.equals(3)
          ..location.equals((line: 1, column: 4))
          ..failure.which(
            .it()
              ..position.equals(3)
              ..message.equals('")" expected'),
          )
          ..stack.matchesInOrder([
            .it()..isShallowEqualTo(parser),
            .it()..isShallowEqualTo(parser.children[0]),
            .it()..isShallowEqualTo(inner),
            .it()..isShallowEqualTo(inner.children[0]),
            .it()..isShallowEqualTo(char(')')),
          ])
          ..stringRepresentation.which(
            .it()
              ..startsWith('1:4: ")" expected (')
              ..contains('root')
              ..contains('group'),
          ),
      ]);
    });
    test('multiple failures at farthest position', () {
      final frames = <DiagnosticFrame>[];
      final left = char('a') & char('b');
      final right = char('a') & char('c');
      final choice = left | right;
      final parser = choice.end();
      final instrumented = diagnose(parser, output: frames.add);
      check(instrumented.parse('ax')).isFailure;
      check(frames).matchesInOrder([
        .it()
          ..parser.isShallowEqualTo(char('b'))
          ..position.equals(1)
          ..failure.message.equals('"b" expected')
          ..stack.matchesInOrder([
            .it()..isShallowEqualTo(parser),
            .it()..isShallowEqualTo(choice),
            .it()..isShallowEqualTo(left),
            .it()..isShallowEqualTo(char('b')),
          ]),
        .it()
          ..parser.isShallowEqualTo(char('c'))
          ..position.equals(1)
          ..failure.message.equals('"c" expected')
          ..stack.matchesInOrder([
            .it()..isShallowEqualTo(parser),
            .it()..isShallowEqualTo(choice),
            .it()..isShallowEqualTo(right),
            .it()..isShallowEqualTo(char('c')),
          ]),
      ]);
    });
    test('labeled predicate', () {
      final frames = <DiagnosticFrame>[];
      final parser =
          ((char('a') & char('\n')).labeled('prefix') & char('b')).labeled(
            'block',
          ) |
          char('z').labeled('alt');
      final instrumented = diagnose(
        parser,
        output: frames.add,
        predicate: (parser) => parser is LabeledParser,
      );
      check(instrumented.parse('a\nx')).isFailure;
      check(frames).matchesInOrder([
        .it()
          ..position.equals(2)
          ..location.equals((line: 2, column: 1))
          ..stack.matchesInOrder([
            .it()..stringRepresentation.contains('block'),
          ])
          ..stringRepresentation.startsWith('2:1: "b" expected'),
      ]);
    });
    test('resets between parses', () {
      final frames = <DiagnosticFrame>[];
      final parser = diagnose(
        char('a') & char('b') & char('c'),
        output: frames.add,
      );
      check(parser.parse('abx')).isFailure;
      check(frames).length.equals(1);
      check(frames.single.position).equals(2);
      frames.clear();
      check(parser.parse('ax')).isFailure;
      check(frames).length.equals(1);
      check(frames.single.position).equals(1);
    });
  });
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
