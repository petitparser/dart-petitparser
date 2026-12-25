/// @docImport '../../parser/combinator/skip.dart';
/// @docImport '../../parser/utils/labeled.dart';
/// @docImport '../../parser/utils/resolvable.dart';
library;

import '../../core/parser.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports structurally identical parser subtrees that can be shared.
///
/// [ResolvableParser] placeholders are skipped, and implicit null-result
/// epsilons created by one-sided [SkipParser] calls are excluded from
/// duplicate matching and local subtree size counts.
final class DuplicateParserLinterRule extends LinterRule {
  /// Minimum local structural node count (counting each nested
  /// [LabeledParser] boundary as 1 atomic node and excluding implicit
  /// [SkipParser] epsilons) required to report a duplicate.
  static const defaultMinSubtreeSize = 4;

  /// Constructs a duplicate parser linter rule.
  const new({this.minSubtreeSize = defaultMinSubtreeSize})
    : assert(minSubtreeSize >= 1, 'minSubtreeSize must be at least 1'),
      super(LinterType.info, 'Duplicate parser');

  /// Minimum local subtree size required to report a duplicate parser.
  final int minSubtreeSize;

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final duplicates = analyzer.maximalDuplicateGroups(
      minSubtreeSize: minSubtreeSize,
    )[parser];
    if (duplicates != null) {
      callback(
        LinterIssue(
          this,
          parser,
          '${duplicates.length} instances of the same parser exist in this '
          'grammar. If possible, reuse the same parser instances to reduce '
          'memory footprint and increase performance.',
          related: List.unmodifiable(duplicates.skip(1)),
        ),
      );
    }
  }
}
