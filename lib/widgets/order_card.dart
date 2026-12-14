import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/app_theme.dart';
import '../models/delivery_job.dart';
import '../models/delivery_order.dart';
import 'network_image_box.dart';

/// One order in a list. The picture is a Hero -> flies to the detail screen.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.job, this.trailing});

  final DeliveryOrder order;

  /// Set when the courier already took this order.
  final DeliveryJob? job;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final job = this.job;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/order/${order.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Hero(
                tag: 'order-${order.id}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: NetworkImageBox(url: order.thumbnail),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job == null
                          ? order.customer.name
                          : '#${job.number} · ${order.customer.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      order.customer.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: theme.colorScheme.outline),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('${order.itemCount} items'),
                        if (job != null) _StatusChip(job: job),
                        if (job?.isFree ?? false) const FreeChip(),
                        if (order.fromMoodCart) const _MoodCartChip(),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  // Big prices shrink instead of squeezing the text column.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 80),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        job?.isFree ?? false
                            ? '\$0'
                            : formatPrice(order.totalWithDelivery),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.job});

  final DeliveryJob job;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(job.status.icon, size: 14),
          const SizedBox(width: 4),
          // Flexible + ellipsis: on a 320 px phone the label gets cut
          // instead of overflowing.
          Flexible(
            child: Text(
              job.status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// "MoodCart" label: the order came from the shop app.
class _MoodCartChip extends StatelessWidget {
  const _MoodCartChip();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.inverseSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('MoodCart',
            style: TextStyle(
                color: Theme.of(context).colorScheme.onInverseSurface,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      );
}

/// Green "FREE" label.
class FreeChip extends StatelessWidget {
  const FreeChip({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.freeGreen,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('FREE',
            style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      );
}
