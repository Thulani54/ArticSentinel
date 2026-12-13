/// Order tracking for shoppers, and their list of orders.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../constants/Constants.dart';
import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_empty_state.dart';
import 'checkout_screens.dart';
import 'store_api.dart';
import 'store_cart.dart';
import 'store_widgets.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({
    super.key,
    required this.reference,
    this.token = '',
    this.justPaying = false,
    this.api,
    this.openPayment,
  });

  final String reference;

  /// The order's access token (guests). Falls back to the saved copy.
  final String token;

  /// The shopper was just sent to Paystack: check when they come back.
  final bool justPaying;
  final StoreApi? api;
  final Future<bool> Function(BuildContext context, String url)? openPayment;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with WidgetsBindingObserver {
  late final StoreApi _api = widget.api ?? StoreApi();
  String _token = '';
  Future<StoreOrder>? _future;
  StoreOrder? _order;
  bool _checking = false;
  bool _starting = false;
  late bool _awaitingReturn = widget.justPaying;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _token = widget.token;
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the Paystack page: check the payment without a tap.
    if (state == AppLifecycleState.resumed &&
        _awaitingReturn &&
        _order?.awaitsOnlinePayment == true) {
      _awaitingReturn = false;
      _verify(quiet: true);
    }
  }

  void _reload() {
    setState(() {
      _future = () async {
        if (_token.isEmpty) {
          _token = await SavedOrders.tokenFor(widget.reference) ?? '';
        }
        final order = await _api.order(widget.reference, token: _token);
        _order = order;
        return order;
      }();
    });
  }

  Future<void> _verify({bool quiet = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final order = await _api.verifyOrder(widget.reference, token: _token);
      if (!mounted) return;
      setState(() {
        _order = order;
        _future = Future.value(order);
      });
      if (order.isPaid) {
        showStoreMessage(context, 'Payment received. Thank you!');
      } else if (!quiet) {
        showStoreMessage(context,
            'We have not received the payment yet. If you have just paid, wait a minute and check again.');
      }
    } on StoreApiException catch (e) {
      if (mounted && !quiet) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _payNow() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final url = await _api.payOrder(widget.reference, token: _token);
      if (!mounted) return;
      final opened =
          await (widget.openPayment ?? openPaymentPage)(context, url);
      _awaitingReturn = opened;
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) => StoreScaffold(
        title: 'Order ${widget.reference}',
        subtitle: _order?.storeName,
        backTo: '/store/my-orders',
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: _reload,
              icon: Icon(Iconsax.refresh, color: GasPalette.ink)),
        ],
        body: StoreFuture<StoreOrder>(
          future: _future,
          onRetry: _reload,
          errorTitle: 'This order could not be loaded',
          loadingLabel: 'Loading your order…',
          builder: (context, order) => RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: _body(context, order),
          ),
        ),
      );

  Widget _body(BuildContext context, StoreOrder order) {
    final payment = _paymentPanel(context, order);
    final details = [
      StorePanel(
        title: 'Progress',
        icon: Iconsax.activity,
        child: OrderTimeline(events: order.events),
      ),
      StorePanel(
        title: 'Items',
        icon: Iconsax.shopping_bag,
        child: OrderItemsList(order: order),
      ),
      StorePanel(
        title: order.isDelivery ? 'Delivery' : 'Collection',
        icon: order.isDelivery ? Iconsax.truck_fast : Iconsax.building,
        child: FulfilmentDetails(order: order),
      ),
      StorePanel(
        title: 'Store',
        icon: Iconsax.shop,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoreInfoLine('Name', order.storeName),
            if (order.storeEmail.isNotEmpty)
              StoreInfoLine('Email', order.storeEmail,
                  onTap: () => openStoreLink(context,
                      'mailto:${order.storeEmail}?subject=Order ${order.reference}')),
            if (order.storePhone.isNotEmpty)
              StoreInfoLine('Phone', order.storePhone,
                  onTap: () => openStoreLink(
                      context, 'tel:${order.storePhone.replaceAll(' ', '')}')),
            if (order.storeReturnsPolicy.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Returns policy', style: gasEyebrow(context)),
              const SizedBox(height: 4),
              Text(order.storeReturnsPolicy, style: gasBody(context)),
            ],
          ],
        ),
      ),
    ];
    return StoreContent(children: [
      GPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              OrderStatusChip(order.status, label: order.label),
              PaymentStatusChip(order.paymentStatus),
            ]),
            const SizedBox(height: 10),
            Text(formatRand(order.total), style: gasData(context, size: 24)),
            Text(
                [
                  if (order.createdAt != null)
                    'Placed ${formatStoreDate(order.createdAt)}',
                  paymentMethodLabel(order.paymentMethod),
                ].join(' · '),
                style: gasSmall(context)),
          ],
        ),
      ),
      if (payment != null) ...[const SizedBox(height: 16), payment],
      const SizedBox(height: 16),
      StoreGrid(minWidth: 380, gap: 16, children: details),
    ]);
  }

  Widget? _paymentPanel(BuildContext context, StoreOrder order) {
    if (order.awaitsOnlinePayment) {
      return StorePanel(
        title: 'Payment',
        icon: Iconsax.card,
        subtitle: order.canPayOnline
            ? 'Your order is reserved while we wait for your Paystack payment.'
            : null,
        child: Wrap(spacing: 12, runSpacing: 12, children: [
          StorePrimaryButton(
            key: const ValueKey('order-check-payment'),
            label: "I've paid — check payment",
            icon: Iconsax.tick_circle,
            busy: _checking,
            onPressed: () => _verify(),
          ),
          if (order.canPayOnline)
            StoreSecondaryButton(
              key: const ValueKey('order-pay-now'),
              label: 'Pay now',
              icon: Iconsax.card,
              busy: _starting,
              onPressed: _payNow,
            ),
        ]),
      );
    }
    if (order.paymentMethod == kPayLater &&
        !order.isPaid &&
        !order.isCancelled) {
      return StorePanel(
        title: 'How to pay',
        icon: Iconsax.wallet_2,
        child: Text(
            order.payLaterInstructions.isEmpty
                ? 'Pay the store on ${order.isDelivery ? 'delivery' : 'collection'}.'
                : order.payLaterInstructions,
            style: gasBody(context).copyWith(color: GasPalette.ink)),
      );
    }
    return null;
  }
}

