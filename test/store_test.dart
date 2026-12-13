import 'dart:convert';

import 'package:artic_sentinel/store/checkout_screens.dart';
import 'package:artic_sentinel/store/manage_screens.dart';
import 'package:artic_sentinel/store/manage_settings.dart';
import 'package:artic_sentinel/store/shop_screens.dart';
import 'package:artic_sentinel/store/store_api.dart';
import 'package:artic_sentinel/store/store_cart.dart';
import 'package:artic_sentinel/widgets/mobile_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _base = 'https://api.test/';
StoreApi _api() => StoreApi(baseUrl: _base);

Map<String, dynamic> storeJson({
  String slug = 'leon-co',
  String name = 'Leon Co',
  bool delivery = true,
  bool collection = true,
  List<String> payments = const ['pay_later'],
}) =>
    {
      'slug': slug,
      'name': name,
      'tagline': 'Refrigeration spares',
      'description': 'Parts and gas.',
      'logo_url': null,
      'supplier': {
        'legal_name': 'Leon Co (Pty) Ltd',
        'registration_number': '2020/123456/07',
        'vat_number': '4123456789',
        'email': 'orders@leon.test',
        'phone': '011 555 0101',
        'address': '1 Main Rd, Sandton',
      },
      'returns_policy': 'Returns within 14 days.',
      'delivery': {
        'offered': delivery,
        'fee': '45.00',
        'free_over': '1000.00',
        'areas': ['Sandton', '2196'],
        'time': '2 to 4 working days',
      },
      'collection': {
        'offered': collection,
        'address': '1 Main Rd, Sandton',
        'hours': 'Mon to Fri 8 to 4',
      },
      'payment_methods': payments,
      'pay_later_instructions': 'EFT to FNB 123, reference your order.',
      'products': [productJson(12)],
    };

Map<String, dynamic> productJson(int id,
        {String name = 'Door seal',
        String price = '120.50',
        Object? stock,
        Map<String, dynamic>? store}) =>
    {
      'id': id,
      'name': name,
      'description': 'Fits most cold rooms.',
      'category': 'Spares',
      'sku': 'DS-$id',
      'price': price,
      'compare_at_price': null,
      'stock': stock,
      'in_stock': true,
      'is_active': true,
      'sort_order': 0,
      'images': [],
      if (store != null) 'store': store,
    };

Map<String, dynamic> manageOrderJson(
        {String status = 'confirmed',
        List<String> next = const ['packed', 'dispatched', 'cancelled'],
        bool canMarkPaid = false}) =>
    {
      'reference': 'AS-1001',
      'status': status,
      'status_label': status[0].toUpperCase() + status.substring(1),
      'created_at': '2026-12-13T09:30:00+00:00',
      'fulfilment': 'delivery',
      'payment_method': 'pay_later',
      'payment_status': 'unpaid',
      'can_pay_online': false,
      'items': [
        {
          'name': 'Door seal',
          'sku': 'DS-12',
          'unit_price': '120.50',
          'quantity': 2,
          'line_total': '241.00',
          'product_id': 12
        }
      ],
      'subtotal': '241.00',
      'delivery_fee': '45.00',
      'total': '286.00',
      'currency': 'ZAR',
      'address': {
        'line1': '5 Oak Ave',
        'line2': '',
        'suburb': 'Sandton',
        'city': 'Johannesburg',
        'province': 'Gauteng',
        'postal_code': '2196'
      },
      'collection': null,
      'courier': '',
      'tracking_number': '',
      'tracking_url': '',
      'pay_later_instructions': 'EFT',
      'store': {
        'slug': 'leon-co',
        'name': 'Leon Co',
        'email': 'orders@leon.test',
        'phone': '011',
        'returns_policy': '14 days'
      },
      'events': [
        {
          'title': 'Order placed',
          'status': 'new',
          'note': '',
          'by_store': false,
          'at': '2026-12-13T09:30:00+00:00'
        }
      ],
      'customer': {
        'name': 'Thandi M',
        'email': 'thandi@example.com',
        'phone': '082 000 0000'
      },
      'customer_note': 'Gate code 1234',
      'paid_at': null,
      'next_statuses': [
        for (final s in next) {'status': s, 'label': statusLabel(s)}
      ],
      'can_mark_paid': canMarkPaid,
    };

