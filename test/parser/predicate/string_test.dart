// ignore_for_file: petitparser_tools/avoid_single_char_string

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  group('string', () {
    checkParserInvariants(string('foo'));
    test('default', () {
      final parser = string('foo');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
      check(parser).parse('Foo').isFailure
        ..isAtStart
        ..message.equals('"foo" expected');
    });
    test('message', () {
      final parser = string('foo', message: 'special expected');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('Foo').isFailure
        ..isAtStart
        ..message.equals('special expected');
    });
  });
  group('string (ignore-case)', () {
    checkParserInvariants(string('foo', ignoreCase: true));
    test('default', () {
      final parser = string('foo', ignoreCase: true);
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('FOO').isSuccess
        ..isAtEnd
        ..value.equals('FOO');
      check(parser).parse('fOo').isSuccess
        ..isAtEnd
        ..value.equals('fOo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
      check(parser).parse('foc').isFailure
        ..isAtStart
        ..message.equals('"foo" (case-insensitive) expected');
    });
    test('message', () {
      final parser = string('foo', message: 'special expected');
      check(parser).parse('foo').isSuccess
        ..isAtEnd
        ..value.equals('foo');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('f').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('fo').isFailure
        ..isAtStart
        ..message.equals('special expected');
      check(parser).parse('Foc').isFailure
        ..isAtStart
        ..message.equals('special expected');
    });
    test('ascii boundaries and non-ascii', () {
      final ascii = string('@[`{', ignoreCase: true);
      check(ascii).parse('@[`{').isSuccess
        ..isAtEnd
        ..value.equals('@[`{');
      check(ascii).parse('`{`{').isFailure.isAtStart;
      check(ascii).parse('@[@{').isFailure.isAtStart;
      final umlaut = string('ä', ignoreCase: true);
      check(umlaut).parse('ä').isSuccess
        ..isAtEnd
        ..value.equals('ä');
      check(umlaut).parse('Ä').isFailure.isAtStart;
      check(string('', ignoreCase: true)).parse('').isSuccess
        ..isAtEnd
        ..value.equals('');
      check(string('a')).not(.it()..isDeepEqualTo(string('b')));
      check(string('a', message: 'm1'))
          .not(.it()..isDeepEqualTo(string('a', message: 'm2')));
    });
  });
}
