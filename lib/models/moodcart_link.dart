import 'dart:convert';

import 'customer.dart';
import 'delivery_order.dart';
import 'product.dart';

/// Connects the two apps WITHOUT a server.
///
/// After checkout MoodCart builds this link and shows it as a QR code
/// (and as an "Open MoodDrop" button when both apps are on one phone):
///
///   `narxoz://delivery/import?d=<base64url(JSON)>`
///
/// JSON: {"v":1,"id":1765550000,"n":"azamat","a":"Abay 10","t":119.8,
///        "i":[["Headphones",59.9,2,"https://..."], ...]}
///   v = format version, id = order id, n = customer name, a = address,
///   t = total paid in USD, i = items [title, price USD, quantity, image].
class MoodCartLink {
  const MoodCartLink._();

  static const int version = 1;

  /// [raw] = the whole link (from the QR / deep link) or only the "d" value.
  /// Throws [FormatException] if it is not a MoodCart order.
  static DeliveryOrder parse(String raw) {
    final text = raw.trim();
    final uri = Uri.tryParse(text);
    final data = uri?.queryParameters['d'] ?? text;

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(data))))
          as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('This is not a MoodCart order QR code');
    }
    if (json['v'] != version) {
      throw const FormatException('Unsupported MoodCart version');
    }

    final id = (json['id'] as num).toInt();
    final rows = json['i'] as List<dynamic>? ?? const [];
    final items = <Product>[
      for (var k = 0; k < rows.length; k++) _item(k + 1, rows[k] as List<dynamic>),
    ];
    if (items.isEmpty) throw const FormatException('The order is empty');

    final (lat, lng) = Customer.demoLocation(id);
    final address = (json['a'] as String? ?? '').trim();
    return DeliveryOrder(
      id: id,
      items: items,
      total: (json['t'] as num).toDouble(),
      fromMoodCart: true,
      customer: Customer(
        id: id,
        name: (json['n'] as String? ?? '').trim().isEmpty
            ? 'MoodCart customer'
            : (json['n'] as String).trim(),
        phone: json['p'] as String? ?? '',
        address: address.isEmpty ? 'Address from MoodCart, Almaty' : address,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  static Product _item(int index, List<dynamic> row) {
    final price = (row[1] as num).toDouble();
    final quantity = (row[2] as num).toInt();
    return Product(
      id: index,
      title: row[0] as String,
      price: price,
      quantity: quantity,
      total: price * quantity,
      thumbnail: row.length > 3 ? row[3] as String? ?? '' : '',
    );
  }
}
