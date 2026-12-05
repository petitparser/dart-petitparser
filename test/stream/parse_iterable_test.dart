import 'package:checks/checks.dart';
import 'package:petitparser/core.dart';
import 'package:petitparser/parser.dart';
import 'package:petitparser/stream.dart';
import 'package:test/scaffolding.dart';

void main() {
  final word = letter().plus().flatten();

  test('contiguous tokens', () {
    final matches = <String>[];
    final starts = <int>[];
    final stops = <int>[];
    var closed = false;

    final iterable = word.parseIterable(
      'foobar',
      onMatch: (value, {required start, required stop, required buffer}) {
        matches.add(value);
        starts.add(start);
        stops.add(stop);
      },
      onClose: ({required position, required buffer}) {
        closed = true;
        check(position).equals(6);
        check(buffer).equals('foobar');
      },
    );

    check(iterable.toList()).deepEquals(['foobar']);
    check(matches).deepEquals(['foobar']);
    check(starts).deepEquals([0]);
    check(stops).deepEquals([6]);
    check(closed).isTrue;
  });

  test('contiguous multiple tokens', () {
    final token = char('<').seq(letter().plus()).seq(char('>')).flatten();
    final iterable = token.parseIterable('<foo><bar><baz>');
    check(iterable.toList()).deepEquals(['<foo>', '<bar>', '<baz>']);
  });

  test('contiguous empty input', () {
    var closed = false;
    final iterable = word.parseIterable(
      '',
      onClose: ({required position, required buffer}) {
        closed = true;
        check(position).equals(0);
        check(buffer).equals('');
      },
    );
    check(iterable.toList()).isEmpty;
    check(closed).isTrue;
  });

  test('error without onError throws ParserException', () {
    final parser = char('a');
    final iterator = parser.parseIterable('ab').iterator;
    check(iterator.moveNext()).isTrue;
    check(iterator.current).equals('a');
    check(iterator.moveNext).throws<ParserException>();
  });

  test('error resumption with try-catch', () {
    final parser = char('a');
    final iterator = parser.parseIterable('a!a?a').iterator;
    final results = <String>[];

    check(iterator.moveNext()).isTrue;
    results.add(iterator.current);

    check(iterator.moveNext).throws<ParserException>();

    check(iterator.moveNext()).isTrue;
    results.add(iterator.current);

    check(iterator.moveNext).throws<ParserException>();

    check(iterator.moveNext()).isTrue;
    results.add(iterator.current);

    check(iterator.moveNext()).isFalse;
    check(results).deepEquals(['a', 'a', 'a']);
  });

  test('error resumption with onError callback', () {
    final parser = char('a');
    final errors = <Failure>[];
    final iterable = parser.parseIterable('a!a?a', onError: errors.add);
    check(iterable.toList()).deepEquals(['a', 'a', 'a']);
    check(errors).length.equals(2);
    check(errors[0].position).equals(1);
    check(errors[1].position).equals(3);
  });

  test('zero-width match does not infinite loop', () {
    final parser = char('a').optional();
    check(parser.parseIterable('a').toList()).deepEquals(['a']);
    check(parser.parseIterable('ba').toList()).deepEquals([null, 'a']);
  });

  test('zero-width match at EOF reports position <= input.length', () {
    final parser = char('a').optional();
    int? closePos;
    final iterable = parser.parseIterable(
      'a',
      onClose: ({required position, required buffer}) {
        closePos = position;
      },
    );
    iterable.toList();
    check(closePos).equals(1);
  });

  test('zero-width epsilon match', () {
    final parser = epsilon();
    final iterable = parser.parseIterable('ab');
    check(iterable.toList()).deepEquals([null, null]);
    check(parser.parseIterable('').toList()).isEmpty;
  });

  test('moveNext after iteration is finished returns false', () {
    final parser = char('a');
    final iterator = parser.parseIterable('a').iterator;
    check(iterator.moveNext()).isTrue;
    check(iterator.current).equals('a');
    check(iterator.moveNext()).isFalse;
    check(iterator.moveNext()).isFalse;
  });

  test('moveNext on empty string calls onClose once', () {
    var closeCount = 0;
    final iterator = char('a')
        .parseIterable(
          '',
          onClose: ({required position, required buffer}) {
            closeCount++;
            check(position).equals(0);
            check(buffer).equals('');
          },
        )
        .iterator;
    check(iterator.moveNext()).isFalse;
    check(iterator.moveNext()).isFalse;
    check(closeCount).equals(1);
  });

  test('direct ParseIterator usage', () {
    final matches = <String>[];
    final iterator = ParseIterator<String>(
      char('<').seq(letter().plus()).seq(char('>')).flatten(),
      '<foo><bar>',
      onMatch: (value, {required start, required stop, required buffer}) {
        matches.add('$start:$stop:$value');
      },
    );
    final values = <String>[];
    while (iterator.moveNext()) {
      values.add(iterator.current);
    }
    check(values).deepEquals(['<foo>', '<bar>']);
    check(matches).deepEquals(['0:5:<foo>', '5:10:<bar>']);
  });
}
