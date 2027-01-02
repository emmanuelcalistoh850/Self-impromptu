import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/features/library/epub_words.dart';

void main() {
  test('splits spaces, tabs and line breaks without empty words', () {
    expect(epubWords('  one\t two\nthree  '), ['one', 'two', 'three']);
    expect(epubWords(' \n\t '), isEmpty);
  });
}
