import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase_client.dart';
import 'payment_model.dart';

final paymentRepositoryProvider = Provider(
  (ref) => PaymentRepository(ref.watch(supabaseClientProvider)),
);
final orderPaymentsProvider = FutureProvider.autoDispose
    .family<List<PaymentModel>, String>((ref, id) {
      ref.watch(sellerSessionProvider);
      return ref.watch(paymentRepositoryProvider).listForOrder(id);
    });

class PaymentRepository {
  final SupabaseClient _client;
  PaymentRepository(this._client);
  Future<PaymentModel> recordPayment({
    required String orderId,
    required int amount,
    required PaymentMethod method,
    String? reference,
    String? requestId,
  }) async {
    requireSeller(_client);
    if (amount <= 0) throw ArgumentError('Payment must be positive.');
    final row = await _client.rpc(
      'ht_record_payment',
      params: {
        'p_request_id': requestId ?? const Uuid().v4(),
        'p_order_id': orderId,
        'p_amount': amount,
        'p_method': method.value,
        'p_reference': reference,
      },
    );
    return PaymentModel.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<PaymentModel>> listForOrder(String id) async => (await sellerRows(
    _client,
    'payments',
    orderId: id,
  )).map(PaymentModel.fromJson).toList();
  Future<int> totalPaidForOrder(String id) async =>
      (await listForOrder(id)).fold<int>(0, (sum, p) => sum + p.amount);
}
