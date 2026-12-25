import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  test('copy', () {
    final input = lowercase().settable();
    final output = transformParser(input, <T>(parser) => parser);
    check<Parser>(input)
      ..not(.it()..equals(output))
      ..isDeepEqualTo(output);
    check(input.children.single).not(.it()..equals(output.children.single));
  });
  test('root', () {
    final source = lowercase();
    final input = source;
    final target = uppercase();
    final output = transformParser(
      input,
      <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
    );
    check(input)
      ..not(.it()..equals(output))
      ..not(.it()..isDeepEqualTo(output))
      ..equals(source);
    check(output).equals(target);
  });
  test('single', () {
    final source = lowercase();
    final input = source.settable();
    final target = uppercase();
    final output = transformParser(
      input,
      <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
    );
    check<Parser>(input)
      ..not(.it()..equals(output))
      ..not(.it()..isDeepEqualTo(output));
    check(input.children.single).equals(source);
    check(output.children.single).equals(target);
  });
  test('double', () {
    final source = lowercase();
    final input = seq2(source, source);
    final target = uppercase();
    final output = transformParser(
      input,
      <T>(parser) => source.isEqualTo(parser) ? target as Parser<T> : parser,
    );
    check(input)
      ..not(.it()..equals(output))
      ..not(.it()..isDeepEqualTo(output))
      ..isDeepEqualTo(seq2(source, source));
    check(input.children.first).equals(input.children.last);
    check(output).isDeepEqualTo(seq2(target, target));
    check(output.children.first).equals(output.children.last);
  });
  test('loop (existing)', () {
    final inner = failure<void>().settable();
    final outer = inner.settable().settable();
    inner.set(outer);
    final output = transformParser(outer, <T>(parser) => parser);
    check<Parser>(outer)
      ..not(.it()..equals(output))
      ..isDeepEqualTo(output);
    final inputs = allParser(outer).toSet();
    final outputs = allParser(output).toSet();
    for (final input in inputs) {
      check(outputs).not(.it()..contains(input));
    }
    for (final output in outputs) {
      check(inputs).not(.it()..contains(output));
    }
  });
  test('loop (new)', () {
    final source = lowercase();
    final input = source;
    final inner = failure<String>().settable();
    final outer = inner.settable().settable();
    inner.set(outer);
    final output = transformParser(
      input,
      <T>(parser) => source.isEqualTo(parser) ? outer as Parser<T> : parser,
    );
    check<Parser>(input)
      ..not(.it()..equals(output))
      ..not(.it()..isDeepEqualTo(output));
    check(output).isDeepEqualTo(outer);
  });
}
