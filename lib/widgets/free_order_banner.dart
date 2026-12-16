import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';
import '../models/free_order_rule.dart';

class FreeOrderBanner extends StatelessWidget {
  const FreeOrderBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeliveryBloc, DeliveryState>(
      buildWhen: (a, b) => a.orderCounter != b.orderCounter,
      builder: (context, s) {
        final isFree = s.isNextFree;
        final left = s.ordersBeforeFree;
        final title = isFree
            ? 'Next order #${s.nextNumber} is FREE'
            : '$left more ${left == 1 ? 'order' : 'orders'} until a FREE one';
        final subtitle = isFree
            ? 'The customer pays \$0 — don\'t collect cash'
            : 'Order #${s.nextFreeNumber} will cost the customer \$0';

        return Material(
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isFree
                    ? const [AppTheme.freeGreen, Color(0xFF0E9F6E)]
                    : const [AppTheme.brand, Color(0xFFFF9248)],
              ),
            ),
            child: InkWell(
              onTap: () => context.go('/free'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      isFree ? Icons.celebration : Icons.card_giftcard,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: FreeOrderRule.progress(s.orderCounter),
                              minHeight: 6,
                              color: Colors.white,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
