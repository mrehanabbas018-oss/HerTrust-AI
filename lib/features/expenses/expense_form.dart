import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'expense_model.dart';

class ExpenseForm extends StatefulWidget {
  final Expense? existingExpense;

  const ExpenseForm({super.key, this.existingExpense});

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late String category;
  late DateTime selectedDate;

  final amountController = TextEditingController();
  final noteController = TextEditingController();

  bool get isEditing => widget.existingExpense != null;

  final List<String> categories = [
    'Packaging',
    'Transport',
    'Materials',
    'Marketing',
    'Utilities',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    if (existing != null) {
      category = existing.category;
      selectedDate = existing.date;
      amountController.text = existing.amount.toString();
      noteController.text = existing.note;
    } else {
      category = 'Packaging';
      selectedDate = DateTime.now();
    }
  }

  IconData getCategoryIcon(String name) {
    switch (name) {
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

  Future<void> selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF5B2A86),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  void saveExpense() {
    final amount = int.tryParse(amountController.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final expense = Expense(
      id: widget.existingExpense?.id,
      category: category,
      amount: amount,
      note: noteController.text.trim(),
      date: selectedDate,
    );

    // Return the expense back to the caller for saving/updating
    Navigator.pop(context, expense);
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF5B2A86);
    const darkPurple = Color(0xFF45206B);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),

      appBar: AppBar(
        toolbarHeight: 85,
        backgroundColor: darkPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Expense' : 'Add Expense',
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              isEditing
                  ? 'Update your business expense'
                  : 'Keep your business finances organized',
              style: const TextStyle(fontSize: 12, color: Color(0xFFE9DDF5)),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF45206B), Color(0xFF8956C4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
        ),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Introduction
                Text(
                  isEditing
                      ? 'Update Business Expense'
                      : 'New Business Expense',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: darkPurple,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  isEditing
                      ? 'Modify the details of your spending below.'
                      : 'Enter the details of your spending below.',
                  style: const TextStyle(
                    color: Color(0xFF81758C),
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 22),

                // Expense details card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFF0EAF5)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1045206B),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Amount
                      const Text(
                        'Amount',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: darkPurple,
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.payments_outlined,
                            color: purple,
                          ),
                          prefixText: 'Rs. ',
                          hintText: 'Enter amount',
                          filled: true,
                          fillColor: const Color(0xFFFAF8FC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE9E1F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE9E1F0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: purple,
                              width: 2,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),

                      // Categories
                      const Text(
                        'Expense Category',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: darkPurple,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: categories.map((item) {
                          final selected = category == item;

                          return ChoiceChip(
                            avatar: Icon(
                              getCategoryIcon(item),
                              size: 18,
                              color: selected ? Colors.white : purple,
                            ),
                            label: Text(item),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: purple,
                            backgroundColor: const Color(0xFFF8F5FB),
                            side: BorderSide(
                              color: selected
                                  ? purple
                                  : const Color(0xFFE9E1F0),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : darkPurple,
                              fontWeight: FontWeight.w600,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            onSelected: (_) {
                              setState(() {
                                category = item;
                              });
                            },
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 26),

                      // Note
                      const Text(
                        'Note',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: darkPurple,
                        ),
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        controller: noteController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'What was this expense for? (Optional)',
                          hintStyle: const TextStyle(
                            color: Color(0xFF9B91A5),
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFAF8FC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE9E1F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE9E1F0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: purple,
                              width: 2,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),

                      // Date
                      const Text(
                        'Expense Date',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: darkPurple,
                        ),
                      ),

                      const SizedBox(height: 10),

                      InkWell(
                        onTap: selectDate,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF8FC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE9E1F0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_month_outlined,
                                color: purple,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${selectedDate.day}/'
                                  '${selectedDate.month}/'
                                  '${selectedDate.year}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: darkPurple,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: Color(0xFF8D7C9A),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),

      // Save/Update button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: FilledButton.icon(
            onPressed: saveExpense,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              isEditing ? 'Update Expense' : 'Save Expense',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: purple,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