Map<String, dynamic> manageStoreJson({bool published = false}) => {
      ...storeJson(),
      'is_published': published,
      'legal_name': 'Leon Co (Pty) Ltd',
      'registration_number': '',
      'vat_number': '',
      'contact_email': 'orders@leon.test',
      'contact_phone': '011 555 0101',
      'physical_address': '1 Main Rd',
      'returns_policy': '',
      'order_email': '',
      'offers_delivery': true,
      'delivery_fee': '45.00',
      'free_delivery_over': null,
      'delivery_areas': ['Sandton', 'Randburg'],
      'delivery_time': '',
      'offers_collection': false,
      'collection_address': '',
      'collection_hours': '',
      'accepts_paystack': false,
      'accepts_pay_later': true,
      'pay_later_instructions': 'EFT',
      'paystack': {
        'available': false,
        'linked': false,
        'bank_name': '',
        'account_last4': ''
      },
      'public_url': 'https://uat.articsentinel.com/store/leon-co',
    };

Future<void> _pump(WidgetTester tester, Widget child,
    {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
      MaterialApp(theme: articMobileTheme(), home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('models', () {
    test('format rand amounts like invoices', () {
      expect(formatRand(1234.5), 'R 1 234.50');
      expect(formatRand(0), 'R 0.00');
      expect(formatRand(45), 'R 45.00');
      expect(formatRand(1234567.891), 'R 1 234 567.89');
      expect(formatRand(null), '—');
    });

    test('store and product parse string amounts defensively', () {
      final store = ShopStore.fromJson({
        ...storeJson(payments: ['pay_later', 'bogus', 'paystack']),
        'product_count': '3',
      });
      expect(store.name, 'Leon Co');
      expect(store.delivery.fee, 45.0);
      expect(store.delivery.freeOver, 1000.0);
      expect(store.delivery.feeFor(999.99), 45.0);
      expect(store.delivery.feeFor(1000), 0);
      expect(store.delivery.areas, ['Sandton', '2196']);
      expect(store.paymentMethods, ['pay_later', 'paystack']);
      expect(store.acceptsPaystack, isTrue);
      expect(store.productCount, 3);
      expect(store.supplier.legalName, 'Leon Co (Pty) Ltd');
      expect(store.products.single.price, 120.5);

      final p = StoreProduct.fromJson({
        ...productJson(7, price: '1 234.50', stock: 0),
        'compare_at_price': '1500.00',
        'in_stock': false,
        'images': [
          {'id': 1, 'url': 'https://img.test/a.jpg'},
          {'id': 2, 'url': ''},
        ],
        'store': {'slug': 'leon-co', 'name': 'Leon Co'},
      });
      expect(p.price, 1234.5);
      expect(p.compareAtPrice, 1500.0);
      expect(p.onSale, isTrue);
      expect(p.stock, 0);
      expect(p.stockLabel, 'Out of stock');
      expect(p.images.map((i) => i.id), [1]);
      expect(p.storeSlug, 'leon-co');

      final untracked = StoreProduct.fromJson(productJson(8));
      expect(untracked.stock, isNull);
      expect(untracked.stockLabel, 'In stock');

      // Junk never throws.
      expect(ShopStore.fromJson('nonsense').name, '');
      expect(StoreProduct.fromJson({'price': 'abc'}).price, 0);
      expect(StoreOrder.fromJson(null).items, isEmpty);
    });

    test('managed order, rows and counts parse', () {
      final o = StoreOrder.fromJson(manageOrderJson(canMarkPaid: true));
      expect(o.total, 286.0);
      expect(o.deliveryFee, 45.0);
      expect(o.items.single.lineTotal, 241.0);
      expect(o.address!.lines, contains('Johannesburg 2196'));
      expect(o.nextStatuses.map((s) => s.status),
          ['packed', 'dispatched', 'cancelled']);
      expect(o.canMarkPaid, isTrue);
      expect(o.customerName, 'Thandi M');
      expect(o.customerNote, 'Gate code 1234');

      final page = OrdersPage.fromJson({
        'orders': [
          {
            'reference': 'AS-1',
            'status': 'new',
            'total': '99.90',
            'item_count': 3,
            'store': {'slug': 'leon-co', 'name': 'Leon Co'}
          }
        ],
        'total': 1,
        'counts': {'new': 1, 'open': '1'},
      });
      expect(page.orders.single.total, 99.9);
      expect(page.orders.single.label, 'New');
      expect(page.counts, {'new': 1, 'open': 1});

      final managed = ManageStoreResponse.fromJson({
        'store': null,
        'defaults': {'name': 'Leon Co', 'contact_email': 'a@b.co'}
      });
      expect(managed.store, isNull);
      expect(managed.defaults['name'], 'Leon Co');
      final m = ManagedStore.fromJson(manageStoreJson());
      expect(m.deliveryFee, 45.0);
      expect(m.freeDeliveryOver, isNull);
      expect(m.deliveryAreas, ['Sandton', 'Randburg']);
      expect(m.paystack.available, isFalse);
    });
  });

  group('cart', () {
    test('holds one store at a time and persists', () async {
      final a = StoreProduct.fromJson(productJson(1));
      final b = StoreProduct.fromJson(productJson(2, name: 'Fan motor'));
      final cart = StoreCart();
      await cart.load();
      expect(
          await cart.add(
              storeSlug: 'leon-co', storeName: 'Leon Co', product: a),
          CartAddResult.added);
      expect(
          await cart.add(
              storeSlug: 'leon-co',
              storeName: 'Leon Co',
              product: a,
              quantity: 2),
          CartAddResult.added);
      expect(cart.lines.single.quantity, 3);

      expect(await cart.add(storeSlug: 'other', storeName: 'Other', product: b),
          CartAddResult.otherStore);
      expect(cart.storeSlug, 'leon-co');
      expect(cart.lines.map((l) => l.productId), [1]);

      expect(
          await cart.add(
              storeSlug: 'other',
              storeName: 'Other',
              product: b,
              replace: true),
          CartAddResult.added);
      expect(cart.storeSlug, 'other');
      expect(cart.lines.map((l) => l.productId), [2]);

      final reloaded = StoreCart();
      await reloaded.load();
      expect(reloaded.storeSlug, 'other');
      expect(reloaded.lines.single.name, 'Fan motor');
      expect(reloaded.checkoutItems, [
        {'product_id': 2, 'quantity': 1}
      ]);
    });

    test('never adds more than the tracked stock', () async {
      final cart = StoreCart();
      await cart.load();
      await cart.add(
          storeSlug: 's',
          storeName: 'S',
          product: StoreProduct.fromJson(productJson(3, stock: 2)),
          quantity: 5);
      expect(cart.lines.single.quantity, 2);
      await cart.setQuantity(3, 0);
      expect(cart.isEmpty, isTrue);
      expect(cart.storeSlug, '');
    });

    testWidgets('adding from another store asks before replacing the cart',
        (tester) async {
      final cart = StoreCart();
      await tester.runAsync(() async {
        await cart.load();
        await cart.add(
            storeSlug: 'leon-co',
            storeName: 'Leon Co',
            product: StoreProduct.fromJson(productJson(1)));
      });
      await http.runWithClient(() async {
        await _pump(
            tester, ProductDetailScreen(productId: 2, api: _api(), cart: cart));
        expect(find.text('Fan motor'), findsWidgets);
        await tester.tap(find.byKey(const ValueKey('product-add-to-cart')));
        await tester.pumpAndSettle();
        expect(find.text('Start a new cart?'), findsOneWidget);
        await tester.tap(find.text('Keep my cart'));
        await tester.pumpAndSettle();
        expect(cart.storeSlug, 'leon-co');

        await tester.tap(find.byKey(const ValueKey('product-add-to-cart')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Replace cart'));
        await tester.pumpAndSettle();
        expect(cart.storeSlug, 'frost');
        expect(cart.lines.map((l) => l.productId), [2]);
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async =>
              request.url.path == '/api/store/products/2/'
                  ? _json(productJson(2,
                      name: 'Fan motor',
                      store: {'slug': 'frost', 'name': 'Frost Ltd'}))
                  : _json({'error': 'Not found.'}, 404)));
    });
  });

  group('checkout', () {
    Future<StoreCart> filledCart(WidgetTester tester) async {
      final cart = StoreCart();
      await tester.runAsync(() async {
        await cart.load();
        await cart.add(
            storeSlug: 'leon-co',
            storeName: 'Leon Co',
            product: StoreProduct.fromJson(productJson(12)),
            quantity: 2);
      });
      return cart;
    }

    Future<void> fillIn(WidgetTester tester) async {
      Future<void> type(String label, String text) async {
        final field = find.widgetWithText(TextField, label);
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
      }

      await type('Full name', 'Thandi M');
      await type('Email', 'thandi@example.com');
      await type('Phone number', '0820000000');
      await tester
          .ensureVisible(find.byKey(const ValueKey('fulfilment-delivery')));
      await tester.tap(find.byKey(const ValueKey('fulfilment-delivery')));
      await tester.pumpAndSettle();
      await type('Street address', '5 Oak Ave');
      await type('City', 'Pretoria');
      await type('Postal code', '0001');
    }

    testWidgets('shows the server error next to the field it names',
        (tester) async {
      final cart = await filledCart(tester);
      Map<String, dynamic>? sent;
      await http.runWithClient(() async {
        await _pump(tester, CheckoutScreen(api: _api(), cart: cart));
        expect(find.text('Your order from Leon Co'), findsOneWidget);
        // Only the store's methods; the single one is chosen.
        expect(find.byKey(const ValueKey('payment-pay_later')), findsOneWidget);
        expect(find.byKey(const ValueKey('payment-paystack')), findsNothing);
        expect(
            find.text('EFT to FNB 123, reference your order.'), findsWidgets);

        await fillIn(tester);
        // Terms not accepted: the app stops before sending.
        await tester.ensureVisible(find.byKey(const ValueKey('place-order')));
        await tester.tap(find.byKey(const ValueKey('place-order')));
        await tester.pumpAndSettle();
        expect(
            find.text("Please accept the store's delivery and returns terms."),
            findsOneWidget);
        expect(sent, isNull);

        await tester.ensureVisible(find.byKey(const ValueKey('accept-terms')));
        await tester.tap(find.byKey(const ValueKey('accept-terms')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('place-order')));
        await tester.tap(find.byKey(const ValueKey('place-order')));
        await tester.pumpAndSettle();

        expect(sent, isNotNull);
        expect(sent!['store'], 'leon-co');
        expect(sent!['items'], [
          {'product_id': 12, 'quantity': 2}
        ]);
        expect(sent!['fulfilment'], 'delivery');
        expect(sent!['payment_method'], 'pay_later');
        expect(sent!['accept_terms'], isTrue);
        expect(sent!['city'], 'Pretoria');

        const message =
            'Leon Co does not deliver to that area yet. You can collect instead.';
        final city =
            tester.widget<TextField>(find.widgetWithText(TextField, 'City'));
        expect(city.decoration!.errorText, message);
        final street = tester.widget<TextField>(
            find.widgetWithText(TextField, 'Street address'));
        expect(street.decoration!.errorText, isNull);
        expect(cart.isEmpty, isFalse, reason: 'a failed order keeps the cart');
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async {
                if (request.method == 'GET' &&
                    request.url.path == '/api/store/stores/leon-co/') {
                  return _json(storeJson());
                }
                if (request.method == 'POST' &&
                    request.url.path == '/api/store/checkout/') {
                  sent = jsonDecode(request.body) as Map<String, dynamic>;
                  return _json({
                    'error':
                        'Leon Co does not deliver to that area yet. You can collect instead.',
                    'field': 'city'
                  }, 400);
                }
                return _json({'error': 'Not found.'}, 404);
              }));
    });

    testWidgets('an error without a known field shows above the button',
        (tester) async {
      final cart = await filledCart(tester);
      await http.runWithClient(() async {
        await _pump(tester, CheckoutScreen(api: _api(), cart: cart));
        await fillIn(tester);
        await tester.ensureVisible(find.byKey(const ValueKey('accept-terms')));
        await tester.tap(find.byKey(const ValueKey('accept-terms')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('place-order')));
        await tester.tap(find.byKey(const ValueKey('place-order')));
        await tester.pumpAndSettle();
        expect(find.text('Only 1 of Door seal left in stock.'), findsOneWidget);
      },
          () => MockClient((request) async {
                if (request.url.path == '/api/store/stores/leon-co/') {
                  return _json(storeJson());
                }
                return _json({
                  'error': 'Only 1 of Door seal left in stock.',
                  'field': 'items'
                }, 400);
              }));
    });
  });

  group('store management', () {
    testWidgets('status buttons come only from next_statuses', (tester) async {
      final posted = <Map<String, dynamic>>[];
      await http.runWithClient(() async {
        await _pump(tester,
            ManageOrderScreen(companyId: 7, reference: 'AS-1001', api: _api()));
        for (final s in ['packed', 'dispatched', 'cancelled']) {
          expect(find.byKey(ValueKey('status-action-$s')), findsOneWidget,
              reason: s);
        }
        for (final s in [
          'confirmed',
          'ready_for_collection',
          'delivered',
          'collected',
          'mark-paid'
        ]) {
          expect(find.byKey(ValueKey('status-action-$s')), findsNothing,
              reason: s);
        }
        expect(find.text('Thandi M'), findsWidgets);
        expect(find.text('Gate code 1234'), findsOneWidget);

        // Dispatch asks for the courier and tracking.
        await tester.ensureVisible(
            find.byKey(const ValueKey('status-action-dispatched')));
        await tester
            .tap(find.byKey(const ValueKey('status-action-dispatched')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('dispatch-courier')), findsOneWidget);
        expect(find.byKey(const ValueKey('dispatch-tracking-number')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('dispatch-tracking-url')),
            findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('status-confirm')));
        await tester.pumpAndSettle();
        expect(find.text('Enter the courier.'), findsOneWidget);
        expect(posted, isEmpty);

        await tester.enterText(
            find.byKey(const ValueKey('dispatch-courier')), 'The Courier Guy');
        await tester.enterText(
            find.byKey(const ValueKey('dispatch-tracking-number')), 'TCG123');
        await tester.enterText(
            find.byKey(const ValueKey('status-note')), 'On its way');
        await tester.tap(find.byKey(const ValueKey('status-confirm')));
        await tester.pumpAndSettle();

        expect(posted.single, {
          'status': 'dispatched',
          'note': 'On its way',
          'courier': 'The Courier Guy',
          'tracking_number': 'TCG123',
        });
        expect(find.byKey(const ValueKey('status-action-delivered')),
            findsOneWidget);
        expect(
            find.byKey(const ValueKey('status-action-packed')), findsNothing);
        expect(find.text('TCG123'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async {
                final path = request.url.path;
                if (request.method == 'GET' &&
                    path == '/api/store/manage/7/orders/AS-1001/') {
                  return _json({'order': manageOrderJson()});
                }
                if (request.method == 'POST' &&
                    path == '/api/store/manage/7/orders/AS-1001/status/') {
                  posted.add(jsonDecode(request.body) as Map<String, dynamic>);
                  return _json({
                    'order': {
                      ...manageOrderJson(
                          status: 'dispatched',
                          next: ['delivered', 'cancelled']),
                      'courier': 'The Courier Guy',
                      'tracking_number': 'TCG123',
                    }
                  });
                }
                return _json({'error': 'Not found.'}, 404);
              }));
    });

    testWidgets('mark as paid appears only when the order allows it',
        (tester) async {
      await http.runWithClient(() async {
        await _pump(tester,
            ManageOrderScreen(companyId: 7, reference: 'AS-1001', api: _api()));
        expect(find.byKey(const ValueKey('status-action-mark-paid')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('status-action-delivered')),
            findsOneWidget);
        expect(
            find.byKey(const ValueKey('status-action-packed')), findsNothing);
      },
          () => MockClient((request) async => _json({
                'order': manageOrderJson(
                    status: 'dispatched',
                    next: ['delivered'],
                    canMarkPaid: true)
              })));
    });

    testWidgets('publishing shows the server error when details are missing',
        (tester) async {
      Map<String, dynamic>? patched;
      await http.runWithClient(() async {
        await _pump(
            tester,
            StoreSettingsForm(
                companyId: 7,
                api: _api(),
                store: ManagedStore.fromJson(manageStoreJson())));
        // Paystack is not configured on the server yet.
        expect(
            find.text(
                'Online payment is being set up. Pay-later orders still work in the meantime.'),
            findsOneWidget);
        expect(find.text('Sandton, Randburg'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('store-publish')));
        await tester.pumpAndSettle();

        expect(patched!['is_published'], isTrue);
        expect(patched!['delivery_fee'], '45.00');
        expect(patched!['free_delivery_over'], isNull);
        expect(find.text('Before publishing, add a returns policy.'),
            findsOneWidget);
        final toggle = tester.widget<SwitchListTile>(
            find.byKey(const ValueKey('store-publish')));
        expect(toggle.value, isFalse);
        expect(tester.takeException(), isNull);
      },
          () => MockClient((request) async {
                if (request.method == 'PATCH' &&
                    request.url.path == '/api/store/manage/7/store/') {
                  patched = jsonDecode(request.body) as Map<String, dynamic>;
                  return _json({
                    'error': 'Before publishing, add a returns policy.',
                    'field': 'is_published'
                  }, 400);
                }
                return _json({'error': 'Not found.'}, 404);
              }));
    });

    for (final size in [const Size(390, 844), const Size(1024, 1366)]) {
      testWidgets(
          'my store loads summary and orders at ${size.width.toInt()} wide',
          (tester) async {
        await http.runWithClient(() async {
          await _pump(tester, MyStoreScreen(companyId: 7, api: _api()),
              size: size);
          expect(find.text('New orders'), findsOneWidget);
          expect(find.text('2'), findsWidgets);
          expect(find.text('Thandi M'), findsOneWidget);
          expect(
              find.byKey(const ValueKey('order-filter-new')), findsOneWidget);
          expect(find.text('Not published'), findsOneWidget);
          await tester.tap(find.widgetWithText(Tab, 'Products'));
          await tester.pumpAndSettle();
          expect(
              find.byKey(const ValueKey('manage-product-12')), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
            () => MockClient((request) async {
                  final path = request.url.path;
                  if (path.endsWith('/manage/7/store/')) {
                    return _json({'store': manageStoreJson()});
                  }
                  if (path.endsWith('/manage/7/summary/')) {
                    return _json({
                      'has_store': true,
                      'published': false,
                      'slug': 'leon-co',
                      'new_orders': 2,
                      'open_orders': 3,
                      'products': 1
                    });
                  }
                  if (path.endsWith('/manage/7/orders/')) {
                    expect(request.url.queryParameters['status'], 'open');
                    return _json({
                      'orders': [
                        {
                          'reference': 'AS-1001',
                          'status': 'new',
                          'status_label': 'New',
                          'payment_status': 'unpaid',
                          'payment_method': 'pay_later',
                          'fulfilment': 'delivery',
                          'customer_name': 'Thandi M',
                          'total': '286.00',
                          'item_count': 2,
                          'created_at': '2026-12-13T09:30:00+00:00',
                          'store': {'slug': 'leon-co', 'name': 'Leon Co'}
                        }
                      ],
                      'total': 1,
                      'counts': {'new': 2, 'confirmed': 1, 'open': 3}
                    });
                  }
                  if (path.endsWith('/manage/7/products/')) {
                    return _json({
                      'products': [productJson(12)]
                    });
                  }
                  return _json({'error': 'Not found.'}, 404);
                }));
      });
    }
  });

  group('shop', () {
    for (final size in [const Size(390, 844), const Size(1024, 1366)]) {
      testWidgets(
          'store page lists products and terms at ${size.width.toInt()} wide',
          (tester) async {
        final cart = StoreCart();
        await http.runWithClient(() async {
          await _pump(tester,
              StoreDetailScreen(slug: 'leon-co', api: _api(), cart: cart),
              size: size);
          expect(find.text('Door seal'), findsOneWidget);
          expect(find.text('R 120.50'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Leon Co (Pty) Ltd'), 200,
              scrollable: find.byType(Scrollable).first);
          expect(find.text('Returns within 14 days.'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
            () => MockClient((request) async =>
                _json(storeJson(payments: ['paystack', 'pay_later']))));
      });
    }

    testWidgets('store list shows an error with retry', (tester) async {
      var calls = 0;
      await http.runWithClient(() async {
        await _pump(tester, StoreListScreen(api: _api(), cart: StoreCart()));
        expect(find.text('Stores could not be loaded'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.text('Leon Co'), findsOneWidget);
      },
          () => MockClient((request) async {
                calls++;
                if (calls == 1) return _json({'error': 'Server busy.'}, 500);
                return _json({
                  'stores': [
                    {...storeJson(), 'product_count': 1}
                  ]
                });
              }));
    });
  });
}
