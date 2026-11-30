import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../orders/order_model.dart';
import '../orders/order_repository.dart';
import 'payment_model.dart';
import 'payment_repository.dart';

class PaymentsScreen extends ConsumerWidget {
  final String? orderId;
  const PaymentsScreen({super.key, this.orderId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(allOrdersProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments'),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(allOrdersProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text(
            'Unable to load payments. Check connection and database setup, then refresh.',
          ),
        ),
        data: (list) {
          final visible = list
              .where((o) => orderId == null || o.id == orderId)
              .toList();
          if (visible.isEmpty) {
            return const Center(child: Text('No orders to track yet.'));
          }
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Record money you have received. This does not transfer funds or verify bank transactions.',
                ),
              ),
              for (final order in visible)
                Card(
                  child: ExpansionTile(
                    title: Text(
                      '${order.customerName ?? 'Customer'} · Rs. ${order.total}',
                    ),
                    subtitle: Text(
                      '${order.status.label} · Paid Rs. ${order.advanceAmount} · Outstanding Rs. ${order.balanceDue}',
                    ),
                    children: [
                      ref
                          .watch(orderPaymentsProvider(order.id))
                          .when(
                            loading: () => const LinearProgressIndicator(),
                            error: (_, _) => const ListTile(
                              title: Text(
                                'Payment history unavailable. Refresh to retry.',
                              ),
                            ),
                            data: (payments) => Column(
                              children: [
                                for (final p in payments)
                                  ListTile(
                                    title: Text(
                                      'Rs. ${p.amount} · ${p.method.label}',
                                    ),
                                    subtitle: Text(
                                      p.createdAt
                                          .toLocal()
                                          .toString()
                                          .split('.')
                                          .first,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      FilledButton.icon(
                        onPressed:
                            order.balanceDue <= 0 ||
                                order.status == OrderStatus.cancelled
                            ? null
                            : () async {
                                await showDialog<void>(
                                  context: context,
                                  builder: (_) => _PaymentDialog(order: order),
                                );
                              },
                        icon: const Icon(Icons.add),
                        label: const Text('Record received payment'),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  final OrderModel order;
  const _PaymentDialog({required this.order});
  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final amount = TextEditingController();
  final reference = TextEditingController();
  final requestId = const Uuid().v4();
  PaymentMethod method = PaymentMethod.cash;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final value = int.tryParse(amount.text.trim());
    if (value == null || value <= 0 || value > widget.order.balanceDue) {
      setState(
        () => error = 'Enter a positive whole-rupee amount within the outstanding balance.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(paymentRepositoryProvider)
          .recordPayment(
            orderId: widget.order.id,
            amount: value,
            method: method,
            reference: reference.text.trim(),
            requestId: requestId,
          );
      ref.invalidate(allOrdersProvider);
      ref.invalidate(ordersListProvider);
      ref.invalidate(orderDetailsProvider(widget.order.id));
      ref.invalidate(orderPaymentsProvider(widget.order.id));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Payment not confirmed. Check connection/database setup and retry; the same request will not be recorded twice.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('Record payment'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amount,
              enabled: !busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount received (Rs.)',
              ),
            ),
            DropdownButtonFormField<PaymentMethod>(
              initialValue: method,
              items: [
                for (final m in PaymentMethod.values)
                  DropdownMenuItem(value: m, child: Text(m.label)),
              ],
              onChanged: busy ? null : (m) => setState(() => method = m!),
            ),
            TextField(
              controller: reference,
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'Reference (optional)',
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Saving...' : 'Record'),
        ),
      ],
    ),
  );
}
