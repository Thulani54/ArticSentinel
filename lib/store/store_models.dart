/// Typed shapes for the company store API (backend/store/README.md).
///
/// Every parser is defensive: amounts arrive as strings ("45.00"), any field
/// may be missing or null, and a bad value never throws.
library;

String _s(dynamic v) => v == null ? '' : v.toString();

double? _d(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  final text = v.toString().trim().replaceAll(' ', '').replaceAll(',', '');
  return text.isEmpty ? null : double.tryParse(text);
}

int? _i(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString().trim());
}

bool _b(dynamic v) => v == true || v == 1 || v == 'true' || v == '1';

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? v.map((k, value) => MapEntry(k.toString(), value)) : {};

List<dynamic> _l(dynamic v) => v is List ? v : const [];

DateTime? _t(dynamic v) {
  final text = _s(v);
  return text.isEmpty ? null : DateTime.tryParse(text)?.toLocal();
}

/// Parse a rand amount ("45.00", 45, "1 234.50"). Null when absent or bad.
double? parseAmount(dynamic v) => _d(v);

/// "R 1 234.50" (space-grouped thousands, two decimals), as on invoices.
String formatRand(double? amount) {
  if (amount == null) return '—';
  final negative = amount < 0;
  final fixed = amount.abs().toStringAsFixed(2);
  final dot = fixed.indexOf('.');
  final whole = fixed.substring(0, dot);
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(whole[i]);
  }
  return '${negative ? '-' : ''}R $buffer${fixed.substring(dot)}';
}

/// Amount for an input field: "45.00" stays "45.00", null becomes "".
String amountText(double? v) => v == null ? '' : v.toStringAsFixed(2);

class StoreImage {
  const StoreImage({required this.id, required this.url});
  final int id;
  final String url;

  factory StoreImage.fromJson(dynamic json) {
    final j = _m(json);
    return StoreImage(id: _i(j['id']) ?? 0, url: _s(j['url']));
  }
}

class StoreSupplier {
  const StoreSupplier({
    this.legalName = '',
    this.registrationNumber = '',
    this.vatNumber = '',
    this.email = '',
    this.phone = '',
    this.address = '',
  });
  final String legalName, registrationNumber, vatNumber, email, phone, address;

  factory StoreSupplier.fromJson(dynamic json) {
    final j = _m(json);
    return StoreSupplier(
      legalName: _s(j['legal_name']),
      registrationNumber: _s(j['registration_number']),
      vatNumber: _s(j['vat_number']),
      email: _s(j['email']),
      phone: _s(j['phone']),
      address: _s(j['address']),
    );
  }
}

class StoreDelivery {
  const StoreDelivery({
    this.offered = false,
    this.fee = 0,
    this.freeOver,
    this.areas = const [],
    this.time = '',
  });
  final bool offered;
  final double fee;

  /// Orders at or above this subtotal deliver free. Null: never free.
  final double? freeOver;
  final List<String> areas;
  final String time;

  double feeFor(double subtotal) =>
      freeOver != null && subtotal >= freeOver! ? 0 : fee;

  factory StoreDelivery.fromJson(dynamic json) {
    final j = _m(json);
    return StoreDelivery(
      offered: _b(j['offered']),
      fee: _d(j['fee']) ?? 0,
      freeOver: _d(j['free_over']),
      areas: [
        for (final a in _l(j['areas']))
          if (_s(a).trim().isNotEmpty) _s(a).trim()
      ],
      time: _s(j['time']),
    );
  }
}

class StoreCollection {
  const StoreCollection(
      {this.offered = false, this.address = '', this.hours = ''});
  final bool offered;
  final String address, hours;

