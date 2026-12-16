class FreeOrderRule {
  const FreeOrderRule._();

  static const int cycle = 10;

  static const int luckyDigit = 5;

  static bool isFree(int orderNumber) =>
      orderNumber > 0 && orderNumber % cycle == luckyDigit;

  static int ordersBeforeFree(int placedOrders) {
    final next = placedOrders + 1;
    return (luckyDigit - next % cycle + cycle) % cycle;
  }

  static int nextFreeOrderNumber(int placedOrders) =>
      placedOrders + 1 + ordersBeforeFree(placedOrders);

  static double progress(int placedOrders) =>
      1 - ordersBeforeFree(placedOrders) / cycle;
}
