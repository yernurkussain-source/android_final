import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../models/delivery_job.dart';
import '../models/delivery_order.dart';
import '../models/moodcart_link.dart';
import '../providers/orders_feed_provider.dart';

class CloudOrdersListener {
  CloudOrdersListener({
    required this.feed,
    required this.deliveries,
    required this.onNewOrder,
  });

  final OrdersFeedProvider feed;
  final DeliveryBloc deliveries;

  final void Function(DeliveryOrder order) onNewOrder;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  StreamSubscription<DeliveryState>? _jobsSub;
  late DeliveryState _lastJobs;

  static const _fresh = Duration(minutes: 5);

  void start() {
    _lastJobs = deliveries.state;
    _sub = FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .listen(_onSnapshot, onError: (Object _) {});
    _jobsSub = deliveries.stream.listen(_onJobs);
  }

  void _onJobs(DeliveryState next) {
    for (final job in next.jobs.values) {
      final before = _lastJobs.jobFor(job.order.id);
      if (job.order.fromMoodCart && before?.status != job.status) {
        reportStatus(job);
      }
    }
    _lastJobs = next;
  }

  static Future<void> reportStatus(DeliveryJob job) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc('${job.order.id}')
          .update({
            'status': job.status.name,
            'courierNumber': job.number,
            'isFree': job.isFree,
            'statusAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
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
      final fresh =
          createdAt != null &&
          DateTime.now().difference(createdAt).abs() < _fresh;
      if (isNew && fresh) onNewOrder(order);
    }
  }

  void dispose() {
    _sub?.cancel();
    _jobsSub?.cancel();
  }
}
