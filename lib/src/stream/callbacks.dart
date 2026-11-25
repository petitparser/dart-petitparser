import '../core/result.dart';

/// Callback invoked when a match is produced during streaming or iteration.
///
/// In chunked stream parsing, [start] and [stop] are global offsets in the
/// stream, while [buffer] is the active chunk window.
typedef ParseMatchCallback<R> = void Function(
  R value, {
  required int start,
  required int stop,
  required String buffer,
});

/// Callback invoked when a parse failure occurs in contiguous mode.
///
/// In chunked stream parsing, [Failure.position] is a global offset in the
/// stream, while [Failure.buffer] is the active chunk window.
typedef ParseErrorCallback = void Function(Failure failure);

/// Callback invoked when iteration or stream conversion closes.
///
/// In chunked stream parsing, [position] is the global stream offset reached
/// and [buffer] is `''` once all carried data has been drained.
typedef ParseCloseCallback = void Function({
  required int position,
  required String buffer,
});
