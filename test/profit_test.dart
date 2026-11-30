import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/core/models/delivered_order.dart';
import 'package:hertrust_features/core/utils/profit.dart';

void main() {
  ProfitCalculator calculator = ProfitCalculator();

  test('Calculate sales', () {
    int sales = calculator.calculateSales([2200, 1500]);

    expect(sales, 3700);
  });

  test('Calculate order profit', () {
    int profit = calculator.calculateOrderProfit(2200, 1200, 150, 50);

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

  test('Calculate sales and profits from DeliveredOrder list', () {
    final order1 = DeliveredOrder(
      id: 'ord-1',
      date: DateTime(2026, 11, 7),
      totalAmount: 2500,
      productCost: 1200,
      deliveryCost: 200,
      otherCost: 50,
      customerName: 'Ayesha Khan',
    );
    final order2 = DeliveredOrder(
      id: 'ord-2',
      date: DateTime(2026, 11, 7),
      totalAmount: 1800,
      productCost: 800,
      deliveryCost: 150,
      otherCost: 0,
      customerName: 'Fatima Zahra',
    );

    expect(order1.totalOrderCost, 1450);
    expect(order1.orderProfit, 1050);
    expect(order2.totalOrderCost, 950);
    expect(order2.orderProfit, 850);

    final orders = [order1, order2];
    expect(calculator.calculateSalesFromOrders(orders), 4300);
    expect(calculator.calculateOrderCostsFromOrders(orders), 2400);
    expect(calculator.calculateGrossProfitFromOrders(orders), 1900);
    expect(calculator.calculateNetProfit(1900, 600), 1300);
  });
}
