import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../blocs/delivery_bloc.dart';
import '../core/app_theme.dart';
import '../models/delivery_order.dart';
import '../providers/orders_feed_provider.dart';
import '../services/delivery_proof_service.dart';
import '../widgets/delivery_map.dart';

/// All orders on a map: orange = mine (in progress), grey = new.
/// "Locate me" shows the courier and a line to the nearest active order.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.gps = const DeliveryProofService()});

  final DeliveryProofService gps;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _controller = MapController();
  LatLng? _me;
  bool _locating = false;

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final p = await widget.gps.currentPosition();
      if (!mounted) return;
      setState(() => _me = LatLng(p.latitude, p.longitude));
      _controller.move(_me!, 13);
    } on ProofException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  static LatLng _point(DeliveryOrder o) =>
      LatLng(o.customer.latitude, o.customer.longitude);

  @override
  Widget build(BuildContext context) {
    final deliveries = context.watch<DeliveryBloc>().state;
    final feed = context.watch<OrdersFeedProvider>();
    final active = deliveries.active;
    final fresh =
        feed.allOrders.where((o) => !deliveries.isTaken(o.id)).toList();

    // Nearest active order -> direction line.
    LatLng? target;
    final me = _me;
    if (me != null && active.isNotEmpty) {
      const distance = Distance();
      target = active
          .map((j) => _point(j.order))
          .reduce((a, b) => distance(me, a) <= distance(me, b) ? a : b);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Map')),
      body: Stack(
        children: [
          DeliveryMap(
            controller: _controller,
            courier: _me,
            lineTo: target,
            pins: [
              for (final o in fresh)
                MapPin(
                  point: _point(o),
                  label: o.customer.name,
                  color: Colors.blueGrey,
                  onTap: () => context.push('/order/${o.id}'),
                ),
              for (final j in active)
                MapPin(
                  point: _point(j.order),
                  label: '#${j.number} ${j.order.customer.name}',
                  color: j.isFree ? AppTheme.freeGreen : AppTheme.brand,
                  icon: Icons.delivery_dining,
                  onTap: () => context.push('/order/${j.order.id}'),
                ),
            ],
          ),
          Positioned(
            left: 12,
            top: 12,
            child: Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legend(AppTheme.brand, 'Mine (${active.length})'),
                    _legend(AppTheme.freeGreen, 'Mine, FREE'),
                    _legend(Colors.blueGrey, 'New (${fresh.length})'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _locating ? null : _locateMe,
        icon: _locating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location),
        label: const Text('Locate me'),
      ),
    );
  }

  static Widget _legend(Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      );
}
