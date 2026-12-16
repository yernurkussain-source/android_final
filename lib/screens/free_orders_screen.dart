import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';
import '../widgets/order_card.dart';
import '../widgets/stamp_card.dart';
import '../widgets/stat_tile.dart';

class FreeOrdersScreen extends StatelessWidget {
  const FreeOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Free orders')),
      body: BlocBuilder<DeliveryBloc, DeliveryState>(
        builder: (context, s) {
          final stats = s.allTime;
          final left = s.ordersBeforeFree;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: s.isNextFree
                        ? const [AppTheme.freeGreen, Color(0xFF0E9F6E)]
                        : const [AppTheme.brand, Color(0xFFFF9248)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.card_giftcard,
                      color: Colors.white,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.isNextFree
                          ? 'Next order #${s.nextNumber} is FREE!'
                          : 'Free order in $left',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.isNextFree
                          ? 'Accept any order — the customer pays \$0.'
                          : 'Order #${s.nextFreeNumber} will cost the '
                                'customer \$0 (items + delivery).',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              StampCard(orderCounter: s.orderCounter),
              const SizedBox(height: 12),
              StatGrid(
                children: [
                  StatTile(
                    icon: Icons.card_giftcard,
                    value: '${stats.freeOrders}',
                    label: 'Free orders delivered',
                    color: AppTheme.freeGreen,
                  ),
                  StatTile(
                    icon: Icons.savings_outlined,
                    value: formatPrice(stats.freeAmount),
                    label: 'Customers saved',
                    color: AppTheme.freeGreen,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('How it works', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      const Text(
                        '1. Every accepted order gets the next number: #1, #2, #3 ...',
                      ),
                      const Text(
                        '2. If the number ends with 5 — #5, #15, #25 — the order is free.',
                      ),
                      const Text(
                        '3. The courier sees "FREE" and does not collect any cash.',
                      ),
                    ],
                  ),
                ),
              ),
              if (s.freeJobs.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Free orders', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final job in s.freeJobs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OrderCard(order: job.order, job: job),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
