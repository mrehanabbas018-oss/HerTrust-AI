import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';
import 'product_model.dart';

final productRepositoryProvider = Provider(
  (ref) => ProductRepository(ref.watch(supabaseClientProvider)),
);
final allProductsProvider = FutureProvider.autoDispose((ref) {
  ref.watch(sellerSessionProvider);
  return ref.watch(productRepositoryProvider).listAll();
});
final productsProvider = FutureProvider.autoDispose(
  (ref) async =>
      (await ref.watch(allProductsProvider.future))
          .where((p) => p.active)
          .toList(),
);
final productByIdProvider = FutureProvider.autoDispose
    .family<ProductModel?, String>((ref, id) {
      ref.watch(sellerSessionProvider);
      return ref.watch(productRepositoryProvider).getById(id);
    });

class ProductRepository {
  final SupabaseClient _client;
  ProductRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;
  Future<List<ProductModel>> listAll() async => (await sellerRows(
    _client,
    'products',
  )).map(ProductModel.fromJson).toList();
  Future<List<ProductModel>> listActive() async =>
      (await listAll()).where((p) => p.active).toList();
  Future<ProductModel?> getById(String id) async {
    final row = await _client
        .from('products')
        .select()
        .eq('seller_id', requireSeller(_client))
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : ProductModel.fromJson(row);
  }

  Future<ProductModel> create({
    required String name,
    required int costPrice,
    required int sellPrice,
    bool active = true,
  }) async {
    _validate(name, costPrice, sellPrice);
    final row = await _client
        .from('products')
        .insert({
          'seller_id': requireSeller(_client),
          'name': name.trim(),
          'cost_price': costPrice,
          'sell_price': sellPrice,
          'active': active,
        })
        .select()
        .single();
    return ProductModel.fromJson(row);
  }

  Future<ProductModel> update(ProductModel product) async {
    _validate(product.name, product.costPrice, product.sellPrice);
    return ProductModel.fromJson(
      await _client
          .from('products')
          .update(product.toUpdateJson())
          .eq('seller_id', requireSeller(_client))
          .eq('id', product.id)
          .select()
          .single(),
    );
  }

  void _validate(String name, int cost, int price) {
    if (name.trim().isEmpty || cost < 0 || price < 0) {
      throw ArgumentError('Enter a product name and non-negative prices.');
    }
  }

  Future<void> setActive(String id, bool active) async {
    await _client
        .from('products')
        .update({'active': active})
        .eq('seller_id', requireSeller(_client))
        .eq('id', id)
        .select()
        .single();
  }

  Future<void> archive(String id) => setActive(id, false);
  Future<void> unarchive(String id) => setActive(id, true);
  Future<bool> delete(String id) async {
    await archive(id);
    return true;
  }
}