  factory StoreCollection.fromJson(dynamic json) {
    final j = _m(json);
    return StoreCollection(
      offered: _b(j['offered']),
      address: _s(j['address']),
      hours: _s(j['hours']),
    );
  }
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.name,
    this.description = '',
    this.category = '',
    this.sku = '',
    this.price = 0,
    this.compareAtPrice,
    this.stock,
    this.inStock = true,
    this.isActive = true,
    this.sortOrder = 0,
    this.images = const [],
    this.storeSlug = '',
    this.storeName = '',
  });

  final int id;
  final String name, description, category, sku;
  final double price;
  final double? compareAtPrice;

  /// Null: stock is not tracked.
  final int? stock;
  final bool inStock, isActive;
  final int sortOrder;
  final List<StoreImage> images;

  /// Set when the product came from `products/` or `products/<id>/`.
  final String storeSlug, storeName;

  String? get imageUrl => images.isEmpty ? null : images.first.url;

  bool get onSale => compareAtPrice != null && compareAtPrice! > price;

  String get stockLabel => stock == null
      ? (inStock ? 'In stock' : 'Out of stock')
      : stock! <= 0
          ? 'Out of stock'
          : '$stock in stock';

  factory StoreProduct.fromJson(dynamic json) {
    final j = _m(json);
    final store = _m(j['store']);
    final stock = _i(j['stock']);
    return StoreProduct(
      id: _i(j['id']) ?? 0,
      name: _s(j['name']),
      description: _s(j['description']),
      category: _s(j['category']),
      sku: _s(j['sku']),
      price: _d(j['price']) ?? 0,
      compareAtPrice: _d(j['compare_at_price']),
      stock: stock,
      inStock: j.containsKey('in_stock')
          ? _b(j['in_stock'])
          : (stock == null || stock > 0),
      isActive: j.containsKey('is_active') ? _b(j['is_active']) : true,
      sortOrder: _i(j['sort_order']) ?? 0,
      images: [for (final i in _l(j['images'])) StoreImage.fromJson(i)]
          .where((i) => i.url.isNotEmpty)
          .toList(),
      storeSlug: _s(store['slug']),
      storeName: _s(store['name']),
    );
  }
}

const kPaystack = 'paystack';
const kPayLater = 'pay_later';
const kDelivery = 'delivery';
const kCollection = 'collection';

String paymentMethodLabel(String method) => switch (method) {
      kPaystack => 'Pay now with Paystack',
      kPayLater => 'Pay on delivery/collection or EFT',
      _ => method,
    };

class ShopStore {
  const ShopStore({
    required this.slug,
    required this.name,
    this.tagline = '',
    this.description = '',
    this.logoUrl,
    this.supplier = const StoreSupplier(),
    this.returnsPolicy = '',
    this.delivery = const StoreDelivery(),
    this.collection = const StoreCollection(),
    this.paymentMethods = const [],
    this.payLaterInstructions = '',
    this.productCount,
    this.products = const [],
  });

  final String slug, name, tagline, description;
  final String? logoUrl;
  final StoreSupplier supplier;
  final String returnsPolicy;
  final StoreDelivery delivery;
  final StoreCollection collection;
  final List<String> paymentMethods;
  final String payLaterInstructions;
  final int? productCount;
  final List<StoreProduct> products;

  bool get acceptsPaystack => paymentMethods.contains(kPaystack);
  bool get acceptsPayLater => paymentMethods.contains(kPayLater);

  factory ShopStore.fromJson(dynamic json) {
    final j = _m(json);
    final logo = _s(j['logo_url']);
    return ShopStore(
      slug: _s(j['slug']),
      name: _s(j['name']),
      tagline: _s(j['tagline']),
      description: _s(j['description']),
      logoUrl: logo.isEmpty ? null : logo,
      supplier: StoreSupplier.fromJson(j['supplier']),
      returnsPolicy: _s(j['returns_policy']),
      delivery: StoreDelivery.fromJson(j['delivery']),
      collection: StoreCollection.fromJson(j['collection']),
      paymentMethods: [
        for (final m in _l(j['payment_methods']))
          if (_s(m) == kPaystack || _s(m) == kPayLater) _s(m)
      ],
      payLaterInstructions: _s(j['pay_later_instructions']),
      productCount: _i(j['product_count']),
      products: [for (final p in _l(j['products'])) StoreProduct.fromJson(p)],
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.name,
    this.sku = '',
    this.unitPrice = 0,
    this.quantity = 1,
    this.lineTotal = 0,
    this.productId,
  });
  final String name, sku;
  final double unitPrice;
  final int quantity;
  final double lineTotal;
  final int? productId;

