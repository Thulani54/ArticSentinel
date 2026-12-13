/// Cart and checkout.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/Constants.dart';
import '../gasmon/gas_theme.dart';
import '../widgets/app_empty_state.dart';
import 'shop_screens.dart';
import 'store_api.dart';
import 'store_cart.dart';
import 'store_widgets.dart';

// ---------------------------------------------------------------- cart

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.cart});
  final StoreCart? cart;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final StoreCart _cart = widget.cart ?? StoreCart.instance;
  late final Future<void> _loading = _cart.load();

  @override
  Widget build(BuildContext context) => StoreScaffold(
        title: 'Your cart',
        backTo: '/store',
        body: FutureBuilder<void>(
          future: _loading,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const StoreLoading(label: 'Loading your cart…');
            }
            return ListenableBuilder(
                listenable: _cart, builder: (context, _) => _body(context));
          },
        ),
      );

  Widget _body(BuildContext context) {
    if (_cart.isEmpty) {
      return AppEmptyState(
        title: 'Your cart is empty',
        message: 'Browse the stores and add products to start an order.',
        icon: Iconsax.shopping_cart,
        actionLabel: 'Browse stores',
        onAction: () => context.go('/store'),
      );
    }
    return StoreContent(maxWidth: 760, children: [
      StorePanel(
        title: _cart.storeName.isEmpty ? 'Items' : 'From ${_cart.storeName}',
        icon: Iconsax.shop,
        trailing: TextButton(
          onPressed: () async {
            final ok = await confirmStoreAction(context,
                title: 'Empty your cart?',
                message: 'This removes every item from your cart.',
                confirmLabel: 'Empty cart',
                destructive: true);
            if (ok) await _cart.clear();
          },
          child: const Text('Empty cart'),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in _cart.lines) ...[
              _CartLineTile(line: line, cart: _cart),
              Divider(color: GasPalette.border, height: 16),
            ],
            StoreTotalLine('Subtotal', _cart.subtotal, strong: true),
            Text('Delivery fees are added at checkout.',
                style: gasSmall(context)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      StorePrimaryButton(
        key: const ValueKey('cart-checkout'),
        label: 'Checkout',
        icon: Iconsax.arrow_right_1,
        onPressed: () => context.push('/store/checkout'),
      ),
      const SizedBox(height: 8),
      if (_cart.storeSlug.isNotEmpty)
        TextButton(
          onPressed: () => context.push('/store/${_cart.storeSlug}'),
          child: Text('Keep shopping at ${_cart.storeName}'),
        ),
    ]);
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({required this.line, required this.cart});
  final CartLine line;
  final StoreCart cart;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push('/store/product/${line.productId}'),
            child: StoreNetImage(url: line.imageUrl, width: 56, height: 56),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: gasBody(context).copyWith(
                        color: GasPalette.ink, fontWeight: FontWeight.w700)),
                Text('${formatRand(line.price)} each',
                    style: gasSmall(context)),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    QuantityStepper(
                      value: line.quantity,
                      max: line.maxQuantity < 1 ? 1 : line.maxQuantity,
                      onChanged: (v) => cart.setQuantity(line.productId, v),
                    ),
                    TextButton(
                      onPressed: () => cart.remove(line.productId),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(formatRand(line.lineTotal),
              style: gasBody(context).copyWith(
                  color: GasPalette.ink, fontWeight: FontWeight.w700)),
        ],
      );
}

// ---------------------------------------------------------------- checkout

