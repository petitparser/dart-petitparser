import 'dart:async';

import 'package:checks/checks.dart';
import 'package:petitparser/core.dart';
import 'package:petitparser/parser.dart';
import 'package:petitparser/stream.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  group('chunked stream parsing', () {
    final token = char('<').seq(letter().plus()).seq(char('>')).flatten();

    test('split tokens across chunk boundaries', () async {
      final chunks = Stream.fromIterable(['<fo', 'o><ba', 'r><baz>']);
      final results = await token.parseStreamChunks(chunks).toList();
      check(results).deepEquals(['<foo>', '<bar>', '<baz>']);
    });

    test('progressive emission before stream closes', () async {
      final controller = StreamController<String>();
      final received = <String>[];
      final done = Completer<void>();
      token
          .parseStreamChunks(controller.stream)
          .listen(received.add, onDone: done.complete);

      controller.add('<fir');
      await Future<void>.delayed(Duration.zero);
      check(received).isEmpty;

      controller.add('st><sec');
      await Future<void>.delayed(Duration.zero);
      check(received).deepEquals(['<first>']);

      controller.add('ond>');
      await Future<void>.delayed(Duration.zero);
      check(received).deepEquals(['<first>', '<second>']);

      await controller.close();
      await done.future;
      check(received).deepEquals(['<first>', '<second>']);
    });

    test('choice grammar skips noise across chunk boundaries', () async {
      final parser = <Parser<String?>>[
        token,
        pattern('^<').plusString().constant(null),
      ].toChoiceParser();
      final chunks = Stream.fromIterable([
        'noise <al',
        'pha> more noise <be',
        'ta> tail',
      ]);
      final results = await parser
          .parseStreamChunks(chunks)
          .where((value) => value != null)
          .cast<String>()
          .toList();
      check(results).deepEquals(['<alpha>', '<beta>']);
    });

    test('throws on invalid syntax at EOF', () async {
      final chunks = Stream.fromIterable(['<foo>', '<broken']);
      await check(token.parseStreamChunks(chunks).toList())
          .throws<ParserException>(.it()..offset.equals(12));
    });

    test('global offset tracking', () async {
      final starts = <int>[];
      final stops = <int>[];

      final chunks = Stream.fromIterable([
        '<first>',
        '<sec',
        'ond>',
        '<third>',
      ]);
      final results = await token
          .parseStreamChunks(
            chunks,
            onMatch: (value, {required start, required stop, required buffer}) {
              starts.add(start);
              stops.add(stop);
            },
          )
          .toList();

      check(results).deepEquals(['<first>', '<second>', '<third>']);
      check(starts).deepEquals([0, 7, 15]);
      check(stops).deepEquals([7, 15, 22]);
    });

    test('explicit sink.close() drains carried data', () {
      final items = <String>[];
      final sink = token.toConverter().startChunkedConversion(
        _TestSink(items.addAll),
      );
      sink.addSlice('<foo', 0, 4, false);
      sink.addSlice('>junk', 0, 1, false);
      check(items).deepEquals(['<foo>']);
      sink.close();
      check(items).deepEquals(['<foo>']);
    });

    test('explicit sink.close() throws on incomplete token', () {
      final items = <String>[];
      final sink = token.toConverter().startChunkedConversion(
        _TestSink(items.addAll),
      );
      sink.addSlice('<foo', 0, 4, false);
      check(items).isEmpty;
      check(sink.close).throws<ParserException>();
    });

    test('empty chunked stream', () async {
      check(await token.parseStreamChunks(const Stream.empty()).toList())
          .isEmpty;
    });

    test('onError callback across chunks', () async {
      final chunks = Stream.fromIterable(['<foo>', '!broken!', '<bar>']);
      final errors = <Failure>[];
      final results = await token
          .parseStreamChunks(chunks, onError: errors.add)
          .toList();
      check(results).deepEquals(['<foo>', '<bar>']);
      check(errors).isNotEmpty;
    });

    test('failure within chunk preserves subsequent tokens', () async {
      final chunks = Stream.fromIterable(['<foo>!<bar>', '<baz>']);
      final errors = <Failure>[];
      final results = await token
          .parseStreamChunks(chunks, onError: errors.add)
          .toList();
      check(results).deepEquals(['<foo>', '<bar>', '<baz>']);
      check(errors).length.equals(1);
      check(errors.first.position).equals(5);
    });

    test('failure within chunk throws ParserException', () async {
      final chunks = Stream.fromIterable(['<foo>!<bar>', '<baz>']);
      await check(token.parseStreamChunks(chunks).toList())
          .throws<ParserException>();
    });

    test('onClose callback on chunked stream', () async {
      int? closePos;
      String? closeBuffer;
      final chunks = Stream.fromIterable(['<foo', '><bar>']);
      await token
          .parseStreamChunks(
            chunks,
            onClose: ({required position, required buffer}) {
              closePos = position;
              closeBuffer = buffer;
            },
          )
          .toList();
      check(closePos).equals(10);
      check(closeBuffer).equals('');
    });
  });

  group('power-of-two chunk splits', () {
    final parser = <Parser<String?>>[
      seq3(
        char('@'),
        letter().plus(),
        seq3(char('{'), noneOf('}').star(), char('}')),
      ).flatten(),
      pattern('^@').plusString().constant(null),
      seq2(char('@'), pattern('^a-zA-Z')).constant(null),
      seq3(
        char('@'),
        letter().plusString(),
        pattern('^a-zA-Z{'),
      ).constant(null),
    ].toChoiceParser();

    final fullInput = StringBuffer();
    for (var i = 0; i < 50; i++) {
      fullInput.write('noise $i email@domain$i.com text ');
      fullInput.write('@entry{key$i, data = "val$i"} ');
      fullInput.write('more noise $i\n');
    }
    final content = fullInput.toString();
    final expectedEntries = parser
        .parseIterable(content)
        .whereType<String>()
        .toList();

    for (var power = 0; power <= 9; power++) {
      final chunkSize = 1 << power;
      test('chunk size $chunkSize ($power-of-two)', () async {
        final chunks = <String>[];
        for (var i = 0; i < content.length; i += chunkSize) {
          final end = (i + chunkSize < content.length)
              ? i + chunkSize
              : content.length;
          chunks.add(content.substring(i, end));
        }

        final stream = Stream.fromIterable(chunks);
        final results = await parser
            .parseStreamChunks(stream)
            .where((value) => value != null)
            .cast<String>()
            .toList();
        check(results).deepEquals(expectedEntries);
      });
    }
  });

  group('stream extensions and converter', () {
    final parser = letter().plus().flatten().trim();
    final tag = seq3(char('<'), word().plus(), char('>')).flatten();

    test('parseStream', () async {
      final stream = parser.parseStream('hello world');
      check(await stream.toList()).deepEquals(['hello', 'world']);
    });

    test('toConverter and convert', () {
      final converter = parser.toConverter();
      final list = converter.convert('one two three');
      check(list).deepEquals(['one', 'two', 'three']);
    });

    test('parseStreamChunks doc example', () async {
      final chunks = Stream.fromIterable(['<al', 'pha><be', 'ta>']);
      final results = await tag.parseStreamChunks(chunks).toList();
      check(results).deepEquals(['<alpha>', '<beta>']);
    });

    test('parseWith extension on Stream<String>', () async {
      final stream = Stream.fromIterable(['<fo', 'o><ba', 'r>']);
      final results = await stream.parseWith(tag).toList();
      check(results).deepEquals(['<foo>', '<bar>']);
    });

    test('parseStream with empty input and onClose', () async {
      var closed = false;
      final stream = parser.parseStream(
        '',
        onClose: ({required position, required buffer}) {
          closed = true;
          check(position).equals(0);
        },
      );
      check(await stream.toList()).isEmpty;
      check(closed).isTrue;
    });

    test('callback typedefs are exported and usable', () async {
      final matches = <String>[];
      final errors = <Failure>[];
      int? closedAt;
      Stream<String> run({
        required ParseMatchCallback<String> onMatch,
        required ParseErrorCallback onError,
        required ParseCloseCallback onClose,
      }) => char('a').parseStreamChunks(
        Stream.fromIterable(['a!a']),
        onMatch: onMatch,
        onError: onError,
        onClose: onClose,
      );
      final results = await run(
        onMatch: (value, {required start, required stop, required buffer}) {
          matches.add('$start:$stop:$value');
        },
        onError: errors.add,
        onClose: ({required position, required buffer}) {
          closedAt = position;
        },
      ).toList();
      check(results).deepEquals(['a', 'a']);
      check(matches).deepEquals(['0:1:a', '2:3:a']);
      check(errors).length.equals(1);
      check(closedAt).equals(3);
    });
  });
}

class _TestSink<T> implements Sink<T> {
  const new(this.callback);

  final void Function(T) callback;

  @override
  void add(T data) => callback(data);

  @override
  void close() {}
}