  factory OrderItem.fromJson(dynamic json) {
    final j = _m(json);
    final quantity = _i(j['quantity']) ?? 1;
    final unit = _d(j['unit_price']) ?? 0;
    return OrderItem(
      name: _s(j['name']),
      sku: _s(j['sku']),
      unitPrice: unit,
      quantity: quantity,
      lineTotal: _d(j['line_total']) ?? unit * quantity,
      productId: _i(j['product_id']),
    );
  }
}

class OrderAddress {
  const OrderAddress({
    this.line1 = '',
    this.line2 = '',
    this.suburb = '',
    this.city = '',
    this.province = '',
    this.postalCode = '',
  });
  final String line1, line2, suburb, city, province, postalCode;

  List<String> get lines => [
        line1,
        line2,
        suburb,
        [city, postalCode].where((s) => s.isNotEmpty).join(' '),
        province,
      ].where((s) => s.trim().isNotEmpty).toList();

  static OrderAddress? fromJson(dynamic json) {
    if (json is! Map) return null;
    final j = _m(json);
    return OrderAddress(
      line1: _s(j['line1']),
      line2: _s(j['line2']),
      suburb: _s(j['suburb']),
      city: _s(j['city']),
      province: _s(j['province']),
      postalCode: _s(j['postal_code']),
    );
  }
}

class OrderEvent {
  const OrderEvent(
      {required this.title,
      this.status = '',
      this.note = '',
      this.at,
      this.byStore = false});
  final String title, status, note;
  final DateTime? at;
  final bool byStore;

  factory OrderEvent.fromJson(dynamic json) {
    final j = _m(json);
    return OrderEvent(
      title: _s(j['title']),
      status: _s(j['status']),
      note: _s(j['note']),
      at: _t(j['at']),
      byStore: _b(j['by_store']),
    );
  }
}

class StatusOption {
  const StatusOption(this.status, this.label);
  final String status, label;

  factory StatusOption.fromJson(dynamic json) {
    final j = _m(json);
    final status = _s(j['status']);
    final label = _s(j['label']);
    return StatusOption(status, label.isEmpty ? statusLabel(status) : label);
  }
}

const kOrderStatuses = [
  'awaiting_payment',
  'new',
  'confirmed',
  'packed',
  'dispatched',
  'ready_for_collection',
  'delivered',
  'collected',
  'cancelled',
];

String statusLabel(String status) => switch (status) {
      'awaiting_payment' => 'Awaiting payment',
      'new' => 'New',
      'confirmed' => 'Confirmed',
      'packed' => 'Packed',
      'dispatched' => 'Dispatched',
      'ready_for_collection' => 'Ready for collection',
      'delivered' => 'Delivered',
      'collected' => 'Collected',
      'cancelled' => 'Cancelled',
      'open' => 'Open',
      'all' => 'All',
      _ => status.isEmpty
          ? 'Unknown'
          : status[0].toUpperCase() + status.substring(1).replaceAll('_', ' '),
    };

String paymentStatusLabel(String status) => switch (status) {
      'paid' => 'Paid',
      'unpaid' => 'Unpaid',
      'failed' => 'Payment failed',
      'refunded' => 'Refunded',
      _ => statusLabel(status),
    };

/// Public order (`orders/<ref>/`) and, with the extra fields, OrderManage.
class StoreOrder {
  const StoreOrder({
    required this.reference,
    required this.status,
    this.statusLabelText = '',
    this.createdAt,
    this.fulfilment = kDelivery,
    this.paymentMethod = kPayLater,
    this.paymentStatus = 'unpaid',
    this.canPayOnline = false,
    this.items = const [],
    this.subtotal = 0,
    this.deliveryFee = 0,
    this.total = 0,
    this.currency = 'ZAR',
    this.address,
    this.collectionAddress = '',
    this.collectionHours = '',
    this.courier = '',
    this.trackingNumber = '',
    this.trackingUrl = '',
    this.payLaterInstructions = '',
    this.storeSlug = '',
    this.storeName = '',
    this.storeEmail = '',
    this.storePhone = '',
    this.storeReturnsPolicy = '',
    this.events = const [],
    this.customerName = '',
    this.customerEmail = '',
    this.customerPhone = '',
    this.customerNote = '',
    this.paidAt,
    this.nextStatuses = const [],
    this.canMarkPaid = false,
  });

