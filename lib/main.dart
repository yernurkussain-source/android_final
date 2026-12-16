import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'blocs/auth_cubit.dart';
import 'blocs/auth_state.dart';
import 'blocs/delivery_bloc.dart';
import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'models/delivery_order.dart';
import 'providers/orders_feed_provider.dart';
import 'providers/theme_provider.dart';
import 'services/api_service.dart';
import 'services/cloud_orders_listener.dart';
import 'services/session_store.dart';
import 'services/storage_service.dart';
import 'services/user_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.init();

  const sqlitePlatforms = {
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.macOS,
  };
  final hasSqlite = !kIsWeb && sqlitePlatforms.contains(defaultTargetPlatform);

  const session = SessionStore();
  final restoredUser = await session.read();

  var cloudOrders = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 5));
    cloudOrders = true;
  } catch (_) {}

  runApp(
    MoodDropApp(
      cloudOrders: cloudOrders,
      storage: storage,
      users: hasSqlite ? UserRepository() : null,
      session: session,
      restoredUser: restoredUser,
    ),
  );
}

class MoodDropApp extends StatelessWidget {
  const MoodDropApp({
    super.key,
    required this.storage,
    this.users,
    this.session,
    this.restoredUser,
    this.api,
    this.cloudOrders = false,
  });

  final StorageService storage;
  final UserRepository? users;
  final SessionStore? session;
  final AuthSuccess? restoredUser;
  final ApiService? api;

  final bool cloudOrders;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(storage)),
        ChangeNotifierProvider(
          create: (_) =>
              OrdersFeedProvider(api ?? ApiService(), storage)..fetchOrders(),
        ),
        BlocProvider(
          create: (_) =>
              AuthCubit(users: users, session: session, restored: restoredUser),
        ),
        BlocProvider(create: (_) => DeliveryBloc(storage)),
      ],
      child: _AppView(cloudOrders: cloudOrders),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView({required this.cloudOrders});

  final bool cloudOrders;

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router = createRouter(context.read<AuthCubit>());
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  CloudOrdersListener? _cloud;

  @override
  void initState() {
    super.initState();
    if (widget.cloudOrders) {
      _cloud = CloudOrdersListener(
        feed: context.read<OrdersFeedProvider>(),
        deliveries: context.read<DeliveryBloc>(),
        onNewOrder: _announce,
      )..start();
    }
  }

  void _announce(DeliveryOrder order) {
    HapticFeedback.heavyImpact();
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('🔔 New order from MoodCart: ${order.customer.name}'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'OPEN',
            onPressed: () => _router.push('/order/${order.id}'),
          ),
        ),
      );
  }

  @override
  void dispose() {
    _cloud?.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;

    return MaterialApp.router(
      title: 'MoodDrop Courier',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: _router,
      scaffoldMessengerKey: _messenger,
    );
  }
}
