
import 'features/dashboard/dashboard_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/delivery/delivery_safety_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter/material.dart';

import 'features/expenses/expense_model.dart';
import 'features/expenses/expense_repository.dart';
import 'features/expenses/expense_list.dart';
import 'features/profit/profit_screen.dart';
import 'features/auth/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl =
      String.fromEnvironment('SUPABASE_URL');

  const supabaseKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    throw StateError('Supabase configuration missing');
  }

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
  );

 runApp(const AuthGate());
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

  // Create the expense repository
  ExpenseRepository repository = ExpenseRepository();

  // Expenses shared between screens
  List<Expense> expenses = [];
  
@override
void initState() {
  super.initState();
  loadSavedExpenses();
}


  // Add expense through repository
  
Future<void> addExpense(Expense expense) async {
  try {
    // Save expense to Supabase first
    await repository.saveExpense(expense);

    if (!mounted) return;

    // Update the screen after successful saving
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
    onOpenExpenses: () {
      setState(() {
        selectedTab = 1;
      });
    },
  ),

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
        },
        


destinations: const [
  NavigationDestination(
    icon: Icon(Icons.dashboard_outlined),
    selectedIcon: Icon(Icons.dashboard),
    label: 'Home',
  ),
  NavigationDestination(
    icon: Icon(Icons.wallet_outlined),
    label: 'Expenses',
  ),
  NavigationDestination(
    icon: Icon(Icons.bar_chart_outlined),
    label: 'Profit',
  ),
  NavigationDestination(
    icon: Icon(Icons.shield_outlined),
    label: 'Safety',
  ),
  NavigationDestination(
    icon: Icon(Icons.settings_outlined),
    label: 'Settings',
  ),
],


      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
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