  final String reference, status, statusLabelText;
  final DateTime? createdAt;
  final String fulfilment, paymentMethod, paymentStatus;
  final bool canPayOnline;
  final List<OrderItem> items;
  final double subtotal, deliveryFee, total;
  final String currency;
  final OrderAddress? address;
  final String collectionAddress, collectionHours;
  final String courier, trackingNumber, trackingUrl;
  final String payLaterInstructions;
  final String storeSlug, storeName, storeEmail, storePhone, storeReturnsPolicy;
  final List<OrderEvent> events;

  // Management only.
  final String customerName, customerEmail, customerPhone, customerNote;
  final DateTime? paidAt;
  final List<StatusOption> nextStatuses;
  final bool canMarkPaid;

  String get label =>
      statusLabelText.isNotEmpty ? statusLabelText : statusLabel(status);
  bool get isPaid => paymentStatus == 'paid';
  bool get isDelivery => fulfilment == kDelivery;
  bool get isCancelled => status == 'cancelled';

  /// An online order the shopper may still need to pay or confirm.
  bool get awaitsOnlinePayment =>
      paymentMethod == kPaystack && !isPaid && !isCancelled;

  factory StoreOrder.fromJson(dynamic json) {
    final j = _m(json);
    final store = _m(j['store']);
    final customer = _m(j['customer']);
    final collection = _m(j['collection']);
    final items = [for (final i in _l(j['items'])) OrderItem.fromJson(i)];
    final subtotal = _d(j['subtotal']) ??
        items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final fee = _d(j['delivery_fee']) ?? 0;
    return StoreOrder(
      reference: _s(j['reference']),
      status: _s(j['status']),
      statusLabelText: _s(j['status_label']),
      createdAt: _t(j['created_at']),
      fulfilment: _s(j['fulfilment']).isEmpty ? kDelivery : _s(j['fulfilment']),
      paymentMethod: _s(j['payment_method']),
      paymentStatus:
          _s(j['payment_status']).isEmpty ? 'unpaid' : _s(j['payment_status']),
      canPayOnline: _b(j['can_pay_online']),
      items: items,
      subtotal: subtotal,
      deliveryFee: fee,
      total: _d(j['total']) ?? subtotal + fee,
      currency: _s(j['currency']).isEmpty ? 'ZAR' : _s(j['currency']),
      address: OrderAddress.fromJson(j['address']),
      collectionAddress: _s(collection['address']),
      collectionHours: _s(collection['hours']),
      courier: _s(j['courier']),
      trackingNumber: _s(j['tracking_number']),
      trackingUrl: _s(j['tracking_url']),
      payLaterInstructions: _s(j['pay_later_instructions']),
      storeSlug: _s(store['slug']),
      storeName: _s(store['name']),
      storeEmail: _s(store['email']),
      storePhone: _s(store['phone']),
      storeReturnsPolicy: _s(store['returns_policy']),
      events: [for (final e in _l(j['events'])) OrderEvent.fromJson(e)],
      customerName: _s(customer['name']),
      customerEmail: _s(customer['email']),
      customerPhone: _s(customer['phone']),
      customerNote: _s(j['customer_note']),
      paidAt: _t(j['paid_at']),
      nextStatuses: [
        for (final s in _l(j['next_statuses'])) StatusOption.fromJson(s)
      ].where((s) => s.status.isNotEmpty).toList(),
      canMarkPaid: _b(j['can_mark_paid']),
    );
  }
}

