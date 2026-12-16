import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';
import '../widgets/order_card.dart';
import '../widgets/state_views.dart';

class ActiveScreen extends StatelessWidget {
  const ActiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My deliveries'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'In progress'),
              Tab(text: 'Delivered'),
            ],
          ),
        ),
        body: BlocBuilder<DeliveryBloc, DeliveryState>(
          builder: (context, state) {
            final active = state.active;
            final delivered = state.delivered;
            final cash = active.fold<double>(0, (s, j) => s + j.cashToCollect);

            return TabBarView(
              children: [
                active.isEmpty
                    ? const EmptyView(
                        icon: Icons.delivery_dining,
                        title: 'No active deliveries.\nAccept an order first.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.payments_outlined),
                              title: Text(
                                'Cash to collect: ${formatPrice(cash)}',
                              ),
                              subtitle: Text(
                                '${active.length} ${active.length == 1 ? 'order' : 'orders'} on the way',
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final job in active)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: OrderCard(order: job.order, job: job),
                            ),
                        ],
                      ),
                delivered.isEmpty
                    ? const EmptyView(
                        icon: Icons.history,
                        title: 'Nothing delivered yet',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: delivered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => OrderCard(
                          order: delivered[i].order,
                          job: delivered[i],
                        ),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}
