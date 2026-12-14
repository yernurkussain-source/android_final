/// Loyalty rule of MoodDrop:
/// every order whose sequence number ends with 5 (5th, 15th, 25th, ...)
/// is completely FREE (items + delivery fee).
///
/// Pure Dart logic without Flutter imports, so it is easy to unit test.
class FreeOrderRule {
  const FreeOrderRule._();

  /// Orders repeat in cycles of 10: 5, 15, 25, 35 ...
  static const int cycle = 10;

  /// The last digit that makes an order free.
  static const int luckyDigit = 5;

  /// Returns true if the order with [orderNumber] must be free.
  static bool isFree(int orderNumber) =>
      orderNumber > 0 && orderNumber % cycle == luckyDigit;

  /// How many orders the user has to place BEFORE the free one.
  /// 0 means: the very next order is free.
  ///
  /// [placedOrders] = how many orders were already placed.
  static int ordersBeforeFree(int placedOrders) {
    final next = placedOrders + 1;
    return (luckyDigit - next % cycle + cycle) % cycle;
  }

  /// Sequence number of the nearest free order.
  static int nextFreeOrderNumber(int placedOrders) =>
      placedOrders + 1 + ordersBeforeFree(placedOrders);

  /// Progress value (0..1) for a progress bar inside one cycle.
  static double progress(int placedOrders) =>
      1 - ordersBeforeFree(placedOrders) / cycle;
}
