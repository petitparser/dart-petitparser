import 'dart:io';

/// Number of parsers that can be combined.
const min = 2;
const max = 9;

/// Returns the implementation file for the given sequence [index].
File implementationFile(int index) =>
    File('lib/src/parser/combinator/generated/sequence_$index.dart');

/// Test file.
final testFile = File('test/generated/sequence_test.dart');

/// Formats and cleans up a Dart file.
Future<void> format(File file) async =>
    Process.run(Platform.resolvedExecutable, ['format', file.absolute.path]);

/// Generates variable names with [prefix].
List<String> generateValues(String prefix, int count) =>
    List.generate(count, (index) => '$prefix${index + 1}');

/// Writes the auto-generated code header to [out].
void generateWarning(StringSink out) {
  out.writeln('// AUTO-GENERATED CODE: DO NOT EDIT');
  out.writeln();
}

Future<void> generateImplementation(int index) async {
  final file = implementationFile(index);
  final out = file.openWrite();
  final parserNames = generateValues('parser', index);
  final resultTypes = generateValues('R', index);
  final resultNames = generateValues('result', index);
  final valueTypes = generateValues('T', index);
  final valueNames = generateValues('\$', index);
  final characters = List.generate(
    index,
    (i) => String.fromCharCode('a'.codeUnitAt(0) + i),
  );

  generateWarning(out);
  out.writeln('import \'package:meta/meta.dart\';');
  out.writeln();
  out.writeln('import \'../../../core/context.dart\';');
  out.writeln('import \'../../../core/parser.dart\';');
  out.writeln('import \'../../../core/result.dart\';');
  out.writeln('import \'../../../shared/pragma.dart\';');
  out.writeln('import \'../../action/map.dart\';');
  out.writeln('import \'../../utils/sequential.dart\';');
  if (index < max) {
    out.writeln('import \'sequence_${index + 1}.dart\';');
  }
  out.writeln();

  // Constructor function.
  out.writeln(
    '/// Creates a [Parser] that consumes the $index parsers passed '
    'as arguments in ',
  );
  out.writeln(
    '/// sequence and returns a [Record] with the $index positional '
    'parse results.',
  );
  out.writeln('///');
  out.writeln('/// For example,');
  out.writeln(
    '/// the parser `seq$index('
    '${characters.map((char) => 'char(\'$char\')').join(', ')})`',
  );
  out.writeln(
    '/// returns `('
    '${characters.map((char) => '\'$char\'').join(', ')})`',
  );
  out.writeln('/// for the input `\'${characters.join()}\'`.');
  out.writeln('@useResult');
  out.writeln(
    'Parser<(${resultTypes.join(', ')})> '
    'seq$index<${resultTypes.join(', ')}>('
    '${[for (var i = 0; i < index; i++) 'Parser<${resultTypes[i]}> ${parserNames[i]}'].join(', ')}'
    ') => ',
  );
  out.writeln(
    'SequenceParser$index<${resultTypes.join(', ')}>('
    '${parserNames.join(', ')});',
  );
  out.writeln();

  // Converter extension.
  out.writeln('/// Extension on a [Record] with $index positional [Parser]s.');
  out.writeln(
    'extension RecordOfParsersExtension$index'
    '<${resultTypes.join(', ')}> on '
    '(${resultTypes.map((type) => 'Parser<$type>').join(', ')}) {',
  );
  out.writeln(
    '/// Converts a [Record] of $index positional parsers to a '
    '[Parser] that runs the',
  );
  out.writeln(
    '/// parsers in sequence and returns a [Record] with $index '
    'positional parse results.',
  );
  out.writeln('///');
  out.writeln('/// For example,');
  out.writeln(
    '/// the parser `('
    '${characters.map((char) => 'char(\'$char\')').join(', ')})'
    '.toSequenceParser()`',
  );
  out.writeln(
    '/// returns `('
    '${characters.map((char) => '\'$char\'').join(', ')})`',
  );
  out.writeln('/// for the input `\'${characters.join()}\'`.');
  out.writeln('@useResult');
  out.writeln('Parser<(${resultTypes.join(', ')})> toSequenceParser() => ');
  out.writeln(
    'SequenceParser$index<${resultTypes.join(', ')}>('
    '${valueNames.join(', ')});',
  );
  out.writeln('}');
  out.writeln();

  // Parser implementation.
  out.writeln(
    '/// A parser that consumes a sequence of $index parsers and '
    'returns a [Record] with ',
  );
  out.writeln('/// $index positional parse results.');
  out.writeln(
    'class SequenceParser$index<${resultTypes.join(', ')}> '
    'extends Parser<(${resultTypes.join(', ')})> '
    'implements SequentialParser {',
  );
  out.writeln(
    '/// Constructs a [SequenceParser$index] from the given parsers.',
  );
  out.writeln(
    'new('
    '${parserNames.map((each) => 'this.$each').join(', ')});',
  );
  out.writeln();
  const ordinals = [
    'first',
    'second',
    'third',
    'fourth',
    'fifth',
    'sixth',
    'seventh',
    'eighth',
    'ninth',
  ];
  for (var i = 0; i < index; i++) {
    out.writeln('/// The ${ordinals[i]} parser in this sequence.');
    out.writeln('Parser<${resultTypes[i]}> ${parserNames[i]};');
  }
  out.writeln();
  out.writeln('@override');
  out.writeln(
    'Result<(${resultTypes.join(', ')})> '
    'parseOn(Context context) {',
  );
  for (var i = 0; i < index; i++) {
    out.writeln(
      'final ${resultNames[i]} = ${parserNames[i]}'
      '.parseOn(${i == 0 ? 'context' : resultNames[i - 1]});',
    );
    out.writeln(
      'if (${resultNames[i]} is Failure) '
      'return ${resultNames[i]};',
    );
  }
  out.writeln(
    'return ${resultNames[index - 1]}.success('
    '(${resultNames.map((each) => '$each.value').join(', ')}));',
  );
  out.writeln('}');
  out.writeln();
  out.writeln('@override');
  out.writeln('int fastParseOn(String buffer, int position) {');
  for (var i = 0; i < index; i++) {
    out.writeln('position = ${parserNames[i]}.fastParseOn(buffer, position);');
    out.writeln('if (position < 0) return -1;');
  }
  out.writeln('return position;');
  out.writeln('}');
  out.writeln();
  out.writeln('@override');
  out.writeln('List<Parser> get children => [${parserNames.join(', ')}];');
  out.writeln();
  out.writeln('@override');
  out.writeln('void replace(Parser source, Parser target) {');
  out.writeln('super.replace(source, target);');
  for (var i = 0; i < index; i++) {
    out.writeln(
      'if (${parserNames[i]} == source) '
      '${parserNames[i]} = target as Parser<${resultTypes[i]}>;',
    );
  }
  out.writeln('}');
  out.writeln();
  out.writeln('@override');
  out.writeln(
    'SequenceParser$index<${resultTypes.join(', ')}> copy() => '
    'SequenceParser$index<${resultTypes.join(', ')}>'
    '(${parserNames.join(', ')});',
  );

  if (index < max) {
    final nextIndex = index + 1;
    final nextType = 'R$nextIndex';
    final allResultTypes = [...resultTypes, nextType].join(', ');
    final nextChar = String.fromCharCode('a'.codeUnitAt(0) + index);
    final allChars = [...characters, nextChar];

    out.writeln();
    out.writeln(
      '  /// Returns a parser that consumes the receiver followed by [other] in',
    );
    out.writeln(
      '  /// sequence and returns a [SequenceParser$nextIndex] with the $nextIndex positional',
    );
    out.writeln('  /// parse results.');
    out.writeln('  ///');
    out.writeln(
      '  /// Flattens into a strictly typed [Record] with $nextIndex elements, preserving',
    );
    out.writeln('  /// static type information.');
    out.writeln('  ///');
    out.writeln('  /// For example,');
    out.writeln(
      '  /// the parser `${characters.map((c) => 'char(\'$c\')').reduce((a, b) => '$a.then($b)')}.then(char(\'$nextChar\'))`',
    );
    out.writeln(
      '  /// returns `(${allChars.map((c) => '\'$c\'').join(', ')})`',
    );
    out.writeln('  /// for the input `\'${allChars.join()}\'`.');
    out.writeln('  @useResult');
    out.writeln(
      '  SequenceParser$nextIndex<$allResultTypes> then<$nextType>(Parser<$nextType> other) => '
      'SequenceParser$nextIndex<$allResultTypes>(${parserNames.join(', ')}, other);',
    );
  }
  out.writeln('}');
  out.writeln();

  // Extension on a [Record] with values.
  out.writeln('/// Extension on a [Record] with $index positional values.');
  out.writeln(
    'extension RecordOfValuesExtension$index<${valueTypes.join(', ')}> on '
    '(${valueTypes.join(', ')}) {',
  );
  out.writeln(
    '/// Converts this [Record] with $index positional values to '
    'a new type [R] using',
  );
  out.writeln('/// the provided [callback] with $index positional arguments.');
  out.writeln('@preferInline');
  out.writeln(
    'R map<R>(R Function(${valueTypes.join(', ')}) callback) => '
    'callback(${valueNames.join(', ')});',
  );
  out.writeln('}');
  out.writeln();

  // Extension on a [Parser] producing a [Record] of values.
  out.writeln(
    '/// Extension on a [Parser] producing a [Record] of $index '
    'positional values.',
  );
  out.writeln(
    'extension RecordParserExtension$index<${valueTypes.join(', ')}>'
    ' on Parser<(${valueTypes.join(', ')})> {',
  );
  out.writeln(
    '/// Maps a parsed [Record] to [R] using the provided '
    '[callback].',
  );
  out.writeln('///');
  out.writeln('/// See [MapParserExtension.map] for details.');
  out.writeln('@useResult');
  out.writeln(
    'Parser<R> map$index<R>('
    'R Function(${valueTypes.join(', ')}) callback, '
    '{bool hasSideEffects = false}) => '
    'map((record) => record.map(callback), hasSideEffects: hasSideEffects);',
  );
  out.writeln('}');
  out.writeln();

  await out.close();
  await format(file);
}

