import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/delivery_order.dart';
import '../models/moodcart_link.dart';
import '../providers/orders_feed_provider.dart';
import '../widgets/state_views.dart';

/// Opened by MoodCart's "Open MoodDrop" button:
/// narxoz://delivery/import?d=...  ->  /import?d=...
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, required this.data});

  /// The "d" query parameter.
  final String data;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  DeliveryOrder? _order;
  String? _error;

  @override
  void initState() {
    super.initState();
    try {
      final order = MoodCartLink.parse(widget.data);
      _order = order;
      // Add after the first frame: notifying listeners during build
      // (the Orders list listens to the feed) is not allowed.
      final feed = context.read<OrdersFeedProvider>();
      WidgetsBinding.instance
          .addPostFrameCallback((_) => feed.importOrder(order));
    } on FormatException catch (e) {
      _error = e.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return Scaffold(
      appBar: AppBar(title: const Text('Order from MoodCart')),
      body: order == null
          ? EmptyView(
              icon: Icons.link_off,
              title: _error ?? 'Could not read the order',
              action: FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Go to orders'),
              ),
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle,
                        size: 72, color: AppTheme.freeGreen),
                    const SizedBox(height: 12),
                    Text('New order from ${order.customer.name}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${order.itemCount} items · '
                      '${formatPrice(order.totalWithDelivery)}',
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () =>
                          context.pushReplacement('/order/${order.id}'),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open order'),
                    ),
                    TextButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Go to orders'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
