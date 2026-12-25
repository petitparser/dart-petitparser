import 'package:checks/checks.dart';
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart' hide anyOf;
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

final identifier = seq2(letter(), word().star());

void main() {
  test('success', () {
    final frames = <DiagnosticFrame>[];
    final parser = diagnose(identifier, output: frames.add);
    check(parser.parse('ab123')).isSuccess;
    check(frames).isEmpty;
  });
  test('deep failure hidden by outer choice', () {
    final frames = <DiagnosticFrame>[];
    final inner = seq3(char('('), digit().plus(), char(')')).labeled('group');
    final parser = <Parser<Object?>>[
      inner,
      char('a'),
    ].toChoiceParser().labeled('root');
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
    final left = seq2(char('a'), char('b'));
    final right = seq2(char('a'), char('c'));
    final choice = [left, right].toChoiceParser();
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
    final parser = [
      seq2(
        seq2(char('a'), char('\n')).labeled('prefix'),
        char('b'),
      ).labeled('block'),
      char('z').labeled('alt'),
    ].toChoiceParser();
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
        ..stack.matchesInOrder([.it()..stringRepresentation.contains('block')])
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
}