/// Opens a Paystack payment page in the browser.
Future<bool> openPaymentPage(BuildContext context, String url) async {
  var ok = false;
  final uri = Uri.tryParse(url);
  if (uri != null) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    showStoreMessage(context,
        'Could not open the payment page. Use "Pay now" on the order to try again.');
  }
  return ok;
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.api, this.cart, this.openPayment});
  final StoreApi? api;
  final StoreCart? cart;

  /// Opens the Paystack page (tests replace it).
  final Future<bool> Function(BuildContext context, String url)? openPayment;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final StoreApi _api = widget.api ?? StoreApi();
  late final StoreCart _cart = widget.cart ?? StoreCart.instance;
  Future<ShopStore>? _future;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _line1 = TextEditingController();
  final _line2 = TextEditingController();
  final _suburb = TextEditingController();
  final _city = TextEditingController();
  final _province = TextEditingController();
  final _postal = TextEditingController();
  final _note = TextEditingController();
  final _scroll = ScrollController();

  String? _fulfilment;
  String? _payment;
  bool _accept = false;
  bool _submitting = false;
  final Map<String, String> _errors = {};
  String? _generalError;
  final Map<String, GlobalKey> _keys = {};

  GlobalKey _key(String field) => _keys.putIfAbsent(field, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    if (Constants.authToken.isNotEmpty) {
      _name.text = Constants.myDisplayname;
      _email.text = Constants.myEmail;
    }
    _load();
  }

  void _load() {
    setState(() {
      _future = _cart.load().then((_) async {
        if (_cart.isEmpty) throw const _EmptyCart();
        final store = await _api.store(_cart.storeSlug);
        final options = [
          if (store.delivery.offered) kDelivery,
          if (store.collection.offered) kCollection,
        ];
        if (_fulfilment == null || !options.contains(_fulfilment)) {
          _fulfilment = options.length == 1 ? options.first : null;
        }
        if (_payment == null || !store.paymentMethods.contains(_payment)) {
          _payment = store.paymentMethods.length == 1
              ? store.paymentMethods.first
              : null;
        }
        return store;
      });
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _line1,
      _line2,
      _suburb,
      _city,
      _province,
      _postal,
      _note
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field) || _generalError != null) {
      setState(() {
        _errors.remove(field);
        _generalError = null;
      });
    }
  }

  Map<String, String> _validate(ShopStore store) {
    final e = <String, String>{};
    if (_name.text.trim().isEmpty) {
      e['customer_name'] = 'Your name is required.';
    }
    final email = _email.text.trim();
    if (email.isEmpty) {
      e['customer_email'] = 'Email is required.';
    } else if (!email.contains('@') || !email.split('@').last.contains('.')) {
      e['customer_email'] = 'Enter a valid email address.';
    }
    if (_phone.text.trim().isEmpty) {
      e['customer_phone'] = 'Phone number is required.';
    }
    if (_fulfilment == null) e['fulfilment'] = 'Choose delivery or collection.';
    if (_fulfilment == kDelivery) {
      if (_line1.text.trim().isEmpty) {
        e['address_line1'] = 'Street address is required for delivery.';
      }
      if (_city.text.trim().isEmpty) {
        e['city'] = 'City is required for delivery.';
      }
      if (_postal.text.trim().isEmpty) {
        e['postal_code'] = 'Postal code is required for delivery.';
      }
    }
    if (_payment == null) e['payment_method'] = 'Choose how you will pay.';
    if (!_accept) {
      e['accept_terms'] =
          "Please accept the store's delivery and returns terms.";
    }
    return e;
  }

  void _showFirstError() {
    const order = [
      'customer_name',
      'customer_email',
      'customer_phone',
      'fulfilment',
      'address_line1',
      'suburb',
      'city',
      'province',
      'postal_code',
      'payment_method',
      'accept_terms',
      'general'
    ];
    for (final f in order) {
      if (_errors.containsKey(f) || (f == 'general' && _generalError != null)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = _keys[f]?.currentContext;
          if (ctx != null && ctx.mounted) {
            Scrollable.ensureVisible(ctx,
                duration: const Duration(milliseconds: 250), alignment: 0.2);
          }
        });
        return;
      }
    }
  }

  Future<void> _submit(ShopStore store) async {
    final errors = _validate(store);
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _generalError = null;
    });
    if (errors.isNotEmpty) {
      _showFirstError();
      return;
    }
    setState(() => _submitting = true);
    final delivery = _fulfilment == kDelivery;
    try {
      final result = await _api.checkout({
        'store': store.slug,
        'items': _cart.checkoutItems,
        'customer_name': _name.text.trim(),
        'customer_email': _email.text.trim(),
        'customer_phone': _phone.text.trim(),
        'fulfilment': _fulfilment,
        'address_line1': delivery ? _line1.text.trim() : '',
        'address_line2': delivery ? _line2.text.trim() : '',
        'suburb': delivery ? _suburb.text.trim() : '',
        'city': delivery ? _city.text.trim() : '',
        'province': delivery ? _province.text.trim() : '',
        'postal_code': delivery ? _postal.text.trim() : '',
        'customer_note': _note.text.trim(),
        'payment_method': _payment,
        'accept_terms': _accept,
      });
      final order = result.order;
      await SavedOrders.add(SavedOrder(
        reference: order.reference,
        accessToken: result.accessToken,
        storeName: order.storeName.isEmpty ? store.name : order.storeName,
        total: order.total,
        createdAt: order.createdAt ?? DateTime.now(),
      ));
      await _cart.clear();
      if (!mounted) return;
      if (result.paymentUrl != null) {
        await (widget.openPayment ?? openPaymentPage)(
            context, result.paymentUrl!);
      } else if (result.paymentError != null) {
        showStoreMessage(context,
            'Your order is placed, but online payment could not start: ${result.paymentError} Use "Pay now" on the order to try again.');
      }
      if (!mounted) return;
      final query = Uri(queryParameters: {
        't': result.accessToken,
        if (result.paymentUrl != null) 'paying': '1',
      }).query;
      context.go('/store/order/${Uri.encodeComponent(order.reference)}?$query');
    } on StoreApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        const shown = {
          'customer_name',
          'customer_email',
          'customer_phone',
          'fulfilment',
          'address_line1',
          'address_line2',
          'suburb',
          'city',
          'province',
          'postal_code',
          'customer_note',
          'payment_method',
          'accept_terms'
        };
        if (e.field != null && shown.contains(e.field)) {
          _errors[e.field!] = e.message;
        } else {
          _generalError = e.message;
        }
      });
      _showFirstError();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _generalError = 'Your order could not be placed. Try again.';
      });
      _showFirstError();
    }
  }

  @override
  Widget build(BuildContext context) => StoreScaffold(
        title: 'Checkout',
        backTo: '/store/cart',
        body: FutureBuilder<ShopStore>(
          future: _future,
          builder: (context, snap) {
            if (snap.error is _EmptyCart) {
              return AppEmptyState(
                title: 'Your cart is empty',
                message: 'Add products from a store before you check out.',
                icon: Iconsax.shopping_cart,
                actionLabel: 'Browse stores',
                onAction: () => context.go('/store'),
              );
            }
            if (snap.hasError) {
              return StoreError(
                  error: snap.error!,
                  onRetry: _load,
                  title: 'Checkout could not be loaded');
            }
            if (!snap.hasData) {
              return const StoreLoading(label: 'Preparing checkout…');
            }
            return _form(context, snap.data!);
          },
        ),
      );

  Widget _form(BuildContext context, ShopStore store) {
    final delivery = store.delivery;
    final subtotal = _cart.subtotal;
    final fee = _fulfilment == kDelivery ? delivery.feeFor(subtotal) : 0.0;
    return StoreContent(controller: _scroll, maxWidth: 760, children: [
      StorePanel(
        title: 'Your order from ${store.name}',
        icon: Iconsax.shopping_bag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final l in _cart.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(
                      child: Text('${l.quantity} × ${l.name}',
                          style: gasBody(context)
                              .copyWith(color: GasPalette.ink))),
                  Text(formatRand(l.lineTotal), style: gasBody(context)),
                ]),
              ),
            Divider(color: GasPalette.border, height: 20),
            StoreTotalLine('Subtotal', subtotal),
            if (_fulfilment == kDelivery)
              StoreTotalLine('Delivery', fee, note: fee == 0 ? 'Free' : null),
            StoreTotalLine('Total', subtotal + fee, strong: true),
            if (_fulfilment == kDelivery &&
                delivery.freeOver != null &&
                fee > 0)
              Text(
                  'Free delivery on orders of ${formatRand(delivery.freeOver)} or more.',
                  style: gasSmall(context)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      StorePanel(
        title: 'Your details',
        icon: Iconsax.user,
        child: Column(children: [
          StoreTextField(
            key: _key('customer_name'),
            controller: _name,
            label: 'Full name',
            error: _errors['customer_name'],
            autofillHints: const [AutofillHints.name],
            onChanged: (_) => _clearError('customer_name'),
          ),
          const SizedBox(height: 12),
          StoreFieldRow(children: [
            StoreTextField(
              key: _key('customer_email'),
              controller: _email,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              error: _errors['customer_email'],
              onChanged: (_) => _clearError('customer_email'),
            ),
            StoreTextField(
              key: _key('customer_phone'),
              controller: _phone,
              label: 'Phone number',
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              error: _errors['customer_phone'],
              onChanged: (_) => _clearError('customer_phone'),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      StorePanel(
        key: _key('fulfilment'),
        title: 'Delivery or collection',
        icon: Iconsax.truck_fast,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!delivery.offered && !store.collection.offered)
              Text('This store has not set up delivery or collection yet.',
                  style: gasBody(context)),
            if (delivery.offered)
              StoreChoiceTile(
                key: const ValueKey('fulfilment-delivery'),
                selected: _fulfilment == kDelivery,
                title: 'Delivery',
                icon: Iconsax.truck_fast,
                subtitle: [
                  delivery.feeFor(subtotal) == 0
                      ? 'Free delivery'
                      : 'Delivery fee ${formatRand(delivery.fee)}',
                  if (delivery.time.isNotEmpty) delivery.time,
                  if (delivery.areas.isNotEmpty)
                    'Delivers to ${delivery.areas.join(', ')}',
                ].join(' · '),
                onTap: () => setState(() {
                  _fulfilment = kDelivery;
                  _errors.remove('fulfilment');
                }),
              ),
            if (delivery.offered && store.collection.offered)
              const SizedBox(height: 8),
            if (store.collection.offered)
              StoreChoiceTile(
                key: const ValueKey('fulfilment-collection'),
                selected: _fulfilment == kCollection,
                title: 'Collection',
                icon: Iconsax.building,
                subtitle: [
                  if (store.collection.address.isNotEmpty)
                    store.collection.address
                  else if (store.supplier.address.isNotEmpty)
                    store.supplier.address,
                  if (store.collection.hours.isNotEmpty) store.collection.hours,
                ].join(' · '),
                onTap: () => setState(() {
                  _fulfilment = kCollection;
                  _errors.remove('fulfilment');
                }),
              ),
            StoreFieldError(_errors['fulfilment']),
            if (_fulfilment == kDelivery) ...[
              const SizedBox(height: 16),
              StoreTextField(
                key: _key('address_line1'),
                controller: _line1,
                label: 'Street address',
                autofillHints: const [AutofillHints.streetAddressLine1],
                error: _errors['address_line1'],
                onChanged: (_) => _clearError('address_line1'),
              ),
              const SizedBox(height: 12),
              StoreTextField(
                key: _key('address_line2'),
                controller: _line2,
                label: 'Apartment, unit, building (optional)',
                autofillHints: const [AutofillHints.streetAddressLine2],
                error: _errors['address_line2'],
                onChanged: (_) => _clearError('address_line2'),
              ),
              const SizedBox(height: 12),
              StoreFieldRow(children: [
                StoreTextField(
                  key: _key('suburb'),
                  controller: _suburb,
                  label: 'Suburb',
                  error: _errors['suburb'],
                  onChanged: (_) => _clearError('suburb'),
                ),
                StoreTextField(
                  key: _key('city'),
                  controller: _city,
                  label: 'City',
                  autofillHints: const [AutofillHints.addressCity],
                  error: _errors['city'],
                  onChanged: (_) => _clearError('city'),
                ),
              ]),
              const SizedBox(height: 12),
              StoreFieldRow(children: [
                StoreTextField(
                  key: _key('province'),
                  controller: _province,
                  label: 'Province',
                  autofillHints: const [AutofillHints.addressState],
                  error: _errors['province'],
                  onChanged: (_) => _clearError('province'),
                ),
                StoreTextField(
                  key: _key('postal_code'),
                  controller: _postal,
                  label: 'Postal code',
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.postalCode],
                  error: _errors['postal_code'],
                  onChanged: (_) => _clearError('postal_code'),
                ),
              ]),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      StorePanel(
        title: 'Note for the store (optional)',
        icon: Iconsax.message_text,
        child: StoreTextField(
          controller: _note,
          label: 'Gate code, preferred times, anything else',
          maxLines: 3,
          minLines: 2,
          error: _errors['customer_note'],
          onChanged: (_) => _clearError('customer_note'),
        ),
      ),
      const SizedBox(height: 16),
      StorePanel(
        key: _key('payment_method'),
        title: 'Payment',
        icon: Iconsax.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (store.paymentMethods.isEmpty)
              Text('This store is not taking orders right now.',
                  style: gasBody(context)),
            for (final m in store.paymentMethods) ...[
              StoreChoiceTile(
                key: ValueKey('payment-$m'),
                selected: _payment == m,
                title: paymentMethodLabel(m),
                icon: m == kPaystack ? Iconsax.card : Iconsax.wallet_2,
                subtitle: m == kPaystack
                    ? 'You will finish paying on the secure Paystack page.'
                    : null,
                onTap: () => setState(() {
                  _payment = m;
                  _errors.remove('payment_method');
                }),
                child: m == kPayLater && store.payLaterInstructions.isNotEmpty
                    ? Text(store.payLaterInstructions,
                        style: gasBody(context).copyWith(color: GasPalette.ink))
                    : null,
              ),
              const SizedBox(height: 8),
            ],
            StoreFieldError(_errors['payment_method']),
          ],
        ),
      ),
      const SizedBox(height: 16),
      StoreInkPanel(
        key: _key('accept_terms'),
        padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              key: const ValueKey('accept-terms'),
              value: _accept,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.only(left: 4),
              onChanged: (v) => setState(() {
                _accept = v == true;
                _errors.remove('accept_terms');
              }),
              title: Text(
                  "I accept ${store.name}'s delivery and returns terms.",
                  style: gasBody(context).copyWith(color: GasPalette.ink)),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 8),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  title: Text('Read the terms',
                      style:
                          gasBody(context).copyWith(color: GasPalette.series)),
                  children: [
                    if (delivery.offered) ...[
                      Text('Delivery', style: gasEyebrow(context)),
                      Text(
                          [
                            delivery.fee == 0
                                ? 'Free delivery.'
                                : 'Delivery costs ${formatRand(delivery.fee)}.',
                            if (delivery.freeOver != null)
                              'Free on orders of ${formatRand(delivery.freeOver)} or more.',
                            if (delivery.time.isNotEmpty) delivery.time,
                          ].join(' '),
                          style: gasBody(context)),
                      const SizedBox(height: 8),
                    ],
                    if (store.collection.offered) ...[
                      Text('Collection', style: gasEyebrow(context)),
                      Text(
                          [store.collection.address, store.collection.hours]
                              .where((s) => s.isNotEmpty)
                              .join(' · '),
                          style: gasBody(context)),
                      const SizedBox(height: 8),
                    ],
                    Text('Returns', style: gasEyebrow(context)),
                    Text(
                        store.returnsPolicy.isEmpty
                            ? 'Ask the store about returns.'
                            : store.returnsPolicy,
                        style: gasBody(context)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: StoreFieldError(_errors['accept_terms']),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (_generalError != null)
        KeyedSubtree(
            key: _key('general'), child: StoreErrorBanner(_generalError!)),
      StorePrimaryButton(
        key: const ValueKey('place-order'),
        label: _payment == kPaystack
            ? 'Place order and pay ${formatRand(subtotal + fee)}'
            : 'Place order',
        icon: Iconsax.tick_circle,
        busy: _submitting,
        onPressed: store.paymentMethods.isEmpty ? null : () => _submit(store),
      ),
      const SizedBox(height: 8),
      Text(
          'Prices, stock and the delivery fee are confirmed when you place the order.',
          textAlign: TextAlign.center,
          style: gasSmall(context)),
    ]);
  }
}

class _EmptyCart implements Exception {
  const _EmptyCart();
}
