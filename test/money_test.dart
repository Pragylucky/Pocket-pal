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

  test(
    'receipt text extracts unique rupee amounts without reference numbers',
    () {
      expect(
        receiptAmounts(
          'Paid ₹1,250.50 via UPI. Ref 123456789012. Balance INR 5,000.00',
        ),
        [125050, 500000],
      );
      expect(receiptAmounts('Rs. 50 and ₹50'), [5000]);
      expect(receiptAmounts('Ref 123456 and date 12/08'), isEmpty);
      expect(receiptAmounts('₹1,2,3 and ₹10.123 and ₹0'), isEmpty);
    },
  );
}
