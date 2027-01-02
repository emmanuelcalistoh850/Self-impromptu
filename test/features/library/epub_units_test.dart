import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/library/epub_units.dart';

void main() {
  test('counts whitespace-separated words and rounds up at 350', () {
    expect(epubReadingUnits('  \n\t '), 0);
    expect(epubReadingUnits(List.filled(350, 'word').join(' \n\t')), 1);
    expect(epubReadingUnits(List.filled(351, 'word').join(' ')), 2);
  });
}
