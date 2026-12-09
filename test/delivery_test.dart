import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/features/delivery/delivery_model.dart';
import 'package:hertrust_features/features/delivery/delivery_repository.dart';
import 'package:hertrust_features/features/delivery/share_templates.dart';

void main() {
  test('saved checklist remains intact when form checklist is cleared', () {
    final steps = {0, 2};
    final record = DeliveryRecord(
      customerName: 'Seller',
      customerPhone: '03001234567',
      address: 'Meeting point',
      items: 'Parcel',
      deliveryTime: DateTime(2026, 11, 8),
      completedSteps: steps,
    );
    steps.clear();
    expect(record.completedSteps, {0, 2});
    expect(() => record.completedSteps.clear(), throwsUnsupportedError);
  });

  test(
    'failed cloud retry keeps one session record and refresh reports failure',
    () async {
      final repo = DeliveryRepository();
      final first = await repo.saveDelivery(
        DeliveryRecord(
          customerName: 'Seller',
          customerPhone: '03001234567',
          address: 'Meeting point',
          items: 'Parcel',
          deliveryTime: DateTime(2026, 11, 8),
        ),
      );
      final retry = await repo.saveDelivery(first.record);
      expect(retry.isCloudPersisted, isFalse);
      expect(repo.getRecords(), hasLength(1));
      await repo.loadDeliveries();
      expect(repo.loadError, isNotNull);
      expect(repo.getRecords().single.id, first.record.id);
    },
  );
  group('DeliveryRecord Model', () {
    test('instantiates with all fields and defaults', () {
      final now = DateTime(2026, 11, 7, 14, 30);
      final record = DeliveryRecord(
        customerName: 'Ayesha Khan',
        customerPhone: '03001234567',
        address: 'House 12, Street 4, F-7/2, Islamabad',
        items: 'Embroidered Kurti (Size M)',
        deliveryTime: now,
        completedSteps: {0, 1, 2},
      );

      expect(record.customerName, 'Ayesha Khan');
      expect(record.customerPhone, '03001234567');
      expect(record.deliveryMethod, 'Courier or rider');
      expect(record.completedSteps.length, 3);
      expect(record.completedSteps.contains(1), isTrue);
    });

    test('toJson and fromJson preserves data integrity', () {
      final now = DateTime(2026, 11, 7, 14, 30);
      final original = DeliveryRecord(
        id: 'delivery-uuid-1',
        sellerId: 'seller-uuid-1',
        customerName: 'Fatima Ali',
        customerPhone: '03219876543',
        address: 'Plaza 5, Blue Area',
        items: 'Handmade scented candles (Set of 3)',
        deliveryTime: now,
        deliveryMethod: 'Seller delivers',
        completedSteps: {1, 3, 5},
      );

      final json = original.toJson();
      json['id'] = original.id;
      json['seller_id'] = original.sellerId;

      final restored = DeliveryRecord.fromJson(json);

      expect(restored.id, 'delivery-uuid-1');
      expect(restored.sellerId, 'seller-uuid-1');
      expect(restored.customerName, 'Fatima Ali');
      expect(restored.deliveryMethod, 'Seller delivers');
      expect(restored.completedSteps, {1, 3, 5});
    });

    test('copyWith creates modified copy correctly', () {
      final record = DeliveryRecord(
        customerName: 'Zainab Bibi',
        customerPhone: '03331122334',
        address: 'Gulberg III, Lahore',
        items: 'Jewelry Box',
        deliveryTime: DateTime(2026, 11, 8),
      );

      final updated = record.copyWith(
        customerName: 'Zainab Ahmed',
        deliveryMethod: 'Pickup point',
        completedSteps: {0},
      );

      expect(updated.customerName, 'Zainab Ahmed');
      expect(updated.deliveryMethod, 'Pickup point');
      expect(updated.customerPhone, '03331122334');
      expect(updated.completedSteps, {0});
    });
  });

  group('ShareTemplates Utility', () {
    test('formats delivery message with all essential safety information', () {
      final msg = ShareTemplates.deliveryMessage(
        customerName: 'Sana Tariq',
        customerPhone: '03451234567',
        address: 'Sector G-10/4, Islamabad',
        items: '2x Shawls',
        dateTime: '07/11/2026 at 3:00 PM',
        deliveryMethod: 'Seller delivers',
      );

      expect(msg, contains('Customer: Sana Tariq'));
      expect(msg, contains('Phone: 03451234567'));
      expect(msg, contains('Address: Sector G-10/4, Islamabad'));
      expect(msg, contains('Time: 07/11/2026 at 3:00 PM'));
      expect(msg, contains('Delivery method: Seller delivers'));
      expect(msg, contains('Sent from HerTrust AI'));
    });
  });

  group('DeliveryRepository In-Memory Fallback', () {
    test('saves and retrieves records in session with isCloudPersisted false when cloud DB is unavailable', () async {
      final repo = DeliveryRepository();

      final record = DeliveryRecord(
        customerName: 'Maria Qureshi',
        customerPhone: '03005554433',
        address: 'Bahria Town Phase 4',
        items: 'Custom Cake',
        deliveryTime: DateTime(2026, 11, 7, 16, 0),
        completedSteps: {0, 1},
      );

      final result = await repo.saveDelivery(record);

      // Explicitly verifies that when cloud table is not ready,
      // isCloudPersisted is FALSE so the UI communicates temporary storage.
      expect(result.isCloudPersisted, isFalse);
      expect(result.record.id, isNotNull);
      expect(result.record.customerName, 'Maria Qureshi');
      expect(repo.hasUnsyncedLocalRecords, isTrue);

      final records = repo.getRecords();
      expect(records.length, 1);
      expect(records.first.customerName, 'Maria Qureshi');
    });
  });
}
