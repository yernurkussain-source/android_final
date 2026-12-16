import 'customer.dart';
import 'product.dart';

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.customer,
    this.fromMoodCart = false,
  });

  final int id;
  final List<Product> items;

  final double total;
  final Customer customer;

  final bool fromMoodCart;

  String get itemsLabel => '$itemCount ${itemCount == 1 ? 'item' : 'items'}';

  static const double deliveryFee = 1.99;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  double get totalWithDelivery => total + deliveryFee;

  String get thumbnail => items.isEmpty ? '' : items.first.thumbnail;

  factory DeliveryOrder.fromApi(Map<String, dynamic> cart, Customer customer) {
    final items = (cart['products'] as List<dynamic>? ?? const [])
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
    return DeliveryOrder(
      id: (cart['id'] as num).toInt(),
      items: items,
      total:
          (cart['discountedTotal'] as num?)?.toDouble() ??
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
