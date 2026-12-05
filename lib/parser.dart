/// Standard parser primitives, combinators, actions, and repeaters.
///
/// This library supplies the composable building blocks for authoring
/// scannerless parsing expression grammars (PEGs) in plain Dart:
///
/// - **Character and string predicates**: match individual UTF-16 code units,
///   Unicode code points, character ranges and classes, literal strings, and
///   Dart [Pattern]s, with optional case-insensitive matching.
/// - **Combinators**: compose parsers via ordered choice, strongly typed
///   record sequences, optionality, positive and negative lookahead, delimiter
///   skipping, and mutable placeholders for localized recursion.
/// - **Repeaters**: match possessive, greedy, lazy, separated, and
///   allocation-free string-collecting repetitions.
/// - **Actions**: transform, flatten, tokenize, trim, filter, and map matched
///   values inline during parsing while keeping pure callbacks eligible for
///   fast-path execution.
/// - **Boundary and control parsers**: anchor end-of-input, match newlines
///   across platforms, capture offsets, attach debug labels, or explicitly
///   succeed or fail.
///
/// Because PetitParser follows PEG semantics, ordered choices commit to the
/// first matching branch (declare longer or more specific prefixes before
/// shorter ones), parsers match prefixes unless anchored with `.end()`, and
/// repeated delegates must consume input on success to guarantee termination.
library;

export 'src/core/parser.dart';
export 'src/parser/action/cast.dart';
export 'src/parser/action/cast_list.dart';
export 'src/parser/action/constant.dart';
export 'src/parser/action/continuation.dart';
export 'src/parser/action/flatten.dart';
export 'src/parser/action/map.dart';
export 'src/parser/action/permute.dart';
export 'src/parser/action/pick.dart';
export 'src/parser/action/token.dart';
export 'src/parser/action/trim.dart';
export 'src/parser/action/where.dart';
export 'src/parser/character/any.dart';
export 'src/parser/character/any_of.dart';
export 'src/parser/character/char.dart';
export 'src/parser/character/digit.dart';
export 'src/parser/character/letter.dart';
export 'src/parser/character/lowercase.dart';
export 'src/parser/character/none_of.dart';
export 'src/parser/character/pattern.dart';
export 'src/parser/character/predicate.dart';
export 'src/parser/character/range.dart';
export 'src/parser/character/uppercase.dart';
export 'src/parser/character/whitespace.dart';
export 'src/parser/character/word.dart';
export 'src/parser/combinator/and.dart';
export 'src/parser/combinator/choice.dart';
export 'src/parser/combinator/delegate.dart';
export 'src/parser/combinator/list.dart';
export 'src/parser/combinator/not.dart';
export 'src/parser/combinator/optional.dart';
export 'src/parser/combinator/sequence.dart';
export 'src/parser/combinator/settable.dart';
export 'src/parser/combinator/skip.dart';
export 'src/parser/misc/end.dart';
export 'src/parser/misc/epsilon.dart';
export 'src/parser/misc/failure.dart';
export 'src/parser/misc/label.dart';
export 'src/parser/misc/newline.dart';
export 'src/parser/misc/position.dart';
export 'src/parser/predicate/character.dart';
export 'src/parser/predicate/converter.dart';
export 'src/parser/predicate/pattern.dart';
export 'src/parser/predicate/predicate.dart';
export 'src/parser/predicate/single_character.dart';
export 'src/parser/predicate/string.dart';
export 'src/parser/predicate/unicode_character.dart';
export 'src/parser/repeater/character.dart';
export 'src/parser/repeater/greedy.dart';
export 'src/parser/repeater/lazy.dart';
export 'src/parser/repeater/limited.dart';
export 'src/parser/repeater/possessive.dart';
export 'src/parser/repeater/repeating.dart';
export 'src/parser/repeater/separated.dart';
export 'src/parser/repeater/unbounded.dart';
export 'src/parser/utils/failure_joiner.dart';
export 'src/parser/utils/labeled.dart';
export 'src/parser/utils/resolvable.dart';
export 'src/parser/utils/separated_list.dart';
export 'src/parser/utils/sequential.dart';
