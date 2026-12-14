import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth_cubit.dart';
import '../blocs/auth_state.dart';
import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';
import '../models/courier_stats.dart';
import '../providers/theme_provider.dart';
import '../widgets/stat_tile.dart';

/// Courier profile: today's stats, all-time stats, theme, logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final user = auth is AuthSuccess ? auth : null;
    final isDark = context.watch<ThemeProvider>().isDark;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: BlocBuilder<DeliveryBloc, DeliveryState>(
        builder: (context, s) {
          final today = s.today(DateTime.now());
          final total = s.allTime;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (user != null)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.brand,
                      foregroundColor: Colors.white,
                      child: Text(user.username.isEmpty
                          ? '?'
                          : user.username[0].toUpperCase()),
                    ),
                    title: Text(user.username),
                    subtitle: Text('Courier · ${user.email}'),
                    trailing: IconButton(
                      tooltip: 'Log out',
                      icon: const Icon(Icons.logout),
                      onPressed: () => context.read<AuthCubit>().logout(),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text('Today', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              _StatsGrid(stats: today),
              const SizedBox(height: 16),
              Text('All time', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              _StatsGrid(stats: total),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Dark theme'),
                value: isDark,
                onChanged: (_) => context.read<ThemeProvider>().toggle(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final CourierStats stats;

  @override
  Widget build(BuildContext context) => StatGrid(children: [
        StatTile(
          icon: Icons.check_circle_outline,
          value: '${stats.delivered}',
          label: 'Delivered',
        ),
        StatTile(
          icon: Icons.payments_outlined,
          value: formatPrice(stats.cashCollected),
          label: 'Cash collected',
        ),
        StatTile(
          icon: Icons.card_giftcard,
          value: '${stats.freeOrders}',
          label: 'Free orders',
          color: AppTheme.freeGreen,
        ),
        StatTile(
          icon: Icons.timer_outlined,
          value: '${stats.averageMinutes} min',
          label: 'Avg. delivery time',
        ),
      ]);
}
