import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/share.dart';
import 'order_model.dart';
import 'order_repository.dart';

class RemindersScreen extends ConsumerWidget {
  final String? orderId;
  const RemindersScreen({super.key, this.orderId});
  Future<void> _schedule(
    BuildContext context,
    WidgetRef ref,
    OrderModel order,
    bool payment,
  ) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDate: now,
    );
    if (date == null) return;
    try {
      await ref
          .read(orderRepositoryProvider)
          .setDueDates(
            order.id,
            payment ? date : order.paymentDueAt,
            payment ? order.deliveryDueAt : date,
          );
      ref.invalidate(allOrdersProvider);
      ref.invalidate(orderDetailsProvider(order.id));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to save reminder. Please retry after checking cloud setup.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('Payment & delivery reminders'),
      actions: [
        IconButton(
          onPressed: () => ref.invalidate(allOrdersProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ref
        .watch(allOrdersProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text(
              'Reminders unavailable. Check connection/database setup and refresh.',
            ),
          ),
          data: (orders) {
            final active = orders
                .where(
                  (o) =>
                      o.status != OrderStatus.cancelled &&
                      (orderId == null || o.id == orderId) &&
                      (o.status != OrderStatus.delivered || o.balanceDue > 0),
                )
                .toList();
            if (active.isEmpty) {
              return const Center(
                child: Text('No outstanding payments or deliveries.'),
              );
            }
            return ListView(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'In-app reminders only. Open this screen to review due work; no background notifications or automatic messages are sent.',
                  ),
                ),
                for (final o in active)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.customerName ?? 'Customer',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Outstanding Rs. ${o.balanceDue} · ${o.status.label}',
                          ),
                          if (o.balanceDue > 0)
                            Text(_due('Payment', o.paymentDueAt)),
                          if (o.status != OrderStatus.delivered)
                            Text(_due('Delivery', o.deliveryDueAt)),
                          Wrap(
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    context.push('/orders/${o.id}'),
                                child: const Text('Open order'),
                              ),
                              if (o.balanceDue > 0)
                                TextButton(
                                  onPressed: () =>
                                      _schedule(context, ref, o, true),
                                  child: const Text('Set payment date'),
                                ),
                              if (o.status != OrderStatus.delivered)
                                TextButton(
                                  onPressed: () =>
                                      _schedule(context, ref, o, false),
                                  child: const Text('Set delivery date'),
                                ),
                              if (o.balanceDue > 0)
                                TextButton(
                                  onPressed: () => ShareHelper.openWhatsApp(
                                    phone: o.customerPhone ?? '',
                                    message:
                                        'Salam ${o.customerName ?? ''}, a friendly reminder: Rs. ${o.balanceDue} remains due for your HerTrust order #${o.id.substring(0, 8)}. Please contact me to arrange payment.',
                                  ),
                                  child: const Text('Share reminder'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
  );
  String _due(String label, DateTime? date) {
    if (date == null) return '$label: date not set';
    final today = DateUtils.dateOnly(DateTime.now());
    return '$label: ${date.toLocal().toString().split(' ').first}${date.isBefore(today) ? ' · OVERDUE' : ''}';
  }
}
