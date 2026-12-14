import 'customer.dart';
import 'product.dart';

/// An order waiting for a courier: dummyjson cart + its user.
class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.customer,
    this.fromMoodCart = false,
  });

  /// Cart id from the API (used in deep links: narxoz://delivery/order/12).
  final int id;
  final List<Product> items;

  /// Price the customer pays (before the free-order rule).
  final double total;
  final Customer customer;

  /// true = came from the MoodCart app (QR code or deep link).
  final bool fromMoodCart;

  static const double deliveryFee = 1.99;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  double get totalWithDelivery => total + deliveryFee;

  /// First picture, used for the Hero animation.
  String get thumbnail => items.isEmpty ? '' : items.first.thumbnail;

  /// Raw API cart + an already parsed customer.
  factory DeliveryOrder.fromApi(Map<String, dynamic> cart, Customer customer) {
    final items = (cart['products'] as List<dynamic>? ?? const [])
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
    return DeliveryOrder(
      id: (cart['id'] as num).toInt(),
      items: items,
      total: (cart['discountedTotal'] as num?)?.toDouble() ??
          (cart['total'] as num).toDouble(),
      customer: customer,
    );
  }

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) => DeliveryOrder(
        id: (json['id'] as num).toInt(),
        items: (json['items'] as List<dynamic>)
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num).toDouble(),
        customer: Customer.fromJson(json['customer'] as Map<String, dynamic>),
        fromMoodCart: json['fromMoodCart'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'customer': customer.toJson(),
        'fromMoodCart': fromMoodCart,
      };
}
