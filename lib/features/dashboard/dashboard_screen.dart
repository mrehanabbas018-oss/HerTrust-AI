import '../ai/ai_marketing_screen.dart';

import 'package:flutter/material.dart';

import '../expenses/expense_model.dart';

class DashboardScreen extends StatelessWidget {
  final List<Expense> expenses;
  final VoidCallback onOpenExpenses;

  const DashboardScreen({
    super.key,
    required this.expenses,
    required this.onOpenExpenses,
  });

  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0EAF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1045206B),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 27),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(color: Color(0xFF81758C), fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: darkPurple,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final monthlyExpenses = expenses.where((expense) {
      return expense.date.year == now.year && expense.date.month == now.month;
    }).toList();

    final totalExpenses = monthlyExpenses.fold<int>(
      0,
      (total, expense) => total + expense.amount,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),
      appBar: AppBar(
        toolbarHeight: 85,
        foregroundColor: Colors.white,
        backgroundColor: darkPurple,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HerTrust AI',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            Text(
              'Your business dashboard',
              style: TextStyle(fontSize: 13, color: Color(0xFFE9DDF5)),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF45206B), Color(0xFF8956C4)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_graph, color: Colors.white, size: 35),
                    SizedBox(height: 15),
                    Text(
                      'Welcome to HerTrust AI',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Manage your business finances '
                      'and stay organized in one place.',
                      style: TextStyle(color: Color(0xFFE9DDF5), height: 1.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Business Overview',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 16),

              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 12) / 2;

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: 'Monthly Expenses',
                          value: 'Rs. $totalExpenses',
                          icon: Icons.wallet_outlined,
                          color: purple,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: 'Recorded Expenses',
                          value: '${monthlyExpenses.length}',
                          icon: Icons.receipt_long_outlined,
                          color: const Color(0xFF0F9D8A),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: "Today's Sales",
                          value: 'Pending',
                          icon: Icons.trending_up,
                          color: const Color(0xFFCA8C38),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: 'Pending Payments',
                          value: 'Pending',
                          icon: Icons.payments_outlined,
                          color: const Color(0xFFBD7286),
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 28),

              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 15),

              FilledButton.icon(
                onPressed: onOpenExpenses,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Manage Expenses'),
                style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  minimumSize: const Size.fromHeight(55),
                ),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AiMarketingScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text(
                  'AI Marketing Assistant',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF5B2A86),
                  side: const BorderSide(color: Color(0xFF5B2A86), width: 1.5),
                  minimumSize: const Size.fromHeight(55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'More insights coming soon',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Sales, monthly profit, payment alerts '
                      'and the weekly sales chart will use '
                      'real order data after integration '
                      'with the Orders and Payments modules.',
                      style: TextStyle(color: Color(0xFF81758C), height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
