import 'package:checks/checks.dart';
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart' hide anyOf;
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

final identifier = seq2(letter(), word().star());

void main() {
  test('linear parse produces no frames', () {
    final frames = <BacktrackFrame>[];
    final parser = backtrack(identifier, output: frames.add);
    check(parser.parse('ab123')).isSuccess;
    check(frames).isEmpty;
  });
  test('detects re-parsed shared subparser', () {
    final frames = <BacktrackFrame>[];
    final atom = word().plus().labeled('atom');
    final parser = [
      seq3(char('a'), atom, char('!')),
      seq3(char('a'), atom, char('?')),
      seq2(char('b'), atom),
    ].toChoiceParser();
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
    final parser = [
      seq2(top, char('1')),
      seq2(top, char('2')),
      seq2(top, char('3')),
      seq2(top, char('4')),
      seq3(char('a'), hot, char('1')),
      seq3(char('a'), hot, char('2')),
      seq3(char('a'), hot, char('3')),
      seq2(hot, char('4')),
      seq2(tie, char('x')),
      seq2(tie, char('y')),
      seq4(char('a'), char('b'), tie, char('1')),
      seq4(char('a'), char('b'), tie, char('2')),
    ].toChoiceParser();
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
    final parser = backtrack(
      [seq2(leaf, char('b')), leaf].toChoiceParser(),
      output: frames.add,
    );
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
}
