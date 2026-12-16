import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_event.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';
import '../models/delivery_job.dart';
import '../models/delivery_order.dart';
import '../providers/orders_feed_provider.dart';
import '../widgets/contact_buttons.dart';
import '../widgets/delivery_map.dart';
import '../widgets/network_image_box.dart';
import '../widgets/proof_photo.dart';
import '../widgets/state_views.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<DeliveryOrder> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final job = context.read<DeliveryBloc>().state.jobFor(widget.orderId);
    _future = job != null
        ? Future.value(job.order)
        : context.read<OrdersFeedProvider>().getOrder(widget.orderId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: FutureBuilder<DeliveryOrder>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorView(
              message: snapshot.error?.toString() ?? 'Order not found',
              onRetry: () => setState(_load),
            );
          }
          return _Details(order: snapshot.data!);
        },
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.order});

  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<DeliveryBloc, DeliveryState>(
      builder: (context, state) {
        final job = state.jobFor(order.id);
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  _PhotoCarousel(order: order),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _FreeNotice(job: job, state: state),
                        Text(
                          order.customer.name,
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          order.customer.address,
                          style: TextStyle(color: theme.colorScheme.outline),
                        ),
                        if (order.customer.phone.isNotEmpty)
                          Text(order.customer.phone),
                        const SizedBox(height: 12),
                        ContactButtons(
                          customer: order.customer,
                          orderLabel: job == null
                              ? 'order'
                              : 'order #${job.number}',
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 180,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: DeliveryMap(
                              interactive: false,
                              zoom: 14,
                              pins: [
                                MapPin(
                                  point: LatLng(
                                    order.customer.latitude,
                                    order.customer.longitude,
                                  ),
                                  label: order.customer.address,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Items', style: theme.textTheme.titleMedium),
                        for (final item in order.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.quantity} × ${item.title}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(formatPrice(item.total)),
                              ],
                            ),
                          ),
                        const Divider(),
                        _row(
                          'Delivery',
                          formatPrice(DeliveryOrder.deliveryFee),
                        ),
                        _row(
                          'Collect from customer',
                          job?.isFree ?? false
                              ? '\$0.00'
                              : formatPrice(order.totalWithDelivery),
                          bold: true,
                          color: job?.isFree ?? false
                              ? AppTheme.freeGreen
                              : null,
                        ),
                        if (job != null && job.isDelivered) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Proof of delivery',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (job.photoPath != null)
                            ProofPhoto(path: job.photoPath!),
                          const SizedBox(height: 4),
                          if (job.hasLocation)
                            Text(
                              'GPS: ${job.latitude!.toStringAsFixed(5)}, '
                              '${job.longitude!.toStringAsFixed(5)}',
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _ActionBar(order: order, job: job),
          ],
        );
      },
    );
  }

  static Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.bold : null,
      fontSize: bold ? 16 : null,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _FreeNotice extends StatelessWidget {
  const _FreeNotice({required this.job, required this.state});

  final DeliveryJob? job;
  final DeliveryState state;

  @override
  Widget build(BuildContext context) {
    final job = this.job;
    final String? text;
    if (job != null && job.isFree) {
      text = 'Order #${job.number} is FREE — don\'t collect cash!';
    } else if (job == null && state.isNextFree) {
      text =
          'Accept it and it becomes order #${state.nextNumber} — FREE '
          'for the customer';
    } else {
      text = null;
    }
    if (text == null) return const SizedBox.shrink();

    return Card(
      color: AppTheme.freeGreen,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.card_giftcard, color: Colors.white),
        title: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: const Text(
          'Every order ending with 5 is on us',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.order, required this.job});

  final DeliveryOrder order;
  final DeliveryJob? job;

  @override
  Widget build(BuildContext context) {
    final job = this.job;
    final bloc = context.read<DeliveryBloc>();

    final Widget button = switch (job?.status) {
      null => FilledButton.icon(
        onPressed: () {
          bloc.add(AcceptOrder(order));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order accepted. Go to the store!')),
          );
        },
        icon: const Icon(Icons.check),
        label: const Text('Accept order'),
      ),
      JobStatus.accepted => FilledButton.icon(
        onPressed: () => bloc.add(PickUpOrder(order.id)),
        icon: const Icon(Icons.shopping_bag),
        label: const Text('Picked up from store'),
      ),
      JobStatus.pickedUp => FilledButton.icon(
        onPressed: () => context.push('/deliver/${order.id}'),
        icon: const Icon(Icons.photo_camera),
        label: const Text('Confirm delivery'),
      ),
      JobStatus.delivered => FilledButton.icon(
        onPressed: null,
        icon: const Icon(Icons.check_circle),
        label: const Text('Delivered'),
      ),
    };

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(width: double.infinity, height: 52, child: button),
      ),
    );
  }
}

class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel({required this.order});

  final DeliveryOrder order;

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.order.items;
    final scheme = Theme.of(context).colorScheme;

    return AspectRatio(
      aspectRatio: 1.6,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: items.isEmpty ? 1 : items.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final image = NetworkImageBox(
                url: items.isEmpty ? '' : items[i].thumbnail,
                fit: BoxFit.contain,
              );
              return i == 0
                  ? Hero(tag: 'order-${widget.order.id}', child: image)
                  : image;
            },
          ),
          if (items.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < items.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 18 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? scheme.primary : scheme.outline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          if (items.isNotEmpty)
            Positioned(
              top: 10,
              right: 12,
              child: Chip(label: Text('${_page + 1} / ${items.length}')),
            ),
        ],
      ),
    );
  }
}
