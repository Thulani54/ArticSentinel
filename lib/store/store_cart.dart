/// The shopper's cart (one store per cart) and the orders placed on this
/// device, both kept in shared_preferences.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_models.dart';

class CartLine {
  CartLine({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.imageUrl,
    this.stock,
  });

  final int productId;
  final String name;
  final double price;
  int quantity;
  final String? imageUrl;

  /// Null: not tracked.
  final int? stock;

  double get lineTotal => price * quantity;

  int get maxQuantity => stock == null
      ? StoreCart.maxQuantity
      : stock!.clamp(0, StoreCart.maxQuantity);

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'name': name,
        'price': price.toStringAsFixed(2),
        'quantity': quantity,
        if (imageUrl != null) 'image_url': imageUrl,
        if (stock != null) 'stock': stock,
      };

  static CartLine? fromJson(dynamic json) {
    if (json is! Map) return null;
    final id = int.tryParse('${json['product_id']}');
    final qty = int.tryParse('${json['quantity']}') ?? 0;
    if (id == null || qty < 1) return null;
    return CartLine(
      productId: id,
      name: '${json['name'] ?? ''}',
      price: parseAmount(json['price']) ?? 0,
      quantity: qty,
      imageUrl: json['image_url']?.toString(),
      stock: json['stock'] == null ? null : int.tryParse('${json['stock']}'),
    );
  }
}

enum CartAddResult { added, otherStore }

class StoreCart extends ChangeNotifier {
  StoreCart();

  /// The app's cart. Tests make their own.
  static final StoreCart instance = StoreCart();

  static const prefsKey = 'store_cart_v1';
  static const maxQuantity = 99; // the server's limit per line

  String storeSlug = '';
  String storeName = '';
  final List<CartLine> lines = [];
  bool _loaded = false;

  bool get isEmpty => lines.isEmpty;
  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);
  double get subtotal => lines.fold(0, (sum, l) => sum + l.lineTotal);

  /// Read the saved cart once. Safe to call repeatedly.
  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      lines.clear();
      storeSlug = '';
      storeName = '';
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw);
        if (data is Map) {
          storeSlug = '${data['store_slug'] ?? ''}';
          storeName = '${data['store_name'] ?? ''}';
          for (final l
              in (data['lines'] is List ? data['lines'] as List : [])) {
            final line = CartLine.fromJson(l);
            if (line != null) lines.add(line);
          }
        }
      }
      if (lines.isEmpty) {
        storeSlug = '';
        storeName = '';
      }
    } catch (_) {
      lines.clear(); // A damaged saved cart starts empty.
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (lines.isEmpty) {
        await prefs.remove(prefsKey);
      } else {
        await prefs.setString(
            prefsKey,
            jsonEncode({
              'store_slug': storeSlug,
              'store_name': storeName,
              'lines': [for (final l in lines) l.toJson()],
            }));
      }
    } catch (_) {
      // Storage unavailable: the cart still works for this session.
    }
  }

  bool holdsOtherStore(String slug) =>
      lines.isNotEmpty && storeSlug.isNotEmpty && storeSlug != slug;

  /// Adds [product]; refuses (otherStore) when the cart holds another store
  /// unless [replace] is true, which empties the cart first.
  Future<CartAddResult> add(
      {required String storeSlug,
      required String storeName,
      required StoreProduct product,
      int quantity = 1,
      bool replace = false}) async {
    if (holdsOtherStore(storeSlug)) {
      if (!replace) return CartAddResult.otherStore;
      lines.clear();
    }
    this.storeSlug = storeSlug;
    this.storeName = storeName;
    final existing = lines.where((l) => l.productId == product.id).firstOrNull;
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity)
          .clamp(1, existing.maxQuantity < 1 ? 1 : existing.maxQuantity);
    } else {
      final line = CartLine(
        productId: product.id,
        name: product.name,
        price: product.price,
        quantity: 1,
        imageUrl: product.imageUrl,
        stock: product.stock,
      );
      line.quantity =
          quantity.clamp(1, line.maxQuantity < 1 ? 1 : line.maxQuantity);
      lines.add(line);
    }
    await _save();
    return CartAddResult.added;
  }

  Future<void> setQuantity(int productId, int quantity) async {
    final line = lines.where((l) => l.productId == productId).firstOrNull;
    if (line == null) return;
    if (quantity < 1) return remove(productId);
    line.quantity =
        quantity.clamp(1, line.maxQuantity < 1 ? 1 : line.maxQuantity);
    await _save();
  }

  Future<void> remove(int productId) async {
    lines.removeWhere((l) => l.productId == productId);
    if (lines.isEmpty) {
      storeSlug = '';
      storeName = '';
    }
    await _save();
  }

  Future<void> clear() async {
    lines.clear();
    storeSlug = '';
    storeName = '';
    await _save();
  }

  /// The checkout body's "items".
  List<Map<String, int>> get checkoutItems => [
        for (final l in lines)
          {'product_id': l.productId, 'quantity': l.quantity}
      ];
}

/// An order placed on this device, so a guest can reopen it.
class SavedOrder {
  const SavedOrder({
    required this.reference,
    required this.accessToken,
    this.storeName = '',
    this.total,
    this.createdAt,
  });
  final String reference, accessToken, storeName;
  final double? total;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'reference': reference,
        'access_token': accessToken,
        'store_name': storeName,
        if (total != null) 'total': total!.toStringAsFixed(2),
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };

  static SavedOrder? fromJson(dynamic json) {
    if (json is! Map) return null;
    final reference = '${json['reference'] ?? ''}';
    if (reference.isEmpty) return null;
    return SavedOrder(
      reference: reference,
      accessToken: '${json['access_token'] ?? ''}',
      storeName: '${json['store_name'] ?? ''}',
      total: parseAmount(json['total']),
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'),
    );
  }
}

class SavedOrders {
  SavedOrders._();

  static const prefsKey = 'store_saved_orders_v1';
  static const _limit = 100;

  static Future<List<SavedOrder>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      if (raw == null || raw.isEmpty) return [];
      final data = jsonDecode(raw);
      if (data is! List) return [];
      return [
        for (final o in data)
          if (SavedOrder.fromJson(o) case final SavedOrder order) order
      ];
    } catch (_) {
      return [];
    }
  }

  /// Newest first; replaces an earlier copy of the same reference.
  static Future<void> add(SavedOrder order) async {
    try {
      final current = await load();
      current.removeWhere((o) => o.reference == order.reference);
      current.insert(0, order);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey,
          jsonEncode([for (final o in current.take(_limit)) o.toJson()]));
    } catch (_) {
      // Storage unavailable: the order email still has the tracking link.
    }
  }

  static Future<String?> tokenFor(String reference) async => (await load())
      .where((o) => o.reference == reference)
      .firstOrNull
      ?.accessToken;
}

@visibleForTesting
void resetStoreCartForTest() {
  StoreCart.instance
    ..lines.clear()
    ..storeSlug = ''
    ..storeName = ''
    .._loaded = false;
}
