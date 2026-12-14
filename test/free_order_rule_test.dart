import 'package:final_pro/models/free_order_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FreeOrderRule.isFree', () {
    test('orders ending with 5 are free', () {
      for (final n in [5, 15, 25, 35, 105, 1005]) {
        expect(FreeOrderRule.isFree(n), isTrue, reason: 'order #$n');
      }
    });

    test('other orders are paid', () {
      for (final n in [0, 1, 4, 6, 10, 14, 16, 50, 51]) {
        expect(FreeOrderRule.isFree(n), isFalse, reason: 'order #$n');
      }
    });
  });

  group('FreeOrderRule.ordersBeforeFree', () {
    test('new user: 4 paid orders before free #5', () {
      expect(FreeOrderRule.ordersBeforeFree(0), 4);
      expect(FreeOrderRule.nextFreeOrderNumber(0), 5);
    });

    test('after 4 orders the next one is free', () {
      expect(FreeOrderRule.ordersBeforeFree(4), 0);
      expect(FreeOrderRule.nextFreeOrderNumber(4), 5);
    });

    test('after free #5 the next free is #15', () {
      expect(FreeOrderRule.ordersBeforeFree(5), 9);
      expect(FreeOrderRule.nextFreeOrderNumber(5), 15);
      expect(FreeOrderRule.nextFreeOrderNumber(12), 15);
      expect(FreeOrderRule.nextFreeOrderNumber(14), 15);
    });
  });
}
