import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../blocs/delivery_bloc.dart';
import '../providers/orders_feed_provider.dart';
import '../widgets/free_order_banner.dart';
import '../widgets/order_card.dart';
import '../widgets/state_views.dart';

/// New orders from the API that no courier has taken yet.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  /// Debounce: filter only 400 ms after the courier stops typing.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<OrdersFeedProvider>().search(value);
    });
  }

  Future<void> _onRefresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final feed = context.read<OrdersFeedProvider>();
    if (!await feed.fetchOrders(silent: true)) {
      messenger.showSnackBar(SnackBar(content: Text(feed.errorMessage)));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<OrdersFeedProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('New orders'),
        actions: [
          // Order from MoodCart: scan its QR code.
          IconButton(
            tooltip: 'Scan MoodCart QR',
            onPressed: () => context.push('/scan'),
            icon: const Icon(Icons.qr_code_scanner),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by customer, street or order id',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: feed.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          _debounce?.cancel();
                          context.read<OrdersFeedProvider>().search('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(child: _buildBody(feed)),
        ],
      ),
    );
  }

  Widget _buildBody(OrdersFeedProvider feed) {
    switch (feed.state) {
      case LoadState.loading:
        return const LoadingView(message: 'Loading orders...');
      case LoadState.error:
        return ErrorView(
          message: feed.errorMessage,
          onRetry: () => context.read<OrdersFeedProvider>().fetchOrders(),
        );
      case LoadState.success:
        // Hide orders this courier already took.
        final taken = context.watch<DeliveryBloc>().state;
        final orders =
            feed.orders.where((o) => !taken.isTaken(o.id)).toList();

        return RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              const FreeOrderBanner(),
              if (feed.isOffline) ...[
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.cloud_off),
                    title: const Text('Offline: showing saved orders'),
                    subtitle: Text(feed.errorMessage),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (orders.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: EmptyView(
                    icon: Icons.inbox_outlined,
                    title: 'No new orders',
                  ),
                )
              else
                for (final order in orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OrderCard(order: order),
                  ),
            ],
          ),
        );
    }
  }
}
