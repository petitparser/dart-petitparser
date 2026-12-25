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
      [seq3(char('('), rec, char(')')).flatten(), char('a')].toChoiceParser(),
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
}
