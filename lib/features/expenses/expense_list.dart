
import 'package:flutter/material.dart';
import 'expense_model.dart';
import 'expense_form.dart';

class ExpenseListScreen extends StatefulWidget {
  final List<Expense> expenses;
  final void Function(Expense) onExpenseAdded;

  const ExpenseListScreen({
    super.key,
    required this.expenses,
    required this.onExpenseAdded,
  });

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  String selectedCategory = 'All';

  DateTime selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  List<String> monthNames = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  // Filter expenses
  List<Expense> getFilteredExpenses() {
    List<Expense> filtered = [];

    for (Expense expense in widget.expenses) {
      bool sameMonth =
          expense.date.month == selectedMonth.month &&
          expense.date.year == selectedMonth.year;

      bool sameCategory =
          selectedCategory == 'All' ||
          expense.category == selectedCategory;

      if (sameMonth && sameCategory) {
        filtered.add(expense);
      }
    }

    filtered.sort((a, b) => b.date.compareTo(a.date));

    return filtered;
  }

  // Calculate total
  int calculateTotal(List<Expense> list) {
    int total = 0;

    for (Expense expense in list) {
      total += expense.amount;
    }

    return total;
  }

  bool isSameDate(DateTime date1, DateTime date2) {
    return date1.day == date2.day &&
        date1.month == date2.month &&
        date1.year == date2.year;
  }

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Change month
  void changeMonth(int number) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + number,
      );
    });
  }

  // Add expense
  Future<void> addExpense() async {
    final newExpense = await Navigator.push<Expense>(
      context,
      MaterialPageRoute(
        builder: (context) => const ExpenseForm(),
      ),
    );

    if (!mounted) return;

    if (newExpense != null) {
      widget.onExpenseAdded(newExpense);
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Expense> filteredExpenses = getFilteredExpenses();

    return Scaffold(
     
appBar: AppBar(
  toolbarHeight: 90,
  backgroundColor: Colors.transparent,
  foregroundColor: Colors.white,
  elevation: 0,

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
        'Expenses',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      SizedBox(height: 5),
      Text(
        'Track your business spending',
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
        backgroundColor: Color(0x44FFFFFF),
        child: Icon(
          Icons.account_balance_wallet_outlined,
          color: Colors.white,
        ),
      ),
    ),
  ],
),


      body: Column(
        children: [
          // Month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),

              Text(
                '${monthNames[selectedMonth.month - 1]} '
                '${selectedMonth.year}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              IconButton(
                onPressed: () => changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),

          // Category filter
          
          // Modern category filters
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  'All',
                  'Packaging',
                  'Transport',
                  'Materials',
                  'Marketing',
                  'Utilities',
                  'Other',
                ].map((category) {
                  final isSelected = selectedCategory == category;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        category == 'All'
                            ? 'All Categories'
                            : category,
                      ),
                      selected: isSelected,
                      showCheckmark: false,
                      selectedColor: const Color(0xFF5B2A86),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF5B2A86)
                            : const Color(0xFFE7DDEE),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF45206B),
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),


          // Monthly total
       
          // Premium monthly expenses card
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF45206B),
                        Color(0xFF7543AD),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x3045206B),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'MONTHLY SPENDING',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Rs. ${calculateTotal(filteredExpenses)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${monthNames[selectedMonth.month - 1]} '
                          '${selectedMonth.year}  •  '
                          '${selectedCategory == 'All' ? 'All categories' : selectedCategory}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
  

          // Expense list
          
Expanded(
  child: filteredExpenses.isEmpty
      ? const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 55,
                color: Color(0xFFB8A6C8),
              ),
              SizedBox(height: 12),
              Text(
                'No expenses for this selection',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF685875),
                ),
              ),
            ],
          ),
        )
      : ListView.builder(
          padding: const EdgeInsets.only(bottom: 90),
          itemCount: filteredExpenses.length,
          itemBuilder: (context, index) {
            final expense = filteredExpenses[index];

            // Display date heading for each new date
            final bool showDate = index == 0 ||
                !isSameDate(
                  expense.date,
                  filteredExpenses[index - 1].date,
                );

            // Select icon based on expense category
            final IconData categoryIcon =
                switch (expense.category) {
              'Packaging' => Icons.inventory_2_outlined,
              'Transport' => Icons.local_shipping_outlined,
              'Materials' => Icons.handyman_outlined,
              'Marketing' => Icons.campaign_outlined,
              'Utilities' => Icons.bolt_outlined,
              _ => Icons.receipt_long_outlined,
            };

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showDate)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      18, 16, 18, 10,
                    ),
                    child: Text(
                      formatDate(expense.date),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF685875),
                      ),
                    ),
                  ),

                // Modern expense card
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFF0EAF5),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1245206B),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),

                    // Category icon
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0E6F8),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        categoryIcon,
                        color: const Color(0xFF5B2A86),
                        size: 25,
                      ),
                    ),

                    // Expense category
                    title: Text(
                      expense.category,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2036),
                      ),
                    ),

                    // Expense note
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        expense.note.isEmpty
                            ? 'Business expense'
                            : expense.note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF807388),
                          fontSize: 13,
                        ),
                      ),
                    ),

                    // Expense amount
                    trailing: Text(
                      'Rs. ${expense.amount}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF5B2A86),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
),

        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: addExpense,
        backgroundColor: const Color(0xFF5B2A86),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
