import '../features/security/access_policy.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../main.dart';
import '../features/security/auth_repository.dart' as security;
import '../features/security/login_screen.dart' as security;
import '../features/security/onboarding_screen.dart';
import '../features/security/pin_screen.dart';
import '../features/security/trusted_contact_screen.dart';
import '../features/customers/customer_list.dart';
import '../features/customers/customer_form.dart';
import '../features/customers/customer_details.dart';
import '../features/customers/customer_repository.dart';
import '../features/products/product_list.dart';
import '../features/products/product_form.dart';
import '../features/orders/order_list.dart';
import '../features/orders/order_form.dart';
import '../features/orders/order_details.dart';
import '../features/orders/order_repository.dart';
import '../features/orders/reminders_screen.dart';
import '../features/delivery/delivery_safety_screen.dart';
import '../features/delivery/delivery_model.dart';
import '../features/payments/payments_screen.dart';

final integrationRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/home',
    redirect: (context, state) => guardedLocation(
      ref.read(security.authRepositoryProvider),
      state.uri.path,
    ),
    routes: [
      GoRoute(
        path: '/loading',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, _) => const security.LoginScreen()),
      GoRoute(
        path: '/pin-setup',
        builder: (_, _) => const PinScreen(isSettingUp: true),
      ),
      GoRoute(path: '/pin-entry', builder: (_, _) => const PinScreen()),
      GoRoute(
        path: '/trusted-contact',
        builder: (_, _) => const TrustedContactScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, state) => HomeScreen(
          key: ValueKey(ref.read(security.authRepositoryProvider).user?.id),
          
        ),
      ),
      GoRoute(path: '/money', redirect: (_, _) => '/home?tab=1'),
      GoRoute(path: '/business', builder: (_, _) => const BusinessHub()),
      GoRoute(
        path: '/customers',
        builder: (_, _) => const CustomerListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const CustomerForm()),
          GoRoute(
            path: ':id',
            builder: (_, s) =>
                _CustomerDetails(customerId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/products',
        builder: (_, _) => const ProductListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const ProductFormScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) =>
                ProductFormScreen(productId: s.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: '/orders',
        builder: (_, _) => const OrderListScreen(),
        routes: [
          GoRoute(path: 'new', builder: (_, _) => const OrderFormScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) =>
                OrderDetailsScreen(orderId: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'payments',
                builder: (_, s) =>
                    PaymentsScreen(orderId: s.pathParameters['id']),
              ),
              GoRoute(
                path: 'reminders',
                builder: (_, s) =>
                    RemindersScreen(orderId: s.pathParameters['id']),
              ),
              GoRoute(
                path: 'safety',
                builder: (_, s) =>
                    _OrderSafety(orderId: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/payments', builder: (_, _) => const PaymentsScreen()),
      GoRoute(
        path: '/deliveries',
        builder: (_, _) => const DeliverySafetyScreen(),
      ),
      GoRoute(path: '/reminders', builder: (_, _) => const RemindersScreen()),
    ],
  );
  ref.listen(security.authRepositoryProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

class BusinessHub extends StatelessWidget {
  const BusinessHub({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('My business'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () async {
          final didPop = await Navigator.maybePop(context);
          if (!didPop && context.mounted) {
            context.go('/home');
          }
        },
      ),
    ),
    body: ListView(
      children: [
        for (final entry in {
          'Customers': '/customers',
          'Products': '/products',
          'Orders & invoices': '/orders',
          'Payments': '/payments',
          'Deliveries': '/deliveries',
          'Money: Expenses & Profit': '/money',
          'Reminders': '/reminders',
        }.entries)
          ListTile(
            title: Text(entry.key),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Money belongs to the existing Home state and expense cache.
              // Replace the route instead of pushing another HomeScreen.
              if (entry.value == '/money') {
                context.go('/home?tab=1');
              } else {
                context.push(entry.value);
              }
            },
          ),
      ],
    ),
  );
}

class _CustomerDetails extends ConsumerWidget {
  final String customerId;
  const _CustomerDetails({required this.customerId});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Customer')),
    body: ref
        .watch(customerByIdProvider(customerId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text('Customer unavailable. Return and retry.'),
          ),
          data: (customer) => customer == null
              ? const Center(child: Text('Customer not found.'))
              : CustomerDetailsSheet(customer: customer),
        ),
  );
}

class _OrderSafety extends ConsumerWidget {
  final String orderId;
  const _OrderSafety({required this.orderId});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(orderDetailsProvider(orderId))
      .when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => const Scaffold(
          body: Center(
            child: Text('Unable to load this order. Return and retry.'),
          ),
        ),
        data: (order) {
          if (order == null) {
            return const Scaffold(
              body: Center(child: Text('Order not found.')),
            );
          }
          return DeliverySafetyScreen(
            initialOrder: DeliveryRecord(
              orderId: order.id,
              customerName: order.customerName ?? '',
              customerPhone: order.customerPhone ?? '',
              address: order.deliveryAddress ?? '',
              items: order.items
                  .map((i) => '${i.productName} × ${i.quantity}')
                  .join(', '),
              deliveryTime: order.deliveryDueAt ?? DateTime.now(),
            ),
          );
        },
      );
}

class SecurityLifecycle extends ConsumerStatefulWidget {
  final Widget child;
  const SecurityLifecycle({super.key, required this.child});
  @override
  ConsumerState<SecurityLifecycle> createState() => _SecurityLifecycleState();
}

class _SecurityLifecycleState extends ConsumerState<SecurityLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final auth = ref.read(security.authRepositoryProvider.notifier);
    if (state == AppLifecycleState.paused) auth.onAppPaused();
    if (state == AppLifecycleState.resumed) auth.onAppResumed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