/// One line of a list (manage orders, orders/mine/).
class OrderRow {
  const OrderRow({
    required this.reference,
    required this.status,
    this.statusLabelText = '',
    this.paymentStatus = 'unpaid',
    this.paymentMethod = '',
    this.fulfilment = '',
    this.customerName = '',
    this.total = 0,
    this.itemCount = 0,
    this.createdAt,
    this.storeSlug = '',
    this.storeName = '',
    this.accessToken = '',
  });

  final String reference, status, statusLabelText, paymentStatus;
  final String paymentMethod, fulfilment, customerName;
  final double total;
  final int itemCount;
  final DateTime? createdAt;
  final String storeSlug, storeName, accessToken;

  String get label =>
      statusLabelText.isNotEmpty ? statusLabelText : statusLabel(status);

  factory OrderRow.fromJson(dynamic json) {
    final j = _m(json);
    final store = _m(j['store']);
    return OrderRow(
      reference: _s(j['reference']),
      status: _s(j['status']),
      statusLabelText: _s(j['status_label']),
      paymentStatus:
          _s(j['payment_status']).isEmpty ? 'unpaid' : _s(j['payment_status']),
      paymentMethod: _s(j['payment_method']),
      fulfilment: _s(j['fulfilment']),
      customerName: _s(j['customer_name']),
      total: _d(j['total']) ?? 0,
      itemCount: _i(j['item_count']) ?? 0,
      createdAt: _t(j['created_at']),
      storeSlug: _s(store['slug']),
      storeName: _s(store['name']),
      accessToken: _s(j['access_token']),
    );
  }
}

class OrdersPage {
  const OrdersPage(
      {this.orders = const [], this.total = 0, this.counts = const {}});
  final List<OrderRow> orders;
  final int total;

  /// Orders per status, plus "open".
  final Map<String, int> counts;

  factory OrdersPage.fromJson(dynamic json) {
    final j = _m(json);
    final orders = [for (final o in _l(j['orders'])) OrderRow.fromJson(o)];
    return OrdersPage(
      orders: orders,
      total: _i(j['total']) ?? orders.length,
      counts: {
        for (final e in _m(j['counts']).entries) e.key: _i(e.value) ?? 0
      },
    );
  }
}

class CheckoutResult {
  const CheckoutResult({
    required this.order,
    required this.accessToken,
    this.trackingUrl = '',
    this.paymentUrl,
    this.paymentError,
  });
  final StoreOrder order;
  final String accessToken, trackingUrl;
  final String? paymentUrl, paymentError;

  factory CheckoutResult.fromJson(dynamic json) {
    final j = _m(json);
    final url = _s(j['payment_url']);
    final err = _s(j['payment_error']);
    return CheckoutResult(
      order: StoreOrder.fromJson(j['order']),
      accessToken: _s(j['access_token']),
      trackingUrl: _s(j['tracking_url']),
      paymentUrl: url.isEmpty ? null : url,
      paymentError: err.isEmpty ? null : err,
    );
  }
}

class StoreSummary {
  const StoreSummary({
    this.hasStore = false,
    this.published = false,
    this.slug = '',
    this.newOrders = 0,
    this.openOrders = 0,
    this.products = 0,
  });
  final bool hasStore, published;
  final String slug;
  final int newOrders, openOrders, products;

  factory StoreSummary.fromJson(dynamic json) {
    final j = _m(json);
    return StoreSummary(
      hasStore: _b(j['has_store']),
      published: _b(j['published']),
      slug: _s(j['slug']),
      newOrders: _i(j['new_orders']) ?? 0,
      openOrders: _i(j['open_orders']) ?? 0,
      products: _i(j['products']) ?? 0,
    );
  }
}

class PaystackAccount {
  const PaystackAccount({
    this.available = false,
    this.linked = false,
    this.bankName = '',
    this.accountLast4 = '',
  });
  final bool available, linked;
  final String bankName, accountLast4;

  factory PaystackAccount.fromJson(dynamic json) {
    final j = _m(json);
    return PaystackAccount(
      available: _b(j['available']),
      linked: _b(j['linked']),
      bankName: _s(j['bank_name']),
      accountLast4: _s(j['account_last4']),
    );
  }
}

class PaystackBank {
  const PaystackBank({required this.name, required this.code});
  final String name, code;

