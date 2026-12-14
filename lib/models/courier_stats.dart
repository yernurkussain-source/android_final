import 'delivery_job.dart';

/// Daily numbers for the courier (Profile screen).
class CourierStats {
  const CourierStats({
    required this.delivered,
    required this.cashCollected,
    required this.freeOrders,
    required this.freeAmount,
    required this.averageMinutes,
  });

  final int delivered;
  final double cashCollected;
  final int freeOrders;

  /// How much the free orders would have cost the customers.
  final double freeAmount;

  /// Accepted -> delivered, in minutes. 0 if nothing delivered.
  final int averageMinutes;

  static CourierStats from(Iterable<DeliveryJob> jobs) {
    final done = jobs.where((j) => j.isDelivered).toList();
    final free = done.where((j) => j.isFree).toList();
    final minutes = done
        .map((j) => j.deliveryTime?.inMinutes ?? 0)
        .fold<int>(0, (a, b) => a + b);
    return CourierStats(
      delivered: done.length,
      cashCollected: done.fold(0, (sum, j) => sum + j.cashToCollect),
      freeOrders: free.length,
      freeAmount: free.fold(0, (sum, j) => sum + j.order.totalWithDelivery),
      averageMinutes: done.isEmpty ? 0 : (minutes / done.length).round(),
    );
  }

  /// Only jobs delivered on the same calendar day as [day].
  static CourierStats forDay(Iterable<DeliveryJob> jobs, DateTime day) =>
      from(jobs.where((j) {
        final d = j.deliveredAt;
        return d != null &&
            d.year == day.year &&
            d.month == day.month &&
            d.day == day.day;
      }));
}
