/// One product line inside a delivery order (from dummyjson /carts).
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.quantity,
    required this.total,
    required this.thumbnail,
  });

  final int id;
  final String title;
  final double price;
  final int quantity;
  final double total;
  final String thumbnail;

  /// Type-safe parsing: the API can send 5 (int) or 5.99 (double),
  /// so numbers are read as `num` and converted.
  factory Product.fromJson(Map<String, dynamic> json) {
    final price = (json['price'] as num).toDouble();
    final quantity = (json['quantity'] as num?)?.toInt() ?? 1;
    return Product(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? 'Item',
      price: price,
      quantity: quantity,
      // discountedTotal = what the customer pays for this line
      total: (json['discountedTotal'] as num?)?.toDouble() ??
          (json['total'] as num?)?.toDouble() ??
          price * quantity,
      thumbnail: json['thumbnail'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'quantity': quantity,
        'discountedTotal': total,
        'thumbnail': thumbnail,
      };
}
