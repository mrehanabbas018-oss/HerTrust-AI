import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';
import '../../core/utils/phone.dart';
import 'customer_model.dart';

final customerRepositoryProvider = Provider(
  (ref) => CustomerRepository(ref.watch(supabaseClientProvider)),
);
final customersProvider = FutureProvider.autoDispose((ref) {
  ref.watch(sellerSessionProvider);
  return ref.watch(customerRepositoryProvider).listAll();
});
final customerSearchProvider = FutureProvider.autoDispose
    .family<List<CustomerModel>, String>((ref, query) {
      ref.watch(sellerSessionProvider);
      return ref.watch(customerRepositoryProvider).search(query);
    });
final customerByIdProvider = FutureProvider.autoDispose
    .family<CustomerModel?, String>((ref, id) {
      ref.watch(sellerSessionProvider);
      return ref.watch(customerRepositoryProvider).getById(id);
    });

class CustomerRepository {
  final SupabaseClient _client;
  CustomerRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;
  Future<List<CustomerModel>> fetchCustomers() => listAll();
  Future<List<CustomerModel>> listAll() async {
    final rows = await sellerRows(_client, 'customers');
    final orders = await sellerRows(
      _client,
      'orders',
      columns: 'id,customer_id',
    );
    final counts = <String, int>{};
    for (final order in orders) {
      final id = order['customer_id'] as String;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return rows
        .map(
          (row) => CustomerModel.fromJson({
            ...row,
            'order_count': counts[row['id']] ?? 0,
          }),
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<List<CustomerModel>> search(String query) async {
    final q = query.trim().toLowerCase();
    return (await listAll())
        .where((c) => c.name.toLowerCase().contains(q) || c.phone.contains(q))
        .toList();
  }

  Future<CustomerModel?> getById(String id) async {
    final row = await _client
        .from('customers')
        .select()
        .eq('seller_id', requireSeller(_client))
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : CustomerModel.fromJson(row);
  }

  Future<CustomerModel?> getByPhone(String phone) async {
    final matches = (await listAll()).where(
      (c) => c.phone == PhoneHelper.normalise(phone),
    );
    return matches.isEmpty ? null : matches.first;
  }

  Future<CustomerModel> create({
    required String name,
    required String phone,
    String? address,
  }) async {
    if (name.trim().isEmpty || PhoneHelper.validate(phone) != null) {
      throw ArgumentError('Enter a name and valid phone.');
    }
    try {
      final row = await _client
          .from('customers')
          .insert({
            'seller_id': requireSeller(_client),
            'name': name.trim(),
            'phone': PhoneHelper.normalise(phone),
            'address': address?.trim(),
          })
          .select()
          .single();
      return CustomerModel.fromJson(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw DuplicateCustomerException(await getByPhone(phone));
      }
      rethrow;
    }
  }

  Future<CustomerModel> update(CustomerModel customer) async {
    final row = await _client
        .from('customers')
        .update({
          'name': customer.name.trim(),
          'phone': PhoneHelper.normalise(customer.phone),
          'address': customer.address,
          'blocked': customer.blocked,
        })
        .eq('seller_id', requireSeller(_client))
        .eq('id', customer.id)
        .select()
        .single();
    return CustomerModel.fromJson(row);
  }

  Future<void> archive(String id) => _setBlocked(id, true);
  Future<void> unarchive(String id) => _setBlocked(id, false);
  Future<void> _setBlocked(String id, bool blocked) async {
    await _client
        .from('customers')
        .update({'blocked': blocked})
        .eq('seller_id', requireSeller(_client))
        .eq('id', id)
        .select()
        .single();
  }

  Future<List<Map<String, dynamic>>> recentOrders(
    String customerId, {
    int limit = 10,
  }) async {
    return await _client
        .from('orders')
        .select('id,total,status,created_at,payment_status')
        .eq('seller_id', requireSeller(_client))
        .eq('customer_id', customerId)
        .order('created_at', ascending: false)
        .limit(limit);
  }
}

class DuplicateCustomerException implements Exception {
  final CustomerModel? existing;
  DuplicateCustomerException(this.existing);
  @override
  String toString() => 'A customer with this phone already exists.';
}
