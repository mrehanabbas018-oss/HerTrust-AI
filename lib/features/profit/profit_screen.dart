
import 'package:flutter/material.dart';
import '../../core/utils/profit.dart';
import '../expenses/expense_model.dart';

// Temporary sample orders until real orders are connected
class DemoOrder {
  final DateTime date;
  final int total;
  final int profit;

  DemoOrder({
    required this.date,
    required this.total,
    required this.profit,
  });
}

class ProfitScreen extends StatefulWidget {
  final List<Expense> expenses;

  const ProfitScreen({
    super.key,
    required this.expenses,
  });

  @override
  State<ProfitScreen> createState() => _ProfitScreenState();
}

class _ProfitScreenState extends State<ProfitScreen> {
  String selectedPeriod = 'Month';

  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);
  static const teal = Color(0xFF0F9D8A);

  // Format an amount as Pakistani rupees
  String money(int amount) {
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

  // Check if a date falls within the selected period
  bool isInPeriod(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    late DateTime start;
    late DateTime end;

    if (selectedPeriod == 'Today') {
      start = today;
      end = today.add(const Duration(days: 1));
    } else if (selectedPeriod == 'Week') {
      start = today.subtract(
        Duration(days: today.weekday - 1),
      );
      end = start.add(const Duration(days: 7));
    } else {
      start = DateTime(now.year, now.month);
      end = DateTime(now.year, now.month + 1);
    }

    return !date.isBefore(start) && date.isBefore(end);
  }

  // Reusable financial summary card
  Widget summaryCard({
    required String title,
    required int amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0EAF5),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D45206B),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF81758C),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money(amount),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: darkPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calculator = ProfitCalculator();
    final now = DateTime.now();

    // Sample delivered orders for prototype testing
    final orders = [
      DemoOrder(
        date: now,
        total: 2200,
        profit: calculator.calculateOrderProfit(
          2200, 1200, 150, 50,
        ),
      ),
      DemoOrder(
        date: DateTime(now.year, now.month, 1),
        total: 1500,
        profit: calculator.calculateOrderProfit(
          1500, 900, 100, 0,
        ),
      ),
    ];

    final salesList = <int>[];
    final profitList = <int>[];

    for (final order in orders) {
      if (isInPeriod(order.date)) {
        salesList.add(order.total);
        profitList.add(order.profit);
      }
    }

    final sales = calculator.calculateSales(salesList);

    final grossProfit =
        calculator.calculateGrossProfit(profitList);

    final orderCosts = sales - grossProfit;

    int totalExpenses = 0;

    for (final expense in widget.expenses) {
      if (isInPeriod(expense.date)) {
        totalExpenses += expense.amount;
      }
    }

    final netProfit = calculator.calculateNetProfit(
      grossProfit,
      totalExpenses,
    );

    final isPositive = netProfit >= 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),

      // Premium gradient header
      appBar: AppBar(
        toolbarHeight: 90,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF45206B),
                Color(0xFF8956C4),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profit Overview',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Your business financial summary',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFFE9DDF5),
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 18),
            child: CircleAvatar(
              backgroundColor: Color(0x33FFFFFF),
              child: Icon(
                Icons.insights_outlined,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Period selection
                  const Text(
                    'Select Period',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final period in [
                        'Today',
                        'Week',
                        'Month',
                      ])
                        ChoiceChip(
                          label: Text(period),
                          selected: selectedPeriod == period,
                          showCheckmark: false,
                          selectedColor: purple,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: selectedPeriod == period
                                ? purple
                                : const Color(0xFFE9E1F0),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                          labelStyle: TextStyle(
                            color: selectedPeriod == period
                                ? Colors.white
                                : darkPurple,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setState(() {
                              selectedPeriod = period;
                            });
                          },
                        ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Net profit highlight card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF45206B),
                          Color(0xFF8956C4),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x3045206B),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isPositive
                                  ? Icons.trending_up
                                  : Icons.trending_down,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'NET PROFIT',
                              style: TextStyle(
                                color: Color(0xFFE9DDF5),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            money(netProfit),
                            style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Text(
                            isPositive
                                ? 'Positive balance • $selectedPeriod'
                                : 'Expenses exceed gross profit',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'Financial Breakdown',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Review where your business money goes',
                    style: TextStyle(
                      color: Color(0xFF81758C),
                      fontSize: 13,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Responsive financial cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      final cardWidth =
                          (constraints.maxWidth - gap) / 2;

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          SizedBox(
                            width: cardWidth,
                            child: summaryCard(
                              title: 'Total Sales',
                              amount: sales,
                              icon: Icons.trending_up,
                              color: teal,
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: summaryCard(
                              title: 'Order Costs',
                              amount: orderCosts,
                              icon: Icons.shopping_bag_outlined,
                              color: const Color(0xFFE59A43),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: summaryCard(
                              title: 'Other Expenses',
                              amount: totalExpenses,
                              icon: Icons.account_balance_wallet_outlined,
                              color: const Color(0xFFD47587),
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: summaryCard(
                              title: 'Gross Profit',
                              amount: grossProfit,
                              icon: Icons.bar_chart_rounded,
                              color: purple,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Profit calculation explanation
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFF0EAF5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.calculate_outlined,
                              color: purple,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Profit Calculation',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: darkPurple,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Gross Profit = Sales - Order Costs\n'
                          'Net Profit = Gross Profit - Other Expenses',
                          style: const TextStyle(
                            height: 1.8,
                            fontSize: 13,
                            color: Color(0xFF685875),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Honest demo-data notice
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7E8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF3DEB6),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Color(0xFFB7791F),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Sales and order costs are currently '
                            'sample data. Expenses are calculated '
                            'from your recorded entries. Actual '
                            'business profit will be available '
                            'after real orders are connected.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: Color(0xFF86602A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
