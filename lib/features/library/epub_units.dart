/// Reflowable EPUB reading units, not printed page numbers.
int epubReadingUnits(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return (trimmed.split(RegExp(r'\s+')).length / 350).ceil();
}
