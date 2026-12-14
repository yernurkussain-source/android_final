import 'package:equatable/equatable.dart';

import '../models/delivery_order.dart';

sealed class DeliveryEvent extends Equatable {
  const DeliveryEvent();

  @override
  List<Object?> get props => [];
}

/// Courier takes an order -> it gets the next number (#N).
class AcceptOrder extends DeliveryEvent {
  const AcceptOrder(this.order);

  final DeliveryOrder order;

  @override
  List<Object?> get props => [order.id];
}

/// Courier took the bag from the store.
class PickUpOrder extends DeliveryEvent {
  const PickUpOrder(this.orderId);

  final int orderId;

  @override
  List<Object?> get props => [orderId];
}

/// Handed to the customer: photo + optional GPS.
class CompleteDelivery extends DeliveryEvent {
  const CompleteDelivery(
    this.orderId, {
    required this.photoPath,
    this.latitude,
    this.longitude,
  });

  final int orderId;
  final String photoPath;
  final double? latitude;
  final double? longitude;

  @override
  List<Object?> get props => [orderId, photoPath, latitude, longitude];
}
