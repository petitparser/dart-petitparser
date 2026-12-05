import 'dart:async';

import 'package:checks/checks.dart';
import 'package:petitparser/core.dart';
import 'package:petitparser/parser.dart';
import 'package:petitparser/stream.dart';
import 'package:test/scaffolding.dart';

void main() {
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
      check(errors).length.equals(1);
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
      check(errors).length.equals(1);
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
      check(firstChunkErrors).length.equals(1);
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
