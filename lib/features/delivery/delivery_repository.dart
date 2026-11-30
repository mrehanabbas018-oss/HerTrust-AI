import 'package:supabase_flutter/supabase_flutter.dart';

import 'delivery_model.dart';

class DeliverySaveResult {
  final DeliveryRecord record;
  final bool isCloudPersisted;
  final String? message;

  const DeliverySaveResult({
    required this.record,
    required this.isCloudPersisted,
    this.message,
  });
}

class DeliveryRepository {
  final SupabaseClient? client;

  DeliveryRepository({this.client, List<DeliveryRecord>? initialRecords}) {
    if (initialRecords != null) {
      _localRecords.addAll(initialRecords);
    }
  }

  SupabaseClient? get supabase {
    if (client != null) return client;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // Session-based in-memory cache to ensure the app functions smoothly
  // even if network connectivity or authentication issues arise.
  final List<DeliveryRecord> _localRecords = [];
  String? loadError;
  String? _cacheSellerId;

  void _checkCacheOwner(String? sellerId) {
    if (_cacheSellerId != null && _cacheSellerId != sellerId) {
      _localRecords.clear();
    }
    _cacheSellerId = sellerId;
  }

  List<DeliveryRecord> getRecords() => List.unmodifiable(_localRecords);

  /// Returns true if any records are held only in temporary session memory
  /// (i.e. not permanently confirmed in the Supabase cloud table).
  bool get hasSessionOnlyRecords => _localRecords.any((r) => r.isSessionOnly);

  /// Alias for backward compatibility with tests
  bool get hasUnsyncedLocalRecords => hasSessionOnlyRecords;

  /// Saves a delivery record.
  /// Attempts Supabase persistence first. Only sets `isCloudPersisted: true` when Supabase
  /// returns the created database row. If Supabase insert fails or table is unavailable,
  /// gracefully falls back to session memory and marks `isCloudPersisted: false`.
  Future<DeliverySaveResult> saveDelivery(DeliveryRecord record) async {
    final client = supabase;
    final user = client?.auth.currentUser;
    _checkCacheOwner(user?.id);

    if (client != null && user != null) {
      try {
        final data = await client
            .from('delivery_records')
            .insert({
              'seller_id': user.id,
              if (record.orderId != null && record.orderId!.trim().isNotEmpty)
                'order_id': record.orderId!.trim(),
              'customer_name': record.customerName,
              'customer_phone': record.customerPhone,
              'delivery_address': record.address,
              'order_items': record.items,
              'delivery_time': record.deliveryTime.toUtc().toIso8601String(),
              'delivery_method': record.deliveryMethod,
              'completed_steps': record.completedSteps.toList()..sort(),
            })
            .select()
            .single();

        final saved = DeliveryRecord.fromJson(data);
        if (client.auth.currentUser?.id != user.id) {
          throw StateError('Your session changed. Reopen Delivery Safety.');
        }
        _localRecords.removeWhere((r) => r.id == saved.id || r.id == record.id);
        _localRecords.insert(0, saved);
        return DeliverySaveResult(
          record: saved,
          isCloudPersisted: true,
          message: 'Permanently saved to Supabase cloud database.',
        );
      } on PostgrestException catch (e) {
        if (client.auth.currentUser?.id != user.id) {
          _checkCacheOwner(client.auth.currentUser?.id);
          throw StateError('Your session changed. Reopen Delivery Safety.');
        }
        return _fallbackToSession(record, reason: e.message);
      } catch (e) {
        if (client.auth.currentUser?.id != user.id) {
          _checkCacheOwner(client.auth.currentUser?.id);
          throw StateError('Your session changed. Reopen Delivery Safety.');
        }
        return _fallbackToSession(record, reason: e.toString());
      }
    }

    return _fallbackToSession(
      record,
      reason: 'No authenticated Supabase user session.',
    );
  }

  DeliverySaveResult _fallbackToSession(
    DeliveryRecord record, {
    String? reason,
  }) {
    final String fallbackId =
        (record.id != null && record.id!.startsWith('session-'))
        ? record.id!
        : 'session-${DateTime.now().microsecondsSinceEpoch}';
    final fallback = record.copyWith(
      id: fallbackId,
      createdAt: record.createdAt ?? DateTime.now(),
    );
    _localRecords.removeWhere((r) => r.id == fallback.id);
    _localRecords.insert(0, fallback);
    return DeliverySaveResult(
      record: fallback,
      isCloudPersisted: false,
      message:
          'Saved in temporary session memory only (will be lost on app restart). Reason: $reason',
    );
  }

  /// Loads delivery records for the current seller from Supabase.
  /// Replaces the session cache with the latest cloud records while preserving
  /// any unpersisted session-only entries.
  Future<List<DeliveryRecord>> loadDeliveries() async {
    loadError = null;
    final client = supabase;
    final user = client?.auth.currentUser;
    _checkCacheOwner(user?.id);

    if (client != null && user != null) {
      try {
        final data = <Map<String, dynamic>>[];
        var offset = 0;
        while (true) {
          final page = await client
              .from('delivery_records')
              .select()
              .eq('seller_id', user.id)
              .order('delivery_time', ascending: false)
              .order('id')
              .range(offset, offset + 499);
          if (client.auth.currentUser?.id != user.id) {
            throw StateError('Session changed');
          }
          if (page.isEmpty) break;
          data.addAll(page);
          offset += page.length;
        }

        final loaded = data.map(DeliveryRecord.fromJson).toList();

        final sessionOnly = _localRecords
            .where((r) => r.isSessionOnly)
            .toList();
        _localRecords.clear();
        _localRecords.addAll(sessionOnly);
        _localRecords.addAll(loaded);
        return getRecords();
      } on PostgrestException catch (_) {
        loadError = 'Unable to refresh cloud deliveries. Showing cached records. Please retry.';
      } catch (_) {
        _checkCacheOwner(client.auth.currentUser?.id);
        loadError = 'Unable to refresh cloud deliveries. Showing cached records. Check your connection and retry.';
      }
    } else {
      loadError =
          'Cloud deliveries are unavailable. Please sign in and refresh.';
    }

    return getRecords();
  }
}
