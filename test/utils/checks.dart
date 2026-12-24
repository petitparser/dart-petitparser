import 'package:checks/checks.dart';
import 'package:checks/context.dart' hide Context;
import 'package:petitparser/debug.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart' show TestFailure;

/// Signals that the test has failed with [message].
Never fail(String message) => throw TestFailure(message);

/// Returns `true`, if assertions are enabled.
bool hasAssertionsEnabled() {
  try {
    assert(false);
    return false;
  } catch (exception) {
    return true;
  }
}

/// Extensions for assertion error checks.
extension AssertionChecks on Subject<void Function()> {
  Subject<AssertionError> throwsAssertionError({String? message}) {
    if (!hasAssertionsEnabled()) {
      throw UnsupportedError('Assertions are disabled');
    }
    final error = throws<AssertionError>();
    if (message != null) {
      error.has('message', (e) => e.message).equals(message);
    }
    return error;
  }
}

/// Extensions on [Parser] for equality checks.
extension ParserChecks<P extends Parser> on Subject<P> {
  /// Asserts that two parsers are structurally equivalent.
  void isDeepEqualTo(Parser expected) {
    context.expect(() => ['is deep equal to $expected'], (actual) {
      if (!actual.isEqualTo(expected) || !expected.isEqualTo(actual)) {
        return Rejection(which: ['is not deep equal to $expected']);
      }
      if (actual.equalHash != expected.equalHash) {
        return Rejection(
          which: [
            'has equalHash ${actual.equalHash}, '
                'expected ${expected.equalHash}',
          ],
        );
      }
      return null;
    });
  }

  /// Asserts that two parsers are equivalent ignoring children.
  void isShallowEqualTo(Parser expected) {
    context.expect(() => ['is shallow equal to $expected'], (actual) {
      if (actual.runtimeType == expected.runtimeType &&
          // ignore: invalid_use_of_protected_member
          actual.hasEqualProperties(expected) &&
          // ignore: invalid_use_of_protected_member
          expected.hasEqualProperties(actual)) {
        return null;
      }
      return Rejection(which: ['is not shallow equal to $expected']);
    });
  }
}

/// Extensions on `Parser<R>` for parse checks.
extension ParserParseChecks<R> on Subject<Parser<R>> {
  /// Parses [input] from [start], verifies consistency with `accept` and
  /// `fastParseOn`, and returns the resulting [Result].
  Subject<Result<R>> parse(String input, {int start = 0}) =>
      context.nest(() => ['parses ${literal(input)}'], (parser) {
        final result = parser.parse(input, start: start);
        final accepted = parser.accept(input, start: start);
        if (accepted != (result is Success)) {
          return Extracted.rejection(
            which: ['accept returned $accepted, inconsistent with $result'],
          );
        }
        final fast = parser.fastParseOn(input, start);
        final expectedFast = result is Success ? result.position : -1;
        if (fast != expectedFast) {
          return Extracted.rejection(
            which: ['fastParseOn returned $fast, expected $expectedFast'],
          );
        }
        if (result.buffer != input) {
          return Extracted.rejection(
            which: [
              'returned buffer ${literal(result.buffer)}, '
                  'expected ${literal(input)}',
            ],
          );
        }
        return Extracted.value(result);
      });
}

/// Extensions on [Object] for common properties.
extension ObjectChecks on Subject<Object?> {
  Subject<String> get stringRepresentation =>
      has('toString()', (object) => object.toString());
}

/// Extensions on [ParserException].
extension ParserExceptionChecks on Subject<ParserException> {
  Subject<Failure> get failure => has('failure', (error) => error.failure);
  Subject<String> get message => has('message', (error) => error.message);
  Subject<int?> get offset => has('offset', (error) => error.offset);
  Subject<dynamic> get source => has('source', (error) => error.source);
}

/// Extensions on [Token].
extension TokenChecks<R> on Subject<Token<R>> {
  Subject<R> get value => has('value', (token) => token.value);
  Subject<String> get buffer => has('buffer', (token) => token.buffer);
  Subject<int> get start => has('start', (token) => token.start);
  Subject<int> get stop => has('stop', (token) => token.stop);
  Subject<int> get length => has('length', (token) => token.length);
}

/// Extensions on [Context].
extension ContextChecks<C extends Context> on Subject<C> {
  Subject<String> get buffer => has('buffer', (c) => c.buffer);
  Subject<int> get position => has('position', (c) => c.position);

  void get isAtStart => position.equals(0);

  void get isAtEnd => context.expect(
    () => ['is at end of buffer'],
    (actual) => actual.position == actual.buffer.length
        ? null
        : Rejection(
            which: [
              'has position ${actual.position}, '
                  'expected ${actual.buffer.length}',
            ],
          ),
  );
}

/// Extensions on [Result].
extension ResultChecks<R> on Subject<Result<R>> {
  Subject<Success<R>> get isSuccess => isA<Success<R>>();
  Subject<Failure> get isFailure => isA<Failure>();
}

/// Extensions on [Success].
extension SuccessChecks<R> on Subject<Success<R>> {
  Subject<R> get value => has('value', (s) => s.value);
}

/// Extensions on [Failure].
extension FailureChecks on Subject<Failure> {
  Subject<String> get message => has('message', (f) => f.message);
}

/// Extensions on [CharacterParser].
extension CharacterParserChecks<P extends CharacterParser> on Subject<P> {
  Subject<CharacterPredicate> get predicate =>
      has('predicate', (p) => p.predicate);
  Subject<String> get message => has('message', (p) => p.message);
}

