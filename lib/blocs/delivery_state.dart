import 'package:equatable/equatable.dart';

import '../models/courier_stats.dart';
import '../models/delivery_job.dart';
import '../models/free_order_rule.dart';

class DeliveryState extends Equatable {
  const DeliveryState({required this.jobs, required this.orderCounter});

  /// API order id -> courier's job.
  final Map<int, DeliveryJob> jobs;

  /// How many orders were accepted in total.
  final int orderCounter;

  // ---------- Lists ----------
  List<DeliveryJob> get active =>
      jobs.values.where((j) => j.isActive).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  List<DeliveryJob> get delivered =>
      jobs.values.where((j) => j.isDelivered).toList()
        ..sort((a, b) => b.number.compareTo(a.number));

  List<DeliveryJob> get freeJobs =>
      jobs.values.where((j) => j.isFree).toList()
        ..sort((a, b) => b.number.compareTo(a.number));

  DeliveryJob? jobFor(int orderId) => jobs[orderId];
  bool isTaken(int orderId) => jobs.containsKey(orderId);

  // ---------- Free-order rule ----------
  int get nextNumber => orderCounter + 1;
  bool get isNextFree => FreeOrderRule.isFree(nextNumber);
  int get ordersBeforeFree => FreeOrderRule.ordersBeforeFree(orderCounter);
  int get nextFreeNumber => FreeOrderRule.nextFreeOrderNumber(orderCounter);

  // ---------- Stats ----------
  CourierStats get allTime => CourierStats.from(jobs.values);
  CourierStats today(DateTime now) => CourierStats.forDay(jobs.values, now);

  @override
  List<Object?> get props => [jobs, orderCounter];
}
