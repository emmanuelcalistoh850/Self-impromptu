/// Whitespace-delimited words used for EPUB reading sections.
List<String> epubWords(String text) =>
    text.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