/// Extensions on [CharacterPredicate].
extension CharacterPredicateChecks<CP extends CharacterPredicate>
    on Subject<CP> {
  void isEqualToPredicate(CharacterPredicate expected) {
    context.expect(() => ['is equal to predicate $expected'], (actual) {
      if (!actual.isEqualTo(expected) || !expected.isEqualTo(actual)) {
        return Rejection(which: ['is not equal to predicate $expected']);
      }
      if (actual.equalHash != expected.equalHash) {
        return Rejection(
          which: [
            'has equalHash ${actual.equalHash}, '
                'expected ${expected.equalHash}',
          ],
        );
      }
      return null;
    });
  }
}

/// Extensions on `toString` outputs.
extension CustomToStringChecks on Subject<String> {
  void isCustomToString({
    String? name,
    String? generic,
    Iterable<String>? rest,
  }) {
    isNotEmpty;
    not(.it()..startsWith('Instance of'));
    final expected = [
      if (name != null && hasAssertionsEnabled()) name,
      if (generic != null && hasAssertionsEnabled()) generic,
      ...?rest,
    ];
    if (expected.isNotEmpty) {
      containsInOrder(expected);
    }
  }
}

/// Extensions on [Match].
extension PatternMatchChecks on Subject<Match> {
  Subject<String?> get match => has('group(0)', (m) => m.group(0));
  Subject<int> get start => has('start', (m) => m.start);
  Subject<int> get end => has('end', (m) => m.end);
  Subject<List<String?>> get groups => has(
    'groups',
    (m) => List.generate(m.groupCount, (group) => m.group(1 + group)),
  );
}

/// Extensions on [LinterRule].
extension LinterRuleChecks on Subject<LinterRule> {
  Subject<LinterType> get type => has('type', (rule) => rule.type);
  Subject<String> get title => has('title', (rule) => rule.title);
}

/// Extensions on [LinterIssue].
extension LinterIssueChecks on Subject<LinterIssue> {
  Subject<LinterRule> get rule => has('rule', (issue) => issue.rule);
  Subject<LinterType> get type => has('type', (issue) => issue.type);
  Subject<String> get title => has('title', (issue) => issue.title);
  Subject<Parser> get parser => has('parser', (issue) => issue.parser);
  Subject<String> get description =>
      has('description', (issue) => issue.description);
  Subject<List<Parser>> get related => has('related', (issue) => issue.related);
  Subject<List<int>> get indexes => has('indexes', (issue) => issue.indexes);
}

/// Extensions on [SeparatedList].
extension SeparatedListChecks<R, S> on Subject<SeparatedList<R, S>> {
  Subject<List<R>> get elements => has('elements', (list) => list.elements);
  Subject<List<S>> get separators =>
      has('separators', (list) => list.separators);
}

/// Extensions on [BacktrackFrame].
extension BacktrackFrameChecks on Subject<BacktrackFrame> {
  Subject<Parser> get parser => has('parser', (frame) => frame.parser);
  Subject<int> get count => has('count', (frame) => frame.count);
  Subject<int> get uniquePositions =>
      has('uniquePositions', (frame) => frame.uniquePositions);
  Subject<int> get duplicateCount =>
      has('duplicateCount', (frame) => frame.duplicateCount);
  Subject<int> get maxHits => has('maxHits', (frame) => frame.maxHits);
  Subject<int> get worstPosition =>
      has('worstPosition', (frame) => frame.worstPosition);
}

/// Extensions on [DiagnosticFrame].
extension DiagnosticFrameChecks on Subject<DiagnosticFrame> {
  Subject<Parser> get parser => has('parser', (frame) => frame.parser);
  Subject<Failure> get failure => has('failure', (frame) => frame.failure);
  Subject<List<Parser>> get stack => has('stack', (frame) => frame.stack);
  Subject<int> get position => has('position', (frame) => frame.position);
  Subject<({int line, int column})> get location =>
      has('location', (frame) => frame.location);
}

/// Extensions on [ProfileFrame].
extension ProfileFrameChecks on Subject<ProfileFrame> {
  Subject<Parser> get parser => has('parser', (frame) => frame.parser);
  Subject<int> get count => has('count', (frame) => frame.count);
  Subject<int> get successCount =>
      has('successCount', (frame) => frame.successCount);
  Subject<int> get failureCount =>
      has('failureCount', (frame) => frame.failureCount);
  Subject<Duration> get elapsed => has('elapsed', (frame) => frame.elapsed);
}

/// Extensions on [ProgressFrame].
extension ProgressFrameChecks on Subject<ProgressFrame> {
  Subject<Parser> get parser => has('parser', (frame) => frame.parser);
  Subject<int> get position => has('position', (frame) => frame.position);
}

/// Extensions on [TraceEvent].
extension TraceEventChecks on Subject<TraceEvent> {
  Subject<Parser> get parser => has('parser', (frame) => frame.parser);
  Subject<Result<dynamic>?> get result =>
      has('result', (frame) => frame.result);
  Subject<int> get level => has('level', (frame) => frame.level);
}

/// Extensions on [Iterable] to check a list of conditions in order.
extension IterableConditionsChecks<T> on Subject<Iterable<T>> {
  void matchesInOrder(List<Condition<T>> conditions) =>
      pairwiseMatches(conditions, (condition) => condition, 'matches');
}
