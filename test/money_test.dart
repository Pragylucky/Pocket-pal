import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/money.dart';

void main() {
  test('parses rupees into exact paise', () {
    expect(parsePaise('12.34'), 1234);
    expect(parsePaise('1,234.50'), 123450);
    expect(parsePaise('0.01'), 1);
  });

  test('rejects zero and malformed values', () {
    expect(parsePaise('0'), isNull);
    expect(parsePaise('12.345'), isNull);
    expect(parsePaise('-5'), isNull);
    expect(parsePaise('12,50'), isNull);
    expect(parsePaise('1,,000'), isNull);
    expect(parsePaise('1,25,000.50'), 12500050);
  });

  test('formats Indian grouping and paise', () {
    expect(formatPaise(123456789), '₹12,34,567.89');
    expect(formatPaise(500), '₹5');
  });
}
