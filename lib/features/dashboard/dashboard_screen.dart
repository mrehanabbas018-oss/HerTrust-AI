import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai/ai_marketing_screen.dart';
import '../expenses/expense_model.dart';
import '../../core/models/delivered_order.dart';

class DashboardScreen extends StatelessWidget {
  final List<Expense> expenses;
  final VoidCallback onOpenExpenses;
  final VoidCallback? onOpenBusiness;
  final VoidCallback? onRefreshBusiness;
  final List<DeliveredOrder>? deliveredOrders;
  final int? outstanding;

  const DashboardScreen({
    super.key,
    required this.expenses,
    required this.onOpenExpenses,
    this.onOpenBusiness,
    this.onRefreshBusiness,
    this.deliveredOrders,
    this.outstanding,
  });

  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);
  static const teal = Color(0xFF0F9D8A);

  String formatMoney(int amount) {
    final digits = amount.abs().toString();
    final result = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        result.write(',');
      }
      result.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}Rs. $result';
  }

  static Color getCategoryColor(String category) {
    switch (category) {
      case 'Packaging':
        return const Color(0xFF8E24AA);
      case 'Transport':
        return const Color(0xFF0288D1);
      case 'Materials':
        return const Color(0xFF00897B);
      case 'Marketing':
        return const Color(0xFFE65100);
      case 'Utilities':
        return const Color(0xFFF57C00);
      default:
        return const Color(0xFF5E35B1);
    }
  }

  static IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Packaging':
        return Icons.inventory_2_outlined;
      case 'Transport':
        return Icons.local_shipping_outlined;
      case 'Materials':
        return Icons.handyman_outlined;
      case 'Marketing':
        return Icons.campaign_outlined;
      case 'Utilities':
        return Icons.bolt_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
    bool isPending = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPending ? const Color(0xFFF4E9DC) : const Color(0xFFF0EAF5),
        ),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 26),
              if (isPending)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Integration Pending',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFB7791F),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(color: Color(0xFF81758C), fontSize: 13),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: isPending ? const Color(0xFF9E8A78) : darkPurple,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Color(0xFF9E8FA9)),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todaysSales = deliveredOrders
        ?.where(
          (o) =>
              o.date.year == now.year &&
              o.date.month == now.month &&
              o.date.day == now.day,
        )
        .fold<int>(0, (sum, o) => sum + o.totalAmount);

    // 1. Filter current month's expenses
    final monthlyExpenses = expenses.where((expense) {
      return expense.date.year == now.year && expense.date.month == now.month;
    }).toList();

    final totalExpenses = monthlyExpenses.fold<int>(
      0,
      (total, expense) => total + expense.amount,
    );

    // 2. Compute useful monthly expense insights
    final expenseCount = monthlyExpenses.length;
    final averageExpense = expenseCount > 0
        ? (totalExpenses / expenseCount).round()
        : 0;

    // Group expenses by category
    final categoryTotals = <String, int>{};
    for (final exp in monthlyExpenses) {
      categoryTotals[exp.category] =
          (categoryTotals[exp.category] ?? 0) + exp.amount;
    }

    // Identify top spending category
    String topCategory = 'None';
    int topCategoryAmount = 0;
    categoryTotals.forEach((cat, amt) {
      if (amt > topCategoryAmount) {
        topCategoryAmount = amt;
        topCategory = cat;
      }
    });

    // 3. Weekly trend distribution for the current month
    // Week 1 (Days 1–7), Week 2 (8–14), Week 3 (15–21), Week 4 (22+)
    final weeklySpending = [0, 0, 0, 0];
    for (final exp in monthlyExpenses) {
      final day = exp.date.day;
      if (day <= 7) {
        weeklySpending[0] += exp.amount;
      } else if (day <= 14) {
        weeklySpending[1] += exp.amount;
      } else if (day <= 21) {
        weeklySpending[2] += exp.amount;
      } else {
        weeklySpending[3] += exp.amount;
      }
    }
    final maxWeekly = math.max(
      1,
      weeklySpending.reduce((a, b) => math.max(a, b)),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),
      appBar: AppBar(
        toolbarHeight: 85,
        foregroundColor: Colors.white,
        backgroundColor: darkPurple,
        elevation: 0,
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
        actions: [
          if (onRefreshBusiness != null)
            IconButton(
              tooltip: 'Refresh business data',
              onPressed: onRefreshBusiness,
              icon: const Icon(Icons.refresh),
            ),
          if (onOpenBusiness != null)
            IconButton(
              tooltip: 'Customers, products, orders & payments',
              onPressed: onOpenBusiness,
              icon: const Icon(Icons.storefront),
            ),
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: CircleAvatar(
              backgroundColor: Color(0x33FFFFFF),
              child: Icon(Icons.dashboard_outlined, color: Colors.white),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              // Welcome gradient banner
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF45206B), Color(0xFF8956C4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F45206B),
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ],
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
                      'Empowering your home business with secure expense tracking, delivery safety, and financial clarity.',
                      style: TextStyle(color: Color(0xFFE9DDF5), height: 1.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Overview Header
              const Text(
                'Business Overview',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 16),

              // Summary cards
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
                          value: formatMoney(totalExpenses),
                          icon: Icons.wallet_outlined,
                          color: purple,
                          subtitle: 'Live from Supabase',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: 'Recorded Expenses',
                          value: '$expenseCount',
                          icon: Icons.receipt_long_outlined,
                          color: teal,
                          subtitle: 'This month',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: "Today's Sales",
                          value: todaysSales == null
                              ? 'Unavailable'
                              : formatMoney(todaysSales),
                          icon: Icons.trending_up,
                          color: const Color(0xFFCA8C38),
                          subtitle: todaysSales == null
                              ? 'Refresh or check cloud setup'
                              : 'Delivered today',
                          isPending: todaysSales == null,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: summaryCard(
                          title: 'Pending Payments',
                          value: outstanding == null
                              ? 'Unavailable'
                              : formatMoney(outstanding!),
                          icon: Icons.payments_outlined,
                          color: const Color(0xFFBD7286),
                          subtitle: outstanding == null
                              ? 'Refresh or check cloud setup'
                              : 'All outstanding orders',
                          isPending: outstanding == null,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              // Monthly Expense Insights Cards
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF0EAF5)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C45206B),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: purple, size: 22),
                        SizedBox(width: 8),
                        Text(
                          'Monthly Expense Insights',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Average per Expense',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF81758C),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatMoney(averageExpense),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: darkPurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: const Color(0xFFEADBEE),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Top Expense Category',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF81758C),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                topCategory,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: darkPurple,
                                ),
                              ),
                              if (topCategoryAmount > 0)
                                Text(
                                  formatMoney(topCategoryAmount),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF8E24AA),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Expense Trend Chart (Weekly spending distribution)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF0EAF5)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C45206B),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Weekly Expense Trend',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),
                        Text(
                          'Month of ${_monthName(now.month)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF81758C),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 150,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (int i = 0; i < 4; i++) ...[
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      weeklySpending[i] > 0
                                          ? 'Rs. ${weeklySpending[i]}'
                                          : '-',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: weeklySpending[i] > 0
                                            ? darkPurple
                                            : const Color(0xFFB5A8BE),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    height: math.max(
                                      8.0,
                                      (weeklySpending[i] / maxWeekly) * 95,
                                    ),
                                    width: 32,
                                    decoration: BoxDecoration(
                                      gradient: weeklySpending[i] > 0
                                          ? const LinearGradient(
                                              colors: [
                                                Color(0xFF8956C4),
                                                Color(0xFF45206B),
                                              ],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            )
                                          : null,
                                      color: weeklySpending[i] == 0
                                          ? const Color(0xFFF0EBF4)
                                          : null,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    [
                                      'W1 (1-7)',
                                      'W2 (8-14)',
                                      'W3 (15-21)',
                                      'W4 (22+)',
                                    ][i],
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF81758C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < 3) const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Category Breakdown Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF0EAF5)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C45206B),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Category Breakdown',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Distribution of expenses for the current month',
                      style: TextStyle(fontSize: 12, color: Color(0xFF81758C)),
                    ),
                    const SizedBox(height: 16),
                    if (categoryTotals.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        alignment: Alignment.center,
                        child: const Text(
                          'No expenses recorded yet this month.\nTap "Manage Expenses" to add your first expense.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF81758C),
                            height: 1.5,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: categoryTotals.entries.map((entry) {
                          final cat = entry.key;
                          final amt = entry.value;
                          final pct = totalExpenses > 0
                              ? (amt / totalExpenses * 100).toStringAsFixed(1)
                              : '0.0';
                          final color = getCategoryColor(cat);
                          final icon = getCategoryIcon(cat);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(icon, color: color, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        cat,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: darkPurple,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      formatMoney(amt),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: darkPurple,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '($pct%)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF81758C),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: totalExpenses > 0
                                        ? (amt / totalExpenses)
                                        : 0,
                                    backgroundColor: const Color(0xFFF1EAF5),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      color,
                                    ),
                                    minHeight: 8,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Quick Actions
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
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

              // Honest explanation card for pending modules
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEDE3F5)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: purple, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Upcoming Modules Integration',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: darkPurple,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Delivered orders drive sales and Profit. Recorded payments reduce outstanding balances without counting revenue twice. Expenses remain separate business overheads.',
                      style: TextStyle(
                        color: Color(0xFF81758C),
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static String _monthName(int month) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    if (month >= 1 && month <= 12) return names[month - 1];
    return '';
  }
}