  factory PaystackBank.fromJson(dynamic json) {
    final j = _m(json);
    return PaystackBank(name: _s(j['name']), code: _s(j['code']));
  }
}

/// StoreManage: the public store plus every editable field.
class ManagedStore {
  const ManagedStore({
    required this.public,
    this.name = '',
    this.slug = '',
    this.tagline = '',
    this.description = '',
    this.isPublished = false,
    this.legalName = '',
    this.registrationNumber = '',
    this.vatNumber = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.physicalAddress = '',
    this.returnsPolicy = '',
    this.orderEmail = '',
    this.offersDelivery = false,
    this.deliveryFee,
    this.freeDeliveryOver,
    this.deliveryAreas = const [],
    this.deliveryTime = '',
    this.offersCollection = false,
    this.collectionAddress = '',
    this.collectionHours = '',
    this.acceptsPaystack = false,
    this.acceptsPayLater = false,
    this.payLaterInstructions = '',
    this.paystack = const PaystackAccount(),
    this.publicUrl = '',
  });

  final ShopStore public;
  final String name, slug, tagline, description;
  final bool isPublished;
  final String legalName, registrationNumber, vatNumber;
  final String contactEmail, contactPhone, physicalAddress;
  final String returnsPolicy, orderEmail;
  final bool offersDelivery;
  final double? deliveryFee, freeDeliveryOver;
  final List<String> deliveryAreas;
  final String deliveryTime;
  final bool offersCollection;
  final String collectionAddress, collectionHours;
  final bool acceptsPaystack, acceptsPayLater;
  final String payLaterInstructions;
  final PaystackAccount paystack;
  final String publicUrl;

  String? get logoUrl => public.logoUrl;

  factory ManagedStore.fromJson(dynamic json) {
    final j = _m(json);
    final areas = j['delivery_areas'];
    return ManagedStore(
      public: ShopStore.fromJson(j),
      name: _s(j['name']),
      slug: _s(j['slug']),
      tagline: _s(j['tagline']),
      description: _s(j['description']),
      isPublished: _b(j['is_published']),
      legalName: _s(j['legal_name']),
      registrationNumber: _s(j['registration_number']),
      vatNumber: _s(j['vat_number']),
      contactEmail: _s(j['contact_email']),
      contactPhone: _s(j['contact_phone']),
      physicalAddress: _s(j['physical_address']),
      returnsPolicy: _s(j['returns_policy']),
      orderEmail: _s(j['order_email']),
      offersDelivery: _b(j['offers_delivery']),
      deliveryFee: _d(j['delivery_fee']),
      freeDeliveryOver: _d(j['free_delivery_over']),
      deliveryAreas: areas is String
          ? areas
              .split(RegExp(r'[\n,;]+'))
              .map((a) => a.trim())
              .where((a) => a.isNotEmpty)
              .toList()
          : [
              for (final a in _l(areas))
                if (_s(a).trim().isNotEmpty) _s(a).trim()
            ],
      deliveryTime: _s(j['delivery_time']),
      offersCollection: _b(j['offers_collection']),
      collectionAddress: _s(j['collection_address']),
      collectionHours: _s(j['collection_hours']),
      acceptsPaystack: _b(j['accepts_paystack']),
      acceptsPayLater: _b(j['accepts_pay_later']),
      payLaterInstructions: _s(j['pay_later_instructions']),
      paystack: PaystackAccount.fromJson(j['paystack']),
      publicUrl: _s(j['public_url']),
    );
  }
}

/// `manage/<id>/store/`: the store, or defaults for a first save.
class ManageStoreResponse {
  const ManageStoreResponse({this.store, this.defaults = const {}});
  final ManagedStore? store;
  final Map<String, String> defaults;

  factory ManageStoreResponse.fromJson(dynamic json) {
    final j = _m(json);
    return ManageStoreResponse(
      store: j['store'] is Map ? ManagedStore.fromJson(j['store']) : null,
      defaults: {for (final e in _m(j['defaults']).entries) e.key: _s(e.value)},
    );
  }
}
