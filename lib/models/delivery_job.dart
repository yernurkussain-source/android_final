import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'delivery_order.dart';

enum JobStatus {
  accepted('Accepted', 'Go to the store', Icons.assignment_turned_in),
  pickedUp('Picked up', 'On the way to the customer', Icons.delivery_dining),
  delivered('Delivered', 'Done', Icons.check_circle);

  const JobStatus(this.label, this.hint, this.icon);

  final String label;
  final String hint;
  final IconData icon;
}

/// An order the courier took. Saved on disk, so it survives a restart.
class DeliveryJob extends Equatable {
  const DeliveryJob({
    required this.number,
    required this.order,
    required this.status,
    required this.isFree,
    required this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.photoPath,
    this.latitude,
    this.longitude,
  });

  /// Courier's sequence number: #1, #2, #3 ...
  /// Numbers ending with 5 (#5, #15, #25 ...) are FREE for the customer.
  final int number;
  final DeliveryOrder order;
  final JobStatus status;
  final bool isFree;
  final DateTime acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  // Proof of delivery
  final String? photoPath;
  final double? latitude;
  final double? longitude;

  bool get isDelivered => status == JobStatus.delivered;
  bool get isActive => !isDelivered;
  bool get hasLocation => latitude != null && longitude != null;

  /// Cash the courier must take from the customer.
  double get cashToCollect => isFree ? 0 : order.totalWithDelivery;

  Duration? get deliveryTime => deliveredAt?.difference(acceptedAt);

  DeliveryJob copyWith({
    JobStatus? status,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
    String? photoPath,
    double? latitude,
    double? longitude,
  }) =>
      DeliveryJob(
        number: number,
        order: order,
        status: status ?? this.status,
        isFree: isFree,
        acceptedAt: acceptedAt,
        pickedUpAt: pickedUpAt ?? this.pickedUpAt,
        deliveredAt: deliveredAt ?? this.deliveredAt,
        photoPath: photoPath ?? this.photoPath,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );

  factory DeliveryJob.fromJson(Map<String, dynamic> json) => DeliveryJob(
        number: (json['number'] as num).toInt(),
        order: DeliveryOrder.fromJson(json['order'] as Map<String, dynamic>),
        status: JobStatus.values.asNameMap()[json['status']] ??
            JobStatus.accepted,
        isFree: json['isFree'] as bool? ?? false,
        acceptedAt: DateTime.parse(json['acceptedAt'] as String),
        pickedUpAt: DateTime.tryParse(json['pickedUpAt'] as String? ?? ''),
        deliveredAt: DateTime.tryParse(json['deliveredAt'] as String? ?? ''),
        photoPath: json['photoPath'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'number': number,
        'order': order.toJson(),
        'status': status.name,
        'isFree': isFree,
        'acceptedAt': acceptedAt.toIso8601String(),
        'pickedUpAt': pickedUpAt?.toIso8601String(),
        'deliveredAt': deliveredAt?.toIso8601String(),
        'photoPath': photoPath,
        'latitude': latitude,
        'longitude': longitude,
      };

  @override
  List<Object?> get props =>
      [number, order.id, status, deliveredAt, photoPath, latitude, longitude];
}
