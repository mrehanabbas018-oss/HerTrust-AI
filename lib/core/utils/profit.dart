import '../models/delivered_order.dart';

class ProfitCalculator {
  // Calculate total sales from delivered orders
  int calculateSales(List<int> deliveredOrders) {
    int total = 0;

    for (int amount in deliveredOrders) {
      total = total + amount;
    }

    return total;
  }

  // Calculate profit earned from one order
  int calculateOrderProfit(
    int saleAmount,
    int productCost,
    int deliveryCost,
    int otherCost,
  ) {
    return saleAmount - productCost - deliveryCost - otherCost;
  }

  // Calculate gross profit from delivered orders
  int calculateGrossProfit(List<int> orderProfits) {
    int total = 0;

    for (int profit in orderProfits) {
      total = total + profit;
    }

    return total;
  }

  // Deduct additional business expenses
  int calculateNetProfit(int grossProfit, int expenses) {
    return grossProfit - expenses;
  }

  // Convenience methods for DeliveredOrder integration
  int calculateSalesFromOrders(List<DeliveredOrder> orders) {
    return orders.fold<int>(0, (sum, o) => sum + o.totalAmount);
  }

  int calculateGrossProfitFromOrders(List<DeliveredOrder> orders) {
    return orders.fold<int>(0, (sum, o) => sum + o.orderProfit);
  }

  int calculateOrderCostsFromOrders(List<DeliveredOrder> orders) {
    return orders.fold<int>(0, (sum, o) => sum + o.totalOrderCost);
  }
}
