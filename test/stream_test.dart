import 'dart:async';

import 'package:checks/checks.dart';
import 'package:petitparser/core.dart';
import 'package:petitparser/parser.dart';
import 'package:petitparser/stream.dart';
import 'package:test/scaffolding.dart';

void main() {
  group('parseIterable', () {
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
      check(errors.length).equals(2);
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
  });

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
          .throws<ParserException>(
            .it()..has('offset', (e) => e.offset).equals(12),
          );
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
      check(errors.length).equals(1);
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
  });

  group('ParseDecoder', () {
    final parser = letter().plus().flatten().trim();

    test('convert with slice start and end', () {
      final decoder = ParseDecoder(parser);
      check(decoder.convert('123 foo bar 456', 4, 11))
          .deepEquals(['foo', 'bar']);
    });

    test('convert with slice start only', () {
      final decoder = ParseDecoder(parser);
      check(decoder.convert('123 foo bar', 4)).deepEquals(['foo', 'bar']);
    });

    test('convert with start == end returns empty list', () {
      final decoder = ParseDecoder(parser);
      check(decoder.convert('foo bar', 3, 3)).isEmpty;
    });

    test('convert with invalid range throws RangeError', () {
      final decoder = ParseDecoder(parser);
      check(() => decoder.convert('foo', 3, 1)).throws<RangeError>();
    });

    test('convert invokes callbacks', () {
      final matches = <String>[];
      var closed = false;
      final decoder = ParseDecoder(
        parser,
        onMatch: (value, {required start, required stop, required buffer}) {
          matches.add(value);
        },
        onClose: ({required position, required buffer}) {
          closed = true;
        },
      );
      final list = decoder.convert('foo bar');
      check(list).deepEquals(['foo', 'bar']);
      check(matches).deepEquals(['foo', 'bar']);
      check(closed).isTrue;
    });

    test('convert failure without onError throws ParserException', () {
      final decoder = ParseDecoder(char('a'));
      check(() => decoder.convert('ab')).throws<ParserException>();
    });

    test('convert failure with onError callback', () {
      final errors = <Failure>[];
      final decoder = ParseDecoder(char('a'), onError: errors.add);
      final list = decoder.convert('a!a');
      check(list).deepEquals(['a', 'a']);
      check(errors.length).equals(1);
      check(errors.single.position).equals(1);
    });

    test(
      'convert and startChunkedConversion agree on nullable parser',
      () async {
        final optionalParser = char('a').optional();
        final decoder = optionalParser.toConverter();
        final syncResult = decoder.convert('a');
        final chunkedResult = await Stream.fromIterable(['a'])
            .transform(decoder)
            .expand((e) => e)
            .toList();
        check(syncResult).deepEquals(['a']);
        check(chunkedResult).deepEquals(syncResult);
      },
    );
  });

  group('ParseDecoderSink edge cases', () {
    final word = letter().plus().flatten().trim();

    test('addSlice and close on already closed sink does nothing', () {
      final items = <String>[];
      final sink = ParseDecoderSink<String>(word, _TestSink(items.addAll));
      sink.close();
      check(items).isEmpty;

      sink.addSlice('hello', 0, 5, false);
      sink.close();
      check(items).isEmpty;
    });

    test('addSlice with start == end and isLast == false is no-op', () {
      final items = <String>[];
      final sink = ParseDecoderSink<String>(word, _TestSink(items.addAll));
      sink.addSlice('abc', 1, 1, false);
      check(items).isEmpty;
      sink.addSlice('foo', 0, 3, true);
      check(items).deepEquals(['foo']);
    });

    test('addSlice with start == end and isLast == true closes sink', () {
      final items = <String>[];
      var closed = false;
      final sink = ParseDecoderSink<String>(
        word,
        _TestSink(items.addAll),
        onClose: ({required position, required buffer}) {
          closed = true;
        },
      );
      sink.addSlice('abc', 1, 1, true);
      check(closed).isTrue;
    });

    test('addSlice supports partial string range', () {
      final items = <String>[];
      final sink = ParseDecoderSink<String>(
        char('<').seq(letter().plus()).seq(char('>')).flatten(),
        _TestSink(items.addAll),
      );
      sink.addSlice('xxx<al', 3, 6, false);
      sink.addSlice('pha>yyy', 0, 4, true);
      check(items).deepEquals(['<alpha>']);
    });

    test('addSlice with invalid range throws RangeError', () {
      final sink = ParseDecoderSink<String>(word, _TestSink((_) {}));
      check(() => sink.addSlice('abc', 2, 1, false)).throws<RangeError>();
    });

    test('zero-width match in chunked stream advances position', () async {
      final opt = char('a').optional();
      final chunks = Stream.fromIterable(['a', 'b']);
      final results = await opt.parseStreamChunks(chunks).toList();
      check(results).deepEquals(['a', null]);
    });

    test('close sets closed without calling onClose when onError throws', () {
      var underlyingClosed = false;
      var closeCallbackCalled = false;
      final sink = ParseDecoderSink<String>(
        seq2(char('<'), char('>')).flatten(),
        _TrackingSink((_) {}, () => underlyingClosed = true),
        onError: (failure) => throw StateError('stop'),
        onClose: ({required position, required buffer}) {
          closeCallbackCalled = true;
        },
      );
      sink.addSlice('<', 0, 1, false);
      check(sink.close).throws<StateError>();
      check(underlyingClosed).isFalse;
      check(closeCallbackCalled).isFalse;
      sink.addSlice('<>', 0, 2, true);
      sink.close();
      check(underlyingClosed).isFalse;
    });

    test(
      'addSlice with isLast == true flushes matched items before throwing',
      () {
        final items = <String>[];
        var underlyingClosed = false;
        final sink = ParseDecoderSink<String>(
          seq2(char('<'), char('>')).flatten(),
          _TrackingSink(items.addAll, () => underlyingClosed = true),
        );
        check(() => sink.addSlice('<><', 0, 3, true)).throws<ParserException>();
        check(items).deepEquals(['<>']);
        check(underlyingClosed).isFalse;
        // Closed after isLast threw; subsequent calls are no-ops.
        sink.addSlice('<>', 0, 2, true);
        sink.close();
        check(items).deepEquals(['<>']);
        check(underlyingClosed).isFalse;
      },
    );

    test('onMatch throwing with isLast == false keeps sink open', () {
      final items = <String>[];
      var shouldThrow = true;
      final sink = ParseDecoderSink<String>(
        char('a'),
        _TestSink(items.addAll),
        onMatch: (value, {required start, required stop, required buffer}) {
          if (shouldThrow) {
            shouldThrow = false;
            throw StateError('abort');
          }
        },
      );
      check(() => sink.addSlice('a', 0, 1, false)).throws<StateError>();
      check(items).isEmpty;
      sink.addSlice('a', 0, 1, true);
      check(items).deepEquals(['a']);
    });

    test('sink.add decodes strings and closes cleanly', () {
      final items = <String>[];
      var closed = false;
      final sink = ParseDecoderSink<String>(
        char('<').seq(letter().plus()).seq(char('>')).flatten(),
        _TrackingSink(items.addAll, () => closed = true),
      );
      sink.add('<al');
      sink.add('pha><be');
      sink.add('ta>');
      sink.close();
      check(items).deepEquals(['<alpha>', '<beta>']);
      check(closed).isTrue;
    });

    test('failure offsets and position string reflect stream position across chunks', () {
      final errors = <Failure>[];
      final sink = ParseDecoderSink<String>(
        char('a'),
        _TestSink((_) {}),
        onError: errors.add,
      );
      sink.addSlice('aa', 0, 2, false);
      sink.addSlice('!a', 0, 2, true);
      check(errors.length).equals(1);
      check(errors.single.position).equals(2);
      check(errors.single.toPositionString()).equals('2');
      check(ParserException(errors.single).toString())
          .equals('ParserException[2]: "a" expected');

      final firstChunkErrors = <Failure>[];
      final firstChunkSink = ParseDecoderSink<String>(
        char('a'),
        _TestSink((_) {}),
        onError: firstChunkErrors.add,
      );
      firstChunkSink.addSlice('!a', 0, 2, true);
      check(firstChunkErrors.length).equals(1);
      check(firstChunkErrors.single.position).equals(0);
      check(firstChunkErrors.single.toPositionString()).equals('1:1');
    });

    test('surrogate pair split across chunks with unicode parser', () async {
      final chunks = Stream.fromIterable(['\uD83D', '\uDE00']);
      final results = await char(
        '😀',
        unicode: true,
      ).parseStreamChunks(chunks).toList();
      check(results).deepEquals(['😀']);
    });

    test('addSlice with start == end and isLast == true drains carry', () {
      final items = <String>[];
      final sink = ParseDecoderSink<String>(
        seq2(char('<'), char('>')).flatten(),
        _TestSink(items.addAll),
      );
      sink.addSlice('<', 0, 1, false);
      check(() => sink.addSlice('', 0, 0, true)).throws<ParserException>();
      check(items).isEmpty;
    });

    test('early stream cancellation with take', () async {
      final chunks = Stream.fromIterable(['<foo>', '<bar>', '<baz>']);
      final token = char('<').seq(letter().plus()).seq(char('>')).flatten();
      final results = await token.parseStreamChunks(chunks).take(2).toList();
      check(results).deepEquals(['<foo>', '<bar>']);
    });
  });

  group('ParseIterator and callbacks', () {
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
      check(errors.length).equals(1);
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

class _TrackingSink<T> implements Sink<T> {
  const new(this.onAdd, this.onClose);

  final void Function(T) onAdd;
  final void Function() onClose;

  @override
  void add(T data) => onAdd(data);

  @override
  void close() => onClose();
}
