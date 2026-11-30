// Unit tests for the CSV export logic used in SettingsScreen.
// These tests exercise the pure Dart helpers independently of Supabase and Flutter.

import 'package:flutter_test/flutter_test.dart';

// ─── Extracted pure-Dart helpers (mirror of SettingsScreen._csvCell / _buildCsv)

import 'package:hertrust_features/core/utils/expense_csv.dart';

void main() {
  group('CSV export helpers', () {
    test('exports decimal amounts and preserves multiline Unicode text', () {
      final csv = buildCsv([
        {
          'category': 'Materials',
          'amount': 12.5,
          'note': 'کپڑا\nSecond line',
          'spent_on': '2026-11-08',
        },
      ]);
      expect(csv, contains('"12.5"'));
      expect(csv, contains('"کپڑا\nSecond line"'));
    });

    test('neutralizes spreadsheet formulas in seller text', () {
      expect(csvCell('=1+1'), '"\'=1+1"');
      expect(csvCell(' @SUM(A1)'), '"\' @SUM(A1)"');
    });
    test('csvCell wraps a plain string in double-quotes', () {
      expect(csvCell('Materials'), '"Materials"');
    });

    test('csvCell escapes embedded double-quotes', () {
      // A note that itself contains a double-quote
      expect(csvCell('Buy "premium" thread'), '"Buy ""premium"" thread"');
    });

    test('csvCell handles empty string', () {
      expect(csvCell(''), '""');
    });

    test('buildCsv produces correct header', () {
      final csv = buildCsv([]);
      final firstLine = csv.split('\n').first;
      expect(firstLine.trim(), 'Category,Amount (Rs.),Note,Date');
    });

    test('buildCsv produces one row per expense', () {
      final rows = [
        {
          'category': 'Packaging',
          'amount': 500,
          'note': 'Boxes',
          'spent_on': '2026-11-01',
        },
        {
          'category': 'Transport',
          'amount': 250,
          'note': 'Fuel',
          'spent_on': '2026-11-05',
        },
      ];
      final lines = buildCsv(rows)
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      // Header + 2 data rows
      expect(lines.length, 3);
    });

    test('buildCsv correctly formats a single expense row', () {
      final rows = [
        {
          'category': 'Materials',
          'amount': 1200,
          'note': 'Fabric',
          'spent_on': '2026-10-15',
        },
      ];
      final csv = buildCsv(rows);
      final dataLine = csv.split('\n')[1].trim();
      expect(dataLine, '"Materials","1200","Fabric","2026-10-15"');
    });

    test('buildCsv handles null/missing note gracefully', () {
      final rows = [
        {
          'category': 'Other',
          'amount': 300,
          'note': null,
          'spent_on': '2026-10-20',
        },
      ];
      final csv = buildCsv(rows);
      final dataLine = csv.split('\n')[1].trim();
      expect(dataLine, '"Other","300","","2026-10-20"');
    });

    test('buildCsv handles amount = 0', () {
      final rows = [
        {
          'category': 'Utilities',
          'amount': 0,
          'note': 'Free trial period',
          'spent_on': '2026-09-01',
        },
      ];
      final csv = buildCsv(rows);
      final dataLine = csv.split('\n')[1].trim();
      expect(dataLine, '"Utilities","0","Free trial period","2026-09-01"');
    });

    test('buildCsv escapes commas-in-notes (quoted field)', () {
      final rows = [
        {
          'category': 'Marketing',
          'amount': 800,
          'note': 'Flyer, brochure',
          'spent_on': '2026-11-03',
        },
      ];
      final csv = buildCsv(rows);
      // The note with a comma must be fully enclosed in quotes
      expect(csv, contains('"Flyer, brochure"'));
    });

    test('buildCsv returns only header for empty expense list', () {
      final csv = buildCsv([]);
      final nonEmpty = csv
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      expect(nonEmpty.length, 1);
      expect(nonEmpty.first.trim(), 'Category,Amount (Rs.),Note,Date');
    });
  });
}
