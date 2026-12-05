import 'package:checks/checks.dart';
import 'package:petitparser/core.dart';
import 'package:petitparser/definition.dart';
import 'package:petitparser/indent.dart';
import 'package:petitparser/matcher.dart';
import 'package:petitparser/parser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

class IndentList extends GrammarDefinition {
  final indent = Indent();

  @override
  Parser<List<dynamic>> start() => seq4(
    ref0(newlines).optional(),
    ref0(things).optional(),
    ref0(newlines).optional(),
    endOfInput(),
  ).map4((_, things, _, _) => things ?? const []);

  Parser<List<dynamic>> things() => seq2(
    indent.same,
    ref0(object) | ref0(line),
  ).map2((_, value) => value).plus();

  Parser<Map<String, dynamic>> object() => seq2(
    ref0(key),
    ref0(block) | ref0(inline),
  ).map2((key, values) => {key: values});

  Parser<String> key() => seq4(
    pattern('^ \t\r\n:').plusString(),
    indent.parser.star(),
    char(':'),
    indent.parser.star(),
  ).map4((key, _, _, _) => key);

  Parser<List<dynamic>> block() => seq2(
    ref0(newlines),
    indent.during(ref0(things)),
  ).map2((_, things) => things);

  Parser<String> inline() => ref0(line);

  Parser<String> line() => seq2(
    ref0(newline).neg().plus().flatten(),
    ref0(newlines).optional(),
  ).map2((line, _) => line);

  Parser<void> whitespaces() => indent.parser.star();

  Parser<void> newline() => Token.newlineParser();

  Parser<void> newlines() => seq2(ref0(whitespaces), ref0(newline)).plus();
}

