import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/features/expenses/expense_model.dart';

void main() {
  group('Expense Model', () {
    test(
      'instantiates with required fields preserving backward compatibility',
      () {
        final expense = Expense(
          category: 'Packaging',
          amount: 450,
          date: DateTime(2026, 11, 6),
        );

        expect(expense.id, isNull);
        expect(expense.category, 'Packaging');
        expect(expense.amount, 450);
        expect(expense.note, '');
        expect(expense.date, DateTime(2026, 11, 6));
      },
    );

    test('instantiates with an explicit id and note', () {
      final expense = Expense(
        id: '550e8400-e29b-41d4-a716-446655440000',
        category: 'Materials',
        amount: 1200,
        note: 'Silk fabric and needles',
        date: DateTime(2026, 11, 5),
      );

      expect(expense.id, '550e8400-e29b-41d4-a716-446655440000');
      expect(expense.category, 'Materials');
      expect(expense.amount, 1200);
      expect(expense.note, 'Silk fabric and needles');
      expect(expense.date, DateTime(2026, 11, 5));
    });

    test('fromJson parses a Supabase response correctly', () {
      final json = {
        'id': 'abc-123-uuid',
        'category': 'Transport',
        'amount': 350,
        'note': 'Rickshaw delivery fare',
        'spent_on': '2026-11-04',
      };

      final expense = Expense.fromJson(json);

      expect(expense.id, 'abc-123-uuid');
      expect(expense.category, 'Transport');
      expect(expense.amount, 350);
      expect(expense.note, 'Rickshaw delivery fare');
      expect(expense.date, DateTime(2026, 11, 4));
    });

    test('fromJson handles null note and null id gracefully', () {
      final json = {
        'id': null,
        'category': 'Utilities',
        'amount': 900,
        'note': null,
        'spent_on': '2026-11-01',
      };

      final expense = Expense.fromJson(json);

      expect(expense.id, isNull);
      expect(expense.category, 'Utilities');
      expect(expense.amount, 900);
      expect(expense.note, '');
      expect(expense.date, DateTime(2026, 11, 1));
    });

    test('toJson generates the expected Supabase payload without exposing id or seller_id', () {
      final expense = Expense(
        id: 'my-uuid',
        category: 'Marketing',
        amount: 1500,
        note: 'Instagram promotion',
        date: DateTime(2026, 11, 2),
      );

      final payload = expense.toJson();

      expect(payload['category'], 'Marketing');
      expect(payload['amount'], 1500);
      expect(payload['note'], 'Instagram promotion');
      expect(payload['spent_on'], '2026-11-02');
      expect(payload.containsKey('id'), isFalse);
      expect(payload.containsKey('seller_id'), isFalse);
    });

    test(
      'copyWith updates specified fields while keeping others unchanged',
      () {
        final original = Expense(
          id: 'orig-id',
          category: 'Packaging',
          amount: 500,
          note: 'Cardboard boxes',
          date: DateTime(2026, 10, 20),
        );

        final modified = original.copyWith(
          amount: 600,
          note: 'Large cardboard boxes',
        );

        expect(modified.id, 'orig-id');
        expect(modified.category, 'Packaging');
        expect(modified.amount, 600);
        expect(modified.note, 'Large cardboard boxes');
        expect(modified.date, DateTime(2026, 10, 20));
      },
    );

    test('copyWith with no arguments returns identical values', () {
      final original = Expense(
        id: 'orig-id-2',
        category: 'Materials',
        amount: 1000,
        note: 'Fabric',
        date: DateTime(2026, 10, 10),
      );

      final copy = original.copyWith();

      expect(copy.id, original.id);
      expect(copy.category, original.category);
      expect(copy.amount, original.amount);
      expect(copy.note, original.note);
      expect(copy.date, original.date);
    });

    test('toJson and fromJson round-trip preserves data integrity', () {
      final original = Expense(
        id: 'round-trip-uuid',
        category: 'Utilities',
        amount: 2500,
        note: 'Electricity bill',
        date: DateTime(2026, 11, 3),
      );

      final json = original.toJson();
      json['id'] = original.id;
      final restored = Expense.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.category, original.category);
      expect(restored.amount, original.amount);
      expect(restored.note, original.note);
      expect(restored.date, original.date);
    });
  });
}