/// Delivery address, collection point, courier and tracking.
class FulfilmentDetails extends StatelessWidget {
  const FulfilmentDetails({super.key, required this.order});
  final StoreOrder order;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.isDelivery) ...[
            if (order.address != null && order.address!.lines.isNotEmpty)
              StoreInfoLine('Address', order.address!.lines.join('\n'))
            else
              Text('No delivery address.', style: gasBody(context)),
          ] else ...[
            StoreInfoLine(
                'Collect from',
                order.collectionAddress.isEmpty
                    ? 'The store will confirm the address.'
                    : order.collectionAddress),
            if (order.collectionHours.isNotEmpty)
              StoreInfoLine('Hours', order.collectionHours),
          ],
          if (order.courier.isNotEmpty) StoreInfoLine('Courier', order.courier),
          if (order.trackingNumber.isNotEmpty)
            StoreInfoLine('Tracking number', order.trackingNumber),
          if (order.trackingUrl.isNotEmpty)
            StoreInfoLine('Track parcel', 'Open the courier tracking page',
                onTap: () => openStoreLink(context, order.trackingUrl)),
        ],
      );
}

// ---------------------------------------------------------------- my orders

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key, this.api});
  final StoreApi? api;

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersData {
  const _MyOrdersData(this.account, this.device, this.accountError);
  final List<OrderRow> account;
  final List<SavedOrder> device;
  final String? accountError;
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  late final StoreApi _api = widget.api ?? StoreApi();
  Future<_MyOrdersData>? _future;

  bool get _signedIn => Constants.authToken.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = () async {
        final device = await SavedOrders.load();
        if (!_signedIn) return _MyOrdersData(const [], device, null);
        try {
          final account = await _api.myOrders();
          final known = {for (final o in account) o.reference};
          return _MyOrdersData(account,
              device.where((o) => !known.contains(o.reference)).toList(), null);
        } on StoreApiException catch (e) {
          // Without the account list, still show the orders saved here,
          // unless there are none: then the error is the page.
          if (device.isEmpty) rethrow;
          return _MyOrdersData(const [], device, e.message);
        }
      }();
    });
  }

  void _open(String reference, String token) =>
      context.push('/store/order/${Uri.encodeComponent(reference)}'
          '${token.isEmpty ? '' : '?t=${Uri.encodeQueryComponent(token)}'}');

  @override
  Widget build(BuildContext context) => StoreScaffold(
        title: 'My orders',
        backTo: '/store',
        body: StoreFuture<_MyOrdersData>(
          future: _future,
          onRetry: _reload,
          errorTitle: 'Your orders could not be loaded',
          loadingLabel: 'Loading your orders…',
          builder: (context, data) {
            if (data.account.isEmpty && data.device.isEmpty) {
              return AppEmptyState(
                title: 'No orders yet',
                message: 'Orders you place in the shop will appear here.',
                icon: Iconsax.receipt_2,
                actionLabel: 'Browse stores',
                onAction: () => context.go('/store'),
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: StoreContent(maxWidth: 760, children: [
                if (data.accountError != null)
                  StoreErrorBanner(data.accountError!),
                for (final o in data.account) ...[
                  _OrderRowCard(
                    reference: o.reference,
                    title: o.storeName,
                    subtitle: [
                      if (o.createdAt != null) formatStoreDate(o.createdAt),
                      '${o.itemCount} item${o.itemCount == 1 ? '' : 's'}',
                    ].join(' · '),
                    total: o.total,
                    chips: [
                      OrderStatusChip(o.status, label: o.label),
                      PaymentStatusChip(o.paymentStatus),
                    ],
                    onTap: () => _open(o.reference, o.accessToken),
                  ),
                  const SizedBox(height: 10),
                ],
                if (data.device.isNotEmpty) ...[
                  if (data.account.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('Saved on this device', style: gasEyebrow(context)),
                    const SizedBox(height: 8),
                  ],
                  for (final o in data.device) ...[
                    _OrderRowCard(
                      reference: o.reference,
                      title: o.storeName.isEmpty ? 'Order' : o.storeName,
                      subtitle: o.createdAt == null
                          ? ''
                          : formatStoreDate(o.createdAt!.toLocal()),
                      total: o.total,
                      chips: const [],
                      onTap: () => _open(o.reference, o.accessToken),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ]),
            );
          },
        ),
      );
}

class _OrderRowCard extends StatelessWidget {
  const _OrderRowCard({
    required this.reference,
    required this.title,
    required this.subtitle,
    required this.total,
    required this.chips,
    required this.onTap,
  });
  final String reference, title, subtitle;
  final double? total;
  final List<Widget> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: GPanel(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: gasBody(context).copyWith(
                          color: GasPalette.ink, fontWeight: FontWeight.w700)),
                  Text('Order $reference', style: gasSmall(context)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, style: gasSmall(context)),
                  if (chips.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: chips),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(formatRand(total),
                style: gasBody(context).copyWith(
                    color: GasPalette.ink, fontWeight: FontWeight.w700)),
            Icon(Iconsax.arrow_right_3, size: 16, color: GasPalette.ink2),
          ]),
        ),
      );
}
