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
}
