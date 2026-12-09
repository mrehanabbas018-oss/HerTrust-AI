import 'package:supabase_flutter/supabase_flutter.dart';

import 'expense_model.dart';

class ExpenseRepository {
  final SupabaseClient? client;

  ExpenseRepository({this.client, List<Expense>? initialExpenses}) {
    if (initialExpenses != null) {
      expenses.addAll(initialExpenses);
    }
  }

  SupabaseClient get supabase {
    if (client != null) return client!;
    return Supabase.instance.client;
  }

  List<Expense> expenses = [];

  // Add a new expense to the local cache
  void addExpense(Expense expense) {
    expenses.add(expense);
  }

  // Replace an existing expense in the local cache
  void replaceExpense(Expense updatedExpense) {
    final index = expenses.indexWhere((e) => e.id == updatedExpense.id);
    if (index != -1) {
      expenses[index] = updatedExpense;
    }
  }

  // Remove an expense from the local cache by ID
  void removeExpense(String expenseId) {
    expenses.removeWhere((e) => e.id == expenseId);
  }

  // Get all expenses (returns a copy)
  List<Expense> getExpenses() {
    return List.from(expenses);
  }

  /// Insert a new expense into Supabase and return it with the generated id.
  Future<Expense> saveExpense(Expense expense) async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first');
    }

    try {
      final data = await supabase
          .from('expenses')
          .insert({'seller_id': user.id, ...expense.toJson()})
          .select('id, category, amount, note, spent_on')
          .single();

      final saved = Expense.fromJson(data);
      return saved;
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to save expense: $e');
    }
  }

  /// Load all expenses for the authenticated seller from Supabase.
  Future<List<Expense>> loadExpenses() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first');
    }

    try {
      final data = <Map<String, dynamic>>[];
      var offset = 0;
      while (true) {
        final page = await supabase
            .from('expenses')
            .select('id, category, amount, note, spent_on')
            .eq('seller_id', user.id)
            .order('spent_on', ascending: false)
            .order('id')
            .range(offset, offset + 499);
        if (supabase.auth.currentUser?.id != user.id) {
          throw StateError('Session changed. Please reload expenses.');
        }
        if (page.isEmpty) break;
        data.addAll(page);
        offset += page.length;
      }

      expenses = data.map((row) => Expense.fromJson(row)).toList();
      return getExpenses();
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load expenses: $e');
    }
  }

  /// Update an existing expense in Supabase.
  /// Scoped to the authenticated seller's ID to prevent modifying another seller's records.
  Future<Expense> updateExpense(Expense expense) async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first');
    }

    if (expense.id == null) {
      throw Exception('Cannot update an expense without an id');
    }

    try {
      final data = await supabase
          .from('expenses')
          .update(expense.toJson())
          .eq('id', expense.id!)
          .eq('seller_id', user.id)
          .select('id, category, amount, note, spent_on')
          .single();

      final updated = Expense.fromJson(data);
      replaceExpense(updated);
      return updated;
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to update expense: $e');
    }
  }

  /// Delete an expense from Supabase.
  /// Scoped to the authenticated seller's ID to prevent deleting another seller's records.
  Future<void> deleteExpense(String expenseId) async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first');
    }

    try {
      await supabase
          .from('expenses')
          .delete()
          .eq('id', expenseId)
          .eq('seller_id', user.id);

      removeExpense(expenseId);
    } on PostgrestException catch (e) {
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to delete expense: $e');
    }
  }
}
