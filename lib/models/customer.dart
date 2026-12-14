/// The person who receives the order (from dummyjson /users).
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final int id;
  final String name;
  final String phone;
  final String address;
  final double latitude;
  final double longitude;

  /// Almaty city centre.
  static const double _baseLat = 43.2389;
  static const double _baseLng = 76.8897;

  /// dummyjson gives real-looking streets, but the coordinates are spread
  /// around the world. For the demo every customer is placed in Almaty
  /// (stable position from the user id), so the map is useful.
  static (double, double) demoLocation(int id) {
    final dLat = ((id * 7919) % 1000 - 500) / 500 * 0.035; // ±~4 km
    final dLng = ((id * 104729) % 1000 - 500) / 500 * 0.06;
    return (_baseLat + dLat, _baseLng + dLng);
  }

  /// Parses the raw API user.
  factory Customer.fromApi(Map<String, dynamic> json) {
    final id = (json['id'] as num).toInt();
    final address = json['address'] as Map<String, dynamic>? ?? const {};
    final (lat, lng) = demoLocation(id);
    final first = json['firstName'] as String? ?? '';
    final last = json['lastName'] as String? ?? '';
    final street = address['address'] as String? ?? 'Unknown street';
    return Customer(
      id: id,
      name: '$first $last'.trim().isEmpty ? 'Customer #$id' : '$first $last'.trim(),
      phone: json['phone'] as String? ?? '',
      address: '$street, Almaty',
      latitude: lat,
      longitude: lng,
    );
  }

  /// Parses our own saved JSON (cache / jobs on disk).
  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        address: json['address'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
      };
}
