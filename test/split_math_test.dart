import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/splits.dart';

void main() {
  test('equal split allocates odd paise exactly', () {
    final shares = equalShares(10001, ['self', 'a', 'b']);
    expect(shares, {'self': 3334, 'a': 3334, 'b': 3333});
    expect(shares.values.reduce((a, b) => a + b), 10001);
  });

  test('many friends have no artificial daily or participant cap', () {
    final ids = ['self', for (var i = 0; i < 60; i++) 'friend-$i'];
    final shares = equalShares(10000, ids);
    expect(shares.length, 61);
    expect(shares.values.reduce((a, b) => a + b), 10000);
  });

  test('custom shares reject a mismatch', () {
    expect(
      () => validateShares(
        totalPaise: 100,
        payerId: 'self',
        shares: {'self': 50, 'a': 49},
      ),
      throwsArgumentError,
    );
  });
}
