import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/normalize.dart';

void main() {
  test('strips Arabic diacritics and tatweel', () {
    expect(normalizeTerm('كِتَابٌ'), 'كتاب');
    expect(normalizeTerm('كتــاب'), 'كتاب');
  });
  test('lowercases, trims and collapses spaces', () {
    expect(normalizeTerm('  Hello   World '), 'hello world');
  });
}
