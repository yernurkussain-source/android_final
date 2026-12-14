import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/state_views.dart';

/// Shown for a wrong deep link instead of crashing.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: EmptyView(
          icon: Icons.link_off,
          title: 'Page not found',
          action: FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Go to orders'),
          ),
        ),
      );
}
