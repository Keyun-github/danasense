import 'dart:math';

import 'package:danasense/features/scan/domain/allocation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('spec examples', () {
    expect(allocate(110000, [80000, 20000]), [88000, 22000]);
    expect(allocate(92900, [50000, 32000]), [56646, 36254]);
    expect(allocate(90000, [60000, 40000]), [54000, 36000]);
    expect(allocate(82900, [50000, 32900]), [50000, 32900]);
  });

  test('equal remainders: the upper item gets the rupiah', () {
    expect(allocate(100, [1, 1, 1]), [34, 33, 33]);
  });

  test('the largest remainder goes first, wherever the item is', () {
    // 10 × 1/6 = 1,67; 10 × 5/6 = 8,33.
    expect(allocate(10, [5, 1]), [8, 2]);
  });

  test('free and returned items get nothing', () {
    expect(allocate(30000, [40000, 0, -10000]), [30000, 0, 0]);
  });

  test('fewer rupiah than items', () {
    expect(allocate(2, [5, 5, 5]), [1, 1, 0]);
  });

  test('15-digit amounts do not overflow', () {
    const big = 999999999999999;
    expect(allocate(big, [big, big]), [500000000000000, 499999999999999]);
  });

  test('always adds up to the total', () {
    final random = Random(1);
    for (var i = 0; i < 500; i++) {
      final prices = List.generate(
        1 + random.nextInt(40),
        (_) => random.nextInt(200000) - 20000,
      )..add(1000);
      final total = 1 + random.nextInt(3000000);
      expect(allocate(total, prices).reduce((a, b) => a + b), total);
    }
  });
}
