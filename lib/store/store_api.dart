/// Every request to the company store API (api/store/, see
/// backend/store/README.md). Screens never call http directly.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/Constants.dart';
import '../services/api_auth.dart';
import 'store_models.dart';

export 'store_models.dart';

/// A failed store request. [field] names the form field the server blamed.
class StoreApiException implements Exception {
  const StoreApiException(this.message, {this.field, this.statusCode});
  final String message;
  final String? field;
  final int? statusCode;

  @override
  String toString() => message;
}

/// A picked image ready to upload (multipart field "image").
class StoreUpload {
  const StoreUpload({required this.name, this.bytes, this.path});
  final String name;
  final List<int>? bytes;
  final String? path;
}

class StoreApi {
  StoreApi({String? baseUrl}) : _baseUrl = baseUrl;

  final String? _baseUrl;
  static const _timeout = Duration(seconds: 30);

  String get base => '${_baseUrl ?? Constants.articBaseUrl2}api/store/';

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$base$path');
    final params = {
      for (final e in (query ?? const <String, String>{}).entries)
        if (e.value.isNotEmpty) e.key: e.value
    };
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  // ------------------------------------------------------------ transport

  Future<dynamic> _send(String method, String path,
      {Map<String, String>? query, Object? body}) async {
    final uri = _uri(path, query);
    final headers = await ApiAuth.headers();
    final encoded = body == null ? null : jsonEncode(body);
    http.Response response;
    try {
      response = await switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: encoded ?? '{}'),
        'PATCH' => http.patch(uri, headers: headers, body: encoded ?? '{}'),
        'DELETE' => http.delete(uri, headers: headers),
        _ => throw ArgumentError(method),
      }
          .timeout(_timeout);
    } on TimeoutException {
      throw const StoreApiException(
          'The store took too long to answer. Try again.');
    } on StoreApiException {
      rethrow;
    } catch (_) {
      throw const StoreApiException(
          'Could not reach the store. Check your connection and try again.');
    }
    return _decode(response.statusCode, response.body);
  }

  Future<dynamic> _upload(String path, StoreUpload file) async {
    final request = http.MultipartRequest('POST', _uri(path));
    request.headers.addAll(await ApiAuth.headers(extra: {}));
    if (file.bytes != null) {
      request.files.add(http.MultipartFile.fromBytes('image', file.bytes!,
          filename: file.name));
    } else if (file.path != null) {
      request.files.add(await http.MultipartFile.fromPath('image', file.path!,
          filename: file.name));
    } else {
      throw const StoreApiException('Choose an image.', field: 'image');
    }
    try {
      final streamed =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      return _decode(response.statusCode, response.body);
    } on StoreApiException {
      rethrow;
    } on TimeoutException {
      throw const StoreApiException('The upload took too long. Try again.');
    } catch (_) {
      throw const StoreApiException(
          'Could not upload the photo. Check your connection and try again.');
    }
  }

  dynamic _decode(int status, String body) {
    dynamic data;
    if (body.trim().isNotEmpty) {
      try {
        data = jsonDecode(body);
      } catch (_) {
        data = null;
      }
    }
    if (status >= 200 && status < 300) return data ?? const {};
    String? message;
    String? field;
    if (data is Map) {
      final error = data['error'] ?? data['detail'];
      if (error != null && error.toString().trim().isNotEmpty) {
        message = error.toString();
      }
      final f = data['field'];
      if (f != null && f.toString().isNotEmpty) field = f.toString();
    }
    message ??= switch (status) {
      401 => 'Sign in again to continue.',
      403 => 'You do not have access to this store.',
      404 => 'Not found.',
      409 => 'That is not allowed for this order right now.',
      429 => 'Too many attempts. Wait a while and try again.',
      502 => 'The payment provider did not answer. Try again.',
      _ => 'Something went wrong (error $status). Try again.',
    };
    throw StoreApiException(message, field: field, statusCode: status);
  }

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? v.map((k, value) => MapEntry(k.toString(), value)) : {};

  List<dynamic> _list(dynamic v) => v is List ? v : const [];

  // ------------------------------------------------------------ shopping

  Future<List<ShopStore>> stores() async {
    final data = _map(await _send('GET', 'stores/'));
    return [for (final s in _list(data['stores'])) ShopStore.fromJson(s)];
  }

  Future<ShopStore> store(String slug) async => ShopStore.fromJson(
      await _send('GET', 'stores/${Uri.encodeComponent(slug)}/'));

  Future<List<StoreProduct>> searchProducts(
      {String q = '', String store = '', String category = ''}) async {
    final data = _map(await _send('GET', 'products/',
        query: {'q': q, 'store': store, 'category': category}));
    return [for (final p in _list(data['products'])) StoreProduct.fromJson(p)];
  }

  Future<StoreProduct> product(int id) async =>
      StoreProduct.fromJson(await _send('GET', 'products/$id/'));

  Future<CheckoutResult> checkout(Map<String, dynamic> body) async =>
      CheckoutResult.fromJson(await _send('POST', 'checkout/', body: body));

  String _ref(String reference) => Uri.encodeComponent(reference);

  Future<StoreOrder> order(String reference, {String token = ''}) async =>
      StoreOrder.fromJson(await _send('GET', 'orders/${_ref(reference)}/',
          query: {'t': token}));

  /// A new Paystack attempt for an unpaid online order.
  Future<String> payOrder(String reference, {String token = ''}) async {
    final data = _map(await _send('POST', 'orders/${_ref(reference)}/pay/',
        query: {'t': token}));
    final url = (data['payment_url'] ?? '').toString();
    if (url.isEmpty) {
      throw const StoreApiException(
          'Online payment could not be started. Try again.');
    }
    return url;
  }

  /// Ask the server to check the payment with Paystack.
  Future<StoreOrder> verifyOrder(String reference,
          {String token = '', String? paystackReference}) async =>
      StoreOrder.fromJson(
          await _send('POST', 'orders/${_ref(reference)}/verify/', query: {
        't': token
      }, body: {
        if (paystackReference != null && paystackReference.isNotEmpty)
          'reference': paystackReference
      }));

  Future<List<OrderRow>> myOrders() async {
    final data = _map(await _send('GET', 'orders/mine/'));
    return [for (final o in _list(data['orders'])) OrderRow.fromJson(o)];
  }

  // ------------------------------------------------------------ management

  String _m(int companyId) => 'manage/$companyId/';

  Future<StoreSummary> summary(int companyId) async =>
      StoreSummary.fromJson(await _send('GET', '${_m(companyId)}summary/'));

  Future<ManageStoreResponse> manageStore(int companyId) async =>
      ManageStoreResponse.fromJson(
          await _send('GET', '${_m(companyId)}store/'));

  /// Creates the store on the first save (needs "name").
  Future<ManagedStore> saveStore(
      int companyId, Map<String, dynamic> fields) async {
    final data =
        _map(await _send('PATCH', '${_m(companyId)}store/', body: fields));
    return ManagedStore.fromJson(data['store']);
  }

  Future<ManagedStore> uploadLogo(int companyId, StoreUpload file) async {
    final data = _map(await _upload('${_m(companyId)}store/logo/', file));
    return ManagedStore.fromJson(data['store']);
  }

  Future<ManagedStore> deleteLogo(int companyId) async {
    final data = _map(await _send('DELETE', '${_m(companyId)}store/logo/'));
    return ManagedStore.fromJson(data['store']);
  }

  Future<List<PaystackBank>> banks() async {
    final data = _map(await _send('GET', 'paystack/banks/'));
    return [for (final b in _list(data['banks'])) PaystackBank.fromJson(b)]
        .where((b) => b.code.isNotEmpty)
        .toList();
  }

  /// Links the payout account. The account number goes to Paystack only.
  Future<ManagedStore> linkPaystack(
      int companyId, String bankCode, String accountNumber) async {
    final data = _map(await _send('POST', '${_m(companyId)}paystack/',
        body: {'bank_code': bankCode, 'account_number': accountNumber}));
    return ManagedStore.fromJson(data['store']);
  }

  Future<List<StoreProduct>> manageProducts(int companyId) async {
    final data = _map(await _send('GET', '${_m(companyId)}products/'));
    return [for (final p in _list(data['products'])) StoreProduct.fromJson(p)];
  }

  StoreProduct _product(dynamic data) =>
      StoreProduct.fromJson(_map(data)['product']);

  Future<StoreProduct> createProduct(
          int companyId, Map<String, dynamic> fields) async =>
      _product(await _send('POST', '${_m(companyId)}products/', body: fields));

  Future<StoreProduct> updateProduct(
          int companyId, int productId, Map<String, dynamic> fields) async =>
      _product(await _send('PATCH', '${_m(companyId)}products/$productId/',
          body: fields));

  Future<void> deleteProduct(int companyId, int productId) async {
    await _send('DELETE', '${_m(companyId)}products/$productId/');
  }

  Future<StoreProduct> uploadProductImage(
          int companyId, int productId, StoreUpload file) async =>
      _product(
          await _upload('${_m(companyId)}products/$productId/images/', file));

  Future<StoreProduct> deleteProductImage(
          int companyId, int productId, int imageId) async =>
      _product(await _send(
          'DELETE', '${_m(companyId)}products/$productId/images/$imageId/'));

  Future<OrdersPage> manageOrders(int companyId,
          {String status = 'open',
          String q = '',
          int offset = 0,
          int limit = 50}) async =>
      OrdersPage.fromJson(await _send('GET', '${_m(companyId)}orders/', query: {
        'status': status,
        'q': q,
        'offset': '$offset',
        'limit': '$limit'
      }));

  StoreOrder _order(dynamic data) => StoreOrder.fromJson(_map(data)['order']);

  Future<StoreOrder> manageOrder(int companyId, String reference) async =>
      _order(await _send('GET', '${_m(companyId)}orders/${_ref(reference)}/'));

  /// Must be one of the order's next_statuses (409 otherwise).
  Future<StoreOrder> setOrderStatus(
          int companyId, String reference, String status,
          {String note = '',
          String courier = '',
          String trackingNumber = '',
          String trackingUrl = ''}) async =>
      _order(await _send(
          'POST', '${_m(companyId)}orders/${_ref(reference)}/status/',
          body: {
            'status': status,
            if (note.isNotEmpty) 'note': note,
            if (courier.isNotEmpty) 'courier': courier,
            if (trackingNumber.isNotEmpty) 'tracking_number': trackingNumber,
            if (trackingUrl.isNotEmpty) 'tracking_url': trackingUrl,
          }));

  Future<StoreOrder> markOrderPaid(int companyId, String reference,
          {String note = ''}) async =>
      _order(await _send(
          'POST', '${_m(companyId)}orders/${_ref(reference)}/paid/',
          body: {if (note.isNotEmpty) 'note': note}));
}