void main() {
  group('definition', () {
    final definition = IndentList();
    final parser = definition.build();

    tearDown(() {
      check(definition.indent.stack).isEmpty;
      check(definition.indent.current).equals('');
    });
    test('linter', () {
      check(linter(parser)).isEmpty;
    });
    test('empty', () {
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;

      check(parser).parse('\n').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;
      check(parser).parse('\n\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;
      check(parser).parse('\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;

      check(parser).parse('\n\n').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;
      check(parser).parse('\n\r\n\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;
      check(parser).parse('\r\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().isEmpty;
    });
    test('newline before', () {
      check(parser).parse('\na').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('\n\ra').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('\ra').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);

      check(parser).parse('\n\na').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('\n\r\n\ra').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('\r\ra').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
    });
    test('newline after', () {
      check(parser).parse('a\n').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('a\n\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('a\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);

      check(parser).parse('a\n\n').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('a\n\r\n\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
      check(parser).parse('a\r\r').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a']);
    });
    test('single indent', () {
      check(parser).parse('a:\n b').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b'],
          },
        ]);
      check(parser).parse('a:\n\tb').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b'],
          },
        ]);
      check(parser).parse('a:\n \tb').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b'],
          },
        ]);
      check(parser).parse('a:\n\t b').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b'],
          },
        ]);
    });
    test('same indent', () {
      check(parser).parse('a:\n b\n c').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b', 'c'],
          },
        ]);
      check(parser).parse('a:\n\tb\n\tc').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b', 'c'],
          },
        ]);
      check(parser).parse('a:\n \tb\n \tc').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b', 'c'],
          },
        ]);
      check(parser).parse('a:\n\t b\n\t c').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b', 'c'],
          },
        ]);
    });
    test('different indent', () {
      check(parser).parse('a:\n b\n\tc').isFailure.position.equals(6);
      check(parser).parse('a:\n\tb\n c').isFailure.position.equals(6);
    });
    test('missing indent', () {
      check(parser).parse('a:\nb').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a:', 'b']);
    });
    test('unexpected indent', () {
      check(parser).parse('a\n b').isFailure.position.equals(2);
    });
    test('same level', () {
      check(parser).parse('a\nb\nc').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['a', 'b', 'c']);
    });
    test('inlined values', () {
      check(parser).parse('a:1\nb: 2\nc :3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {'a': '1'},
          {'b': '2'},
          {'c': '3'},
        ]);
    });
    test('increasing', () {
      check(parser).parse('a:\n  b:\n    c').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': [
              {
                'b': ['c'],
              },
            ],
          },
        ]);
    });
    test('decreasing', () {
      check(parser).parse('a:\n\tb\nc').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          {
            'a': ['b'],
          },
          'c',
        ]);
    });
  });
  group('during', () {
    late Indent indent;

    setUp(() {
      indent = Indent();
    });

    test('success restores indentation', () {
      final inner = seq2(
        indent.same,
        char('a'),
      ).map2((indent, ch) => '$indent$ch');
      final parser = indent.during(inner);

      check(parser).parse(' a').isSuccess
        ..isAtEnd
        ..value.equals(' a');
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('failure rolls back indentation', () {
      final inner = seq2(indent.same, char('a'));
      final parser = indent.during(inner);

      check(parser).parse(' b').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('nested failure rolls back each level', () {
      final inner = indent.during(seq2(indent.same, char('b')));
      final outer = indent.during(seq2(indent.same, char('\n') & inner));

      check(outer).parse(' \n  c').isFailure
        ..position.equals(4)
        ..message.equals('"b" expected');
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('choice rollback allows alternate path', () {
      final inner1 = seq2(indent.same, char('a'));
      final inner2 = seq2(indent.same, char('b'));
      final parser = [
        indent.during(inner1),
        indent.during(inner2),
      ].toChoiceParser();

      check(parser).parse(' b').isSuccess
        ..isAtEnd
        ..value.equals((' ', 'b'));
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('linter', () {
      final parser = indent.during(seq2(indent.same, char('a')));
      check(linter(parser)).isEmpty;
    });

    test('increase failure leaves state unchanged', () {
      final inner = seq2(indent.same, char('a'));
      final parser = indent.during(inner);

      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('indented expected');
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('restores non-empty parent indentation on success', () {
      final block = indent.during(seq2(indent.same, char('b')));
      final parser = indent.during(seq2(indent.same, char('a') & block));

      check(parser).parse('  a   b').isSuccess.isAtEnd;
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('consecutive during blocks at the same level', () {
      final block1 = indent.during(seq2(indent.same, char('a')));
      final block2 = indent.during(seq2(indent.same, char('b')));
      final parser = seq2(block1, block2);

      check(parser).parse(' a b').isSuccess.isAtEnd;
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });

    test('accept (fastParseOn) on success and failure', () {
      final inner = seq2(indent.same, char('a'));
      final parser = indent.during(inner);

      check(parser.accept(' a')).isTrue;
      check(indent.current).equals('');
      check(indent.stack).isEmpty;

      check(parser.accept(' b')).isFalse;
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
    });
  });
  group('deprecated increase & decrease', () {
    test('increase and decrease manage stack', () {
      final indent = Indent();
      // ignore: deprecated_member_use_from_same_package
      final inc = indent.increase;
      // ignore: deprecated_member_use_from_same_package
      final dec = indent.decrease;
      final parser = seq4(
        inc,
        indent.same,
        char('a'),
        dec,
      ).map4((_, _, ch, _) => ch);
      check(parser).parse(' a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(indent.current).equals('');
      check(indent.stack).isEmpty;
      check(dec).parse('').isFailure.isAtStart;
    });
    test('increase fails when indentation does not increase', () {
      final indent = Indent();
      // ignore: deprecated_member_use_from_same_package
      final inc = indent.increase;
      check(inc.parse('  ')).isSuccess
        ..isAtStart
        ..value.equals('  ');
      check(indent.current).equals('  ');
      check(indent.stack).deepEquals(['']);

      check(inc).parse('  ').isFailure.isAtStart;
      check(inc).parse(' ').isFailure.isAtStart;
      check(inc).parse('\t\t\t').isFailure.isAtStart;
      check(indent.current).equals('  ');
      check(indent.stack).deepEquals(['']);
    });
  });
}