Future<void> generateTest() async {
  final file = testFile;
  final out = file.openWrite();
  generateWarning(out);
  out.writeln('import \'package:checks/checks.dart\';');
  out.writeln('import \'package:petitparser/petitparser.dart\';');
  out.writeln('import \'package:test/scaffolding.dart\';');
  out.writeln();
  out.writeln('import \'../utils/assertions.dart\';');
  out.writeln('import \'../utils/checks.dart\';');
  out.writeln();
  out.writeln('void main() {');
  for (var i = min; i <= max; i++) {
    final chars = List.generate(
      i,
      (i) => String.fromCharCode('a'.codeUnitAt(0) + i),
    );
    final string = chars.join();

    out.writeln('group(\'seq$i\', () {');
    out.writeln(
      'final parser = seq$i('
      '${chars.map((each) => 'char(\'$each\')').join(', ')});',
    );
    out.writeln(
      'const record = ('
      '${chars.map((each) => '\'$each\'').join(', ')});',
    );
    out.writeln('checkParserInvariants(parser);');
    out.writeln('test(\'success\', () {');
    out.writeln(
      'check(parser).parse(\'$string\').isSuccess'
      '..isAtEnd'
      '..value.equals(record);',
    );
    out.writeln(
      'check(parser).parse(\'$string*\').isSuccess'
      '..position.equals($i)'
      '..value.equals(record);',
    );
    out.writeln('});');
    for (var j = 0; j < i; j++) {
      final positionCheck = j == 0 ? '..isAtStart' : '..position.equals($j)';
      out.writeln('test(\'failure at $j\', () {');
      out.writeln(
        'check(parser).parse(\'${string.substring(0, j)}\').isFailure'
        '$positionCheck'
        '..message.equals(\'"${chars[j]}" expected\');',
      );
      out.writeln(
        'check(parser).parse(\'${string.substring(0, j)}*\').isFailure'
        '$positionCheck'
        '..message.equals(\'"${chars[j]}" expected\');',
      );
      out.writeln('});');
    }
    out.writeln('test(\'toSequenceParser()\', () {');
    out.writeln(
      'final alternate = ('
      '${chars.map((each) => 'char(\'$each\')').join(', ')}).toSequenceParser();',
    );
    out.writeln('check(alternate).isDeepEqualTo(parser);');
    out.writeln('});');
    out.writeln('test(\'then()\', () {');
    out.writeln(
      'final alternate = '
      '${chars.map((each) => 'char(\'$each\')').reduce((a, b) => '$a.then($b)')};',
    );
    out.writeln('check(alternate).isDeepEqualTo(parser);');
    out.writeln('});');
    out.writeln('});');

    out.writeln('group(\'map$i\', () {');
    out.writeln(
      'final parser = seq$i('
      '${chars.map((each) => 'char(\'$each\')').join(', ')})'
      '.map$i((${chars.join(', ')}) => '
      '\'${chars.map((each) => '\$$each').join()}\');',
    );
    out.writeln('checkParserInvariants(parser);');
    out.writeln('test(\'success\', () {');
    out.writeln(
      'check(parser).parse(\'$string\').isSuccess'
      '..isAtEnd'
      '..value.equals(\'$string\');',
    );
    out.writeln(
      'check(parser).parse(\'$string*\').isSuccess'
      '..position.equals($i)'
      '..value.equals(\'$string\');',
    );
    out.writeln('});');
    for (var j = 0; j < i; j++) {
      final positionCheck = j == 0 ? '..isAtStart' : '..position.equals($j)';
      out.writeln('test(\'failure at $j\', () {');
      out.writeln(
        'check(parser).parse(\'${string.substring(0, j)}\').isFailure'
        '$positionCheck'
        '..message.equals(\'"${chars[j]}" expected\');',
      );
      out.writeln(
        'check(parser).parse(\'${string.substring(0, j)}*\').isFailure'
        '$positionCheck'
        '..message.equals(\'"${chars[j]}" expected\');',
      );
      out.writeln('});');
    }
    out.writeln('});');

    out.writeln('group(\'record\', () {');
    out.writeln(
      'const record = ('
      '${chars.map((each) => '\'$each\'').join(', ')});',
    );
    out.writeln(
      'const other = ('
      '${chars.reversed.map((each) => '\'$each\'').join(', ')});',
    );
    out.writeln('test(\'accessors\', () {');
    for (var j = 0; j < i; j++) {
      out.writeln('check(record.\$${j + 1}).equals(\'${chars[j]}\');');
    }
    out.writeln('});');
    out.writeln('test(\'map\', () {');
    out.writeln('check(record.map((${chars.join(', ')}) {');
    for (var j = 0; j < i; j++) {
      out.writeln('check(${chars[j]}).equals(\'${chars[j]}\');');
    }
    out.writeln('return 42;');
    out.writeln('})).equals(42);');
    out.writeln('});');
    out.writeln('test(\'equals\', () {');
    out.writeln('check(record).equals(record);');
    out.writeln('check(record).not(.it()..equals(other));');
    out.writeln('check(other).not(.it()..equals(record));');
    out.writeln('check(other).equals(other);');
    out.writeln('});');
    out.writeln('test(\'hashCode\', () {');
    out.writeln('check(record.hashCode).equals(record.hashCode);');
    out.writeln('check(record.hashCode).not(.it()..equals(other.hashCode));');
    out.writeln('check(other.hashCode).not(.it()..equals(record.hashCode));');
    out.writeln('check(other.hashCode).equals(other.hashCode);');
    out.writeln('});');
    out.writeln('test(\'toString\', () {');
    out.writeln(
      'check(record.toString()).endsWith(\'(${chars.join(', ')})\');',
    );
    out.writeln(
      'check(other.toString()).endsWith(\'(${chars.reversed.join(', ')})\');',
    );
    out.writeln('});');
    out.writeln('});');
  }
  out.writeln('}');
  await out.close();
  await format(file);
}

Future<void> main() => Future.wait([
  for (var i = min; i <= max; i++) generateImplementation(i),
  generateTest(),
]);
