import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/models/delivered_order.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/delivery/delivery_safety_screen.dart';
import 'features/expenses/expense_list.dart';
import 'features/expenses/expense_model.dart';
import 'features/expenses/expense_repository.dart';
import 'features/orders/order_list.dart';
import 'features/orders/order_model.dart';
import 'features/orders/order_repository.dart';
import 'features/profit/profit_screen.dart';
import 'features/security/login_screen.dart';
import 'features/security/splash_screen.dart';
import 'features/security/update_password_screen.dart';
import 'features/settings/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    throw StateError('Supabase configuration missing');
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
  );

  runApp(const ProviderScope(child: AuthGate()));
}

class HerTrustApp extends StatelessWidget {
  const HerTrustApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HerTrust AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B2A86),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedTab = 0;

  final ExpenseRepository repository = ExpenseRepository();
  late final OrderRepository _orderRepository;

  List<Expense> expenses = [];
  List<DeliveredOrder> deliveredOrders = [];
  int outstanding = 0;

  @override
  void initState() {
    super.initState();
    _orderRepository = OrderRepository(Supabase.instance.client);
    _refreshAllData();
  }

  Future<void> _refreshAllData() async {
    await Future.wait([
      loadSavedExpenses(),
      loadBusinessMetrics(),
    ]);
  }

  Future<void> loadBusinessMetrics() async {
    try {
      final orders = await _orderRepository.listOrders();
      if (!mounted) return;

      final delivered = orders
          .where((o) => o.status == OrderStatus.delivered)
          .map(
            (o) => DeliveredOrder(
              id: o.id,
              date: o.deliveredAt ?? o.createdAt,
              totalAmount: o.total,
              productCost: o.itemsTotalCost,
              deliveryCost: o.deliveryCost,
              otherCost: o.otherCost,
              customerName: o.customerName,
              orderReference: o.id,
            ),
          )
          .toList();

      final pendingAmount = orders
          .where((o) => o.status != OrderStatus.cancelled)
          .fold<int>(0, (sum, o) => sum + o.balanceDue);

      setState(() {
        deliveredOrders = delivered;
        outstanding = pendingAmount;
      });
    } catch (_) {
      // Keep safe zero defaults if orders table has no rows yet
      if (!mounted) return;
      setState(() {
        deliveredOrders = [];
        outstanding = 0;
      });
    }
  }

  Future<void> addExpense(Expense expense) async {
    try {
      await repository.saveExpense(expense);

      if (!mounted) return;

      repository.addExpense(expense);

      setState(() {
        expenses = repository.getExpenses();
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save expense: $error'),
        ),
      );
    }
  }

  Future<void> loadSavedExpenses() async {
    try {
      final savedExpenses = await repository.loadExpenses();

      if (!mounted) return;

      setState(() {
        expenses = savedExpenses;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load expenses: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedTab,
        children: [
          DashboardScreen(
            expenses: expenses,
            deliveredOrders: deliveredOrders,
            outstanding: outstanding,
            onRefreshBusiness: _refreshAllData,
            onOpenBusiness: () {
              setState(() {
                selectedTab = 1;
              });
            },
            onOpenExpenses: () {
              setState(() {
                selectedTab = 2;
              });
            },
          ),
          const OrderListScreen(),
          ExpenseListScreen(
            expenses: expenses,
            onExpenseAdded: addExpense,
            onExpenseUpdated: (updated) async {
              setState(() {
                final idx = expenses.indexWhere((e) => e.id == updated.id);
                if (idx != -1) expenses[idx] = updated;
              });
            },
            onExpenseDeleted: (expense) async {
              setState(() {
                expenses.removeWhere((e) => e.id == expense.id);
              });
            },
          ),
          ProfitScreen(
            expenses: expenses,
            orders: deliveredOrders,
          ),
          const DeliverySafetyScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() {
            selectedTab = index;
          });
          if (index == 0 || index == 3) {
            loadBusinessMetrics();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.wallet_outlined),
            selectedIcon: Icon(Icons.wallet),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Profit',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'Safety',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _minSplashDone = false;
  bool _isPasswordRecovery = false;
  late final StreamSubscription<AuthState> _authSubscription;

  @override
  void initState() {
    super.initState();

    _authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      if (data.event == AuthChangeEvent.passwordRecovery) {
        setState(() => _isPasswordRecovery = true);
      } else if (data.event == AuthChangeEvent.signedOut) {
        setState(() => _isPasswordRecovery = false);
      }
    });

    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() => _minSplashDone = true);
      }
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (!_minSplashDone) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: SplashScreen(),
          );
        }

        if (_isPasswordRecovery) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: UpdatePasswordScreen(
              onPasswordUpdated: () {
                setState(() => _isPasswordRecovery = false);
              },
            ),
          );
        }

        final session =
            snapshot.data?.session ?? supabase.auth.currentSession;

        if (session != null) {
          return const HerTrustApp();
        }

        return const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: LoginScreen(),
        );
      },
    );
  }
}