import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hertrust_features/app/integration_router.dart';
import 'package:hertrust_features/features/delivery/delivery_model.dart';
import 'package:hertrust_features/features/delivery/delivery_repository.dart';
import 'package:hertrust_features/features/delivery/delivery_safety_screen.dart';
import 'package:hertrust_features/features/orders/order_item_model.dart';
import 'package:hertrust_features/features/orders/order_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (MethodCall methodCall) async {
        return 'success';
      },
    );
  });
  testWidgets(
    'DeliverySafetyScreen renders trusted contact banner and checklist',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: DeliverySafetyScreen(
            initialTrustedContactName: 'Amina (Sister)',
            initialTrustedContactPhone: '03001112233',
          ),
        ),
      );

      // Verify app bar title
      expect(find.text('Delivery Safety'), findsOneWidget);

      // Verify trusted contact banner displays the contact name and phone
      expect(find.text('Trusted Contact: Amina (Sister)'), findsOneWidget);
      expect(find.text('Phone: 03001112233'), findsOneWidget);

      // Verify delivery method choices exist
      expect(find.text('Courier or rider'), findsOneWidget);
      expect(find.text('Pickup point'), findsOneWidget);
      expect(find.text('Seller delivers'), findsOneWidget);

      // Verify checklist steps exist
      expect(
        find.text('Share delivery details with a trusted contact'),
        findsOneWidget,
      );

      // Initially 0 of 6 checked
      expect(find.text('0 of 6 checked'), findsOneWidget);

      // Tap first checkbox
      final firstCheckbox = find.byType(Checkbox).first;
      await tester.tap(firstCheckbox);
      await tester.pumpAndSettle();

      // Verify counter updated to 1 of 6 checked
      expect(find.text('1 of 6 checked'), findsOneWidget);
    },
  );

  testWidgets(
    'DeliverySafetyScreen shows warning when Seller delivers is selected',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const MaterialApp(home: DeliverySafetyScreen()));

      // Tap 'Seller delivers' choice chip
      await tester.tap(find.text('Seller delivers'));
      await tester.pumpAndSettle();

      // Verify caution banner appears
      expect(
        find.text(
          'Personal delivery requires extra care. Prefer a public meeting point and keep a trusted contact informed.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('DeliverySafetyScreen validates required fields on submission', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: DeliverySafetyScreen()));

    // Tap the submit button
    final submitButton = find.text('Share & Save Delivery');
    expect(submitButton, findsOneWidget);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    // Verify field validation errors are shown
    expect(find.text('Please enter customer name'), findsOneWidget);
    expect(find.text('Please enter customer phone number'), findsOneWidget);
    expect(find.text('Please enter delivery address'), findsOneWidget);
    expect(find.text('Please enter order items'), findsOneWidget);
  });

  testWidgets(
    'DeliverySafetyScreen displays saved records with cloud vs session badges',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Add one cloud-saved record and one session-only record
      final cloudRecord = DeliveryRecord(
        id: '550e8400-e29b-41d4-a716-446655440000',
        customerName: 'Khadija Bibi',
        customerPhone: '03009988776',
        address: 'Street 9, Sector I-8/2',
        items: 'Winter Shawl',
        deliveryTime: DateTime(2026, 11, 7, 14, 0),
      );

      final sessionRecord = DeliveryRecord(
        id: 'session-123456789',
        customerName: 'Samina Noor',
        customerPhone: '03112233445',
        address: 'Plaza 1, F-6 Markaz',
        items: 'Handmade Bag',
        deliveryTime: DateTime(2026, 11, 7, 16, 30),
      );

      final repo = DeliveryRepository(
        initialRecords: [cloudRecord, sessionRecord],
      );

      await tester.pumpWidget(
        MaterialApp(home: DeliverySafetyScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      // Verify both records are rendered in the list
      expect(find.text('Khadija Bibi'), findsOneWidget);
      expect(find.text('Samina Noor'), findsOneWidget);

      // Verify cloud vs session badges
      expect(find.text('☁️ Cloud Saved'), findsOneWidget);
      expect(find.text('⚠️ Session-Only'), findsOneWidget);

      // Verify the temporary session storage warning banner is displayed
      expect(find.textContaining('Temporary Session Storage:'), findsOneWidget);
    },
  );

  testWidgets(
    'DeliverySafetyScreen populateFormFromRecord populates form fields',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final repo = DeliveryRepository();
      // Save a record
      await repo.saveDelivery(
        DeliveryRecord(
          id: '550e8400-e29b-41d4-a716-446655440000',
          customerName: 'Zainab Ahmed',
          customerPhone: '03001234567',
          address: 'Bahria Town Block C',
          items: 'Handmade Candles',
          deliveryTime: DateTime(2026, 11, 7, 15, 0),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: DeliverySafetyScreen(repository: repo)),
      );

      // Verify record displays in saved list
      expect(find.text('Zainab Ahmed'), findsOneWidget);

      // Tap "Use in Form"
      await tester.tap(find.text('Use in Form'));
      await tester.pumpAndSettle();

      // Verify form fields were populated
      expect(
        find.widgetWithText(TextFormField, 'Zainab Ahmed'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, '03001234567'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Bahria Town Block C'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextFormField, 'Handmade Candles'),
        findsOneWidget,
      );
    },
  );

  testWidgets('DeliverySafetyScreen Clear Form button resets form fields', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: DeliverySafetyScreen()));
    await tester.pumpAndSettle();

    // Enter details into customer name
    final nameField = find.widgetWithText(TextFormField, 'Customer Name');
    await tester.enterText(nameField, 'Ayesha Malik');
    await tester.pumpAndSettle();

    expect(find.text('Ayesha Malik'), findsOneWidget);

    // Tap "Clear Form for New Delivery"
    final clearBtn = find.text('Clear Form for New Delivery');
    expect(clearBtn, findsOneWidget);
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();

    // Verify field is now cleared
    expect(find.text('Ayesha Malik'), findsNothing);
  });

  testWidgets(
    'BusinessHub displays Deliveries navigation tile between Payments and Money and routes to /deliveries',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final router = GoRouter(
        initialLocation: '/business',
        routes: [
          GoRoute(path: '/business', builder: (_, _) => const BusinessHub()),
          GoRoute(
            path: '/deliveries',
            builder: (_, _) =>
                const Scaffold(body: Text('Deliveries Screen Target')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.text('Deliveries'), findsOneWidget);

      await tester.tap(find.text('Deliveries'));
      await tester.pumpAndSettle();

      expect(find.text('Deliveries Screen Target'), findsOneWidget);
    },
  );

  testWidgets(
    'DeliverySafetyScreen links delivery record to active order and auto-populates fields',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final activeOrder = OrderModel(
        id: '990e8400-e29b-41d4-a716-446655440099',
        sellerId: 'seller-uuid-1',
        customerId: 'customer-uuid-1',
        customerName: 'Fatima Zahra',
        customerPhone: '03009876543',
        status: OrderStatus.confirmed,
        deliveryMethod: DeliveryMethod.courier,
        deliveryAddress: 'House 15, Sector F-8/3, Islamabad',
        deliveryCost: 250,
        otherCost: 50,
        advanceAmount: 1000,
        total: 4500,
        paymentStatus: PaymentStatus.partial,
        riskScore: 20,
        riskLevel: 'low',
        riskReasons: [],
        createdAt: DateTime(2026, 11, 15),
        deliveryDueAt: DateTime(2026, 11, 18, 14, 0),
        items: [
          const OrderItemModel(
            productName: 'Silk Stole',
            quantity: 2,
            unitPrice: 2125,
            unitCost: 1500,
          ),
        ],
      );

      final repo = DeliveryRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: DeliverySafetyScreen(
            repository: repo,
            initialOrders: [activeOrder],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open the dropdown
      final dropdown = find.byType(DropdownButtonFormField<String?>);
      expect(dropdown, findsOneWidget);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      // Tap the order item in dropdown
      final orderItem = find.textContaining('Fatima Zahra').last;
      await tester.tap(orderItem);
      await tester.pumpAndSettle();

      // Verify fields auto-populated
      expect(
        find.widgetWithText(TextFormField, 'Fatima Zahra'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, '03009876543'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'House 15, Sector F-8/3, Islamabad'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextFormField, 'Silk Stole × 2'),
        findsOneWidget,
      );

      // Save delivery
      await tester.tap(find.text('Share & Save Delivery'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify record is saved with orderId
      final savedRecords = repo.getRecords();
      expect(savedRecords, hasLength(1));
      expect(
        savedRecords.first.orderId,
        '990e8400-e29b-41d4-a716-446655440099',
      );
      expect(savedRecords.first.customerName, 'Fatima Zahra');

      // Verify "Linked Order" badge is visible
      expect(find.textContaining('Linked Order #990e8400'), findsOneWidget);
    },
  );

  testWidgets(
    'DeliverySafetyScreen saves standalone delivery with orderId null and shows Standalone Delivery badge',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final repo = DeliveryRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: DeliverySafetyScreen(repository: repo, initialOrders: []),
        ),
      );
      await tester.pumpAndSettle();

      // Enter details manually for standalone delivery
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer Name'),
        'Maryam Bibi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer Phone'),
        '03215556677',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Delivery Address'),
        'Street 4, Rawalpindi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Order Items'),
        'Custom Cushion Covers',
      );
      await tester.pumpAndSettle();

      // Save delivery
      await tester.tap(find.text('Share & Save Delivery'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify saved record has orderId == null
      final savedRecords = repo.getRecords();
      expect(savedRecords, hasLength(1));
      expect(savedRecords.first.orderId, isNull);
      expect(savedRecords.first.customerName, 'Maryam Bibi');

      // Verify Standalone Delivery badge is visible
      expect(find.text('Standalone Delivery'), findsOneWidget);
    },
  );
}
