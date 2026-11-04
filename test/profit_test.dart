
import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/core/utils/profit.dart';

void main() {

  ProfitCalculator calculator = ProfitCalculator();

  test('Calculate sales', () {
    int sales = calculator.calculateSales([2200, 1500]);

    expect(sales, 3700);
  });

  test('Calculate order profit', () {
    int profit = calculator.calculateOrderProfit(
      2200,
      1200,
      150,
      50,
    );

    expect(profit, 800);
  });

  test('Calculate gross profit', () {
    int profit = calculator.calculateGrossProfit([800, 400]);

    expect(profit, 1200);
  });

  test('Calculate net profit', () {
    int profit = calculator.calculateNetProfit(800, 100);

    expect(profit, 700);
  });

  test('Calculate negative profit', () {
    int profit = calculator.calculateNetProfit(200, 500);

    expect(profit, -300);
  });

}
