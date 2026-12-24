import 'package:meta/meta.dart';

import '../../core/parser.dart';
import '../../parser/predicate/character.dart';
import '../../parser/predicate/string.dart';
import '../../parser/utils/labeled.dart';
import '../../parser/utils/resolvable.dart';
import 'reference.dart';

final _vmFunctionPattern = RegExp(r"from Function '([^']+)':");
final _jsFunctionPattern = RegExp(
  r"^Closure '([^']+)'(?: of Instance of '[^']+')?$",
);
final _lineBreakPattern = RegExp(r'[\r\n]+');
final _nameSuffixPattern = RegExp(r'(?:@|\$)\d+$');
final _jsAnonymousClosurePattern = RegExp(r'__closure\d*$');

const _maxArgumentLength = 24;
const _maxLabelLength = 64;

/// Derives a readable label for [parser] when it is a [ReferenceParser] whose
/// function name can be extracted from the runtime representation.
@internal
String? defaultReferenceLabel(ResolvableParser<dynamic> parser) =>
    parser is ReferenceParser ? _formatReferenceLabel(parser) : null;

String? _formatReferenceLabel(
  ReferenceParser<dynamic> parser, {
  int depth = 0,
}) {
  final name = _extractFunctionName(parser.function);
  if (name == null) return null;
  final arguments = parser.arguments;
  if (arguments.isEmpty) return name;
  final formatted = [
    for (final argument in arguments) _formatArgument(argument, depth: depth),
  ];
  final label = '$name(${formatted.join(', ')})';
  return label.length > _maxLabelLength
      ? '${label.substring(0, _maxLabelLength - 3)}...'
      : label;
}

String? _extractFunctionName(Function function) {
  final description = function.toString();
  final raw =
      _vmFunctionPattern.firstMatch(description)?.group(1) ??
      _jsFunctionPattern.firstMatch(description)?.group(1);
  if (raw == null || _jsAnonymousClosurePattern.hasMatch(raw)) return null;
  return raw.replaceFirst(_nameSuffixPattern, '');
}

String _formatArgument(Object? argument, {int depth = 0}) {
  if (argument == null || argument is num || argument is bool) {
    return '$argument';
  }
  if (argument is String) {
    return _formatString(argument);
  }
  if (argument is LabeledParser) {
    return argument.label;
  }
  if (argument is ReferenceParser) {
    return depth < 2
        ? (_formatReferenceLabel(argument, depth: depth + 1) ?? 'ref')
        : 'ref';
  }
  if (argument is StringParser) {
    return _formatString(argument.literal);
  }
  if (argument is CharacterParser) {
    return _truncate(argument.message, _maxArgumentLength);
  }
  if (argument is Parser) {
    return '${argument.runtimeType}';
  }
  final singleLine = '$argument'.replaceAll(_lineBreakPattern, ' ');
  return _truncate(singleLine, _maxArgumentLength);
}

String _formatString(String value) {
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
  return '"${_truncate(escaped, _maxArgumentLength)}"';
}

String _truncate(String value, int maxLength) => value.length > maxLength
    ? '${value.substring(0, maxLength - 3)}...'
    : value;
