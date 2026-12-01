import '../core/result.dart';

/// Callback invoked when a match is produced during streaming or iteration.
///
/// In chunked stream parsing (`ParseDecoderSink`), [start] and [stop] are
/// global offsets from the beginning of the stream while [buffer] is only the
/// active chunk window, so do not index [buffer] with [start] or [stop].
typedef ParseMatchCallback<R> = void Function(
  R value, {
  required int start,
  required int stop,
  required String buffer,
});

/// Callback invoked when a parse failure occurs.
///
/// In chunked stream parsing (`ParseDecoderSink`), [Failure.position] is a
/// global offset from the beginning of the stream while [Failure.buffer] is
/// only the active chunk window, so do not index [Failure.buffer] with
/// [Failure.position].
typedef ParseErrorCallback = void Function(Failure failure);

/// Callback invoked when iteration or stream conversion closes.
///
/// In chunked stream parsing (`ParseDecoderSink`), [position] is the global
/// stream offset reached and [buffer] is `''` once carried data has been
/// drained.
typedef ParseCloseCallback = void Function({
  required int position,
  required String buffer,
});
