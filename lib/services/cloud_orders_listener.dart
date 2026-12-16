import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/delivery_order.dart';
import '../models/moodcart_link.dart';
import '../providers/orders_feed_provider.dart';

class CloudOrdersListener {
  CloudOrdersListener({required this.feed, required this.onNewOrder});

  final OrdersFeedProvider feed;

  final void Function(DeliveryOrder order) onNewOrder;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  static const _fresh = Duration(minutes: 5);

  void start() {
    _sub = FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .listen(_onSnapshot, onError: (Object _) {});
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    for (final change in snapshot.docChanges) {
      if (change.type == DocumentChangeType.removed) continue;
      final data = change.doc.data();
      final payload = data?['d'];
      if (payload is! String) continue;

      final DeliveryOrder order;
      try {
        order = MoodCartLink.parse(payload);
      } on FormatException {
        continue;
      }
      final isNew = feed.upsertOrder(order);

      final createdAt = (data?['createdAt'] as Timestamp?)?.toDate();
      final fresh = createdAt != null &&
          DateTime.now().difference(createdAt).abs() < _fresh;
      if (isNew && fresh) onNewOrder(order);
    }
  }

  void dispose() => _sub?.cancel();
}
