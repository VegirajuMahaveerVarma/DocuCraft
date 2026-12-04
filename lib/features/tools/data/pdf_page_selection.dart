/// Parses a comma-separated list of 1-based page numbers and ranges into
/// zero-based page indexes.
Set<int> parsePageRemovalExpression(String expression, int pageCount) {
  if (pageCount < 1) {
    throw ArgumentError.value(pageCount, 'pageCount', 'Must be positive.');
  }
  final removed = <int>{};
  for (final token in expression.split(',')) {
    final part = token.trim();
    final match = RegExp(r'^(\\d+)(?:\\s*-\\s*(\\d+))?$').firstMatch(part);
    if (match == null) throw FormatException('Invalid page range: $part');
    final first = int.parse(match.group(1)!);
    final last = int.parse(match.group(2) ?? match.group(1)!);
    if (first < 1 || last > pageCount || first > last) {
      throw FormatException('Page range $part must be between 1 and $pageCount.');
    }
    for (var page = first; page <= last; page++) {
      removed.add(page - 1);
    }
  }
  if (removed.length >= pageCount) {
    throw StateError('You cannot delete every page. At least one page must remain.');
  }
  return removed;
}
