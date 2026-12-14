import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/free_order_rule.dart';

/// "Stamp card" with 10 cells for the current ten orders (e.g. #11 - #20).
/// Done orders are stamped, the one ending with 5 is the gift.
class StampCard extends StatelessWidget {
  const StampCard({super.key, required this.orderCounter});

  /// How many orders were accepted.
  final int orderCounter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // First number of the current ten: 1, 11, 21 ...
    final start = (orderCounter ~/ FreeOrderRule.cycle) * FreeOrderRule.cycle + 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Orders #$start – #${start + 9}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            // 5 cells per row, size adapts to the screen width.
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 8.0;
                final size = ((constraints.maxWidth - gap * 4) / 5).floorToDouble();
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (var n = start; n < start + 10; n++)
                      _Cell(
                        number: n,
                        size: size,
                        done: n <= orderCounter,
                        isNext: n == orderCounter + 1,
                        isGift: FreeOrderRule.isFree(n),
                        scheme: scheme,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.number,
    required this.size,
    required this.done,
    required this.isNext,
    required this.isGift,
    required this.scheme,
  });

  final int number;
  final double size;
  final bool done;
  final bool isNext;
  final bool isGift;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    if (isGift) {
      background = done ? AppTheme.freeGreen : AppTheme.freeGreen.withValues(alpha: 0.15);
      foreground = done ? Colors.white : AppTheme.freeGreen;
    } else if (done) {
      background = AppTheme.brand;
      foreground = Colors.white;
    } else {
      background = scheme.surfaceContainerHighest;
      foreground = scheme.outline;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: isNext ? Border.all(color: scheme.primary, width: 2.5) : null,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isGift
                    ? Icons.card_giftcard
                    : (done ? Icons.check : Icons.circle_outlined),
                color: foreground,
              ),
              Text('#$number',
                  style: TextStyle(
                      color: foreground, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
