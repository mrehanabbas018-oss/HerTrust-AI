import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uses the main application's existing, privately configured client only.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final sellerSessionProvider = StreamProvider<String?>((ref) async* {
  final client = ref.watch(supabaseClientProvider);
  yield client.auth.currentUser?.id;
  yield* client.auth.onAuthStateChange
      .map((event) => event.session?.user.id)
      .distinct();
});

String requireSeller(SupabaseClient client) {
  final id = client.auth.currentUser?.id;
  if (id == null) throw StateError('Please sign in first.');
  return id;
}

/// Paginated reads shared by the new business repositories. Never substitutes
/// demo records for a failed cloud request.
Future<List<Map<String, dynamic>>> sellerRows(
  SupabaseClient client,
  String table, {
  String columns = '*',
  String? orderId,
}) async {
  final seller = requireSeller(client);
  final rows = <Map<String, dynamic>>[];
  while (true) {
    var query = client.from(table).select(columns).eq('seller_id', seller);
    if (orderId != null) query = query.eq('order_id', orderId);
    final page = await query
        .order('created_at', ascending: false)
        .order('id')
        .range(rows.length, rows.length + 499);
    if (requireSeller(client) != seller) {
      throw StateError('Account changed. Please refresh.');
    }
    if (page.isEmpty) break;
    rows.addAll(page);
  }
  return rows;
}
