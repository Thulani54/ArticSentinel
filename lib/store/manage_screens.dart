/// "My store": the signed-in company's orders, products and settings.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../constants/Constants.dart';
import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/mobile_forms.dart';
import 'manage_products.dart';
import 'manage_settings.dart';
import 'order_screens.dart';
import 'store_api.dart';
import 'store_widgets.dart';

class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen(
      {super.key, int? companyId, this.api, this.initialTab = 0})
      : _companyId = companyId;
  final int? _companyId;
  final StoreApi? api;
  final int initialTab;

  int get companyId => _companyId ?? Constants.myBusiness.businessUid;

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen>
    with SingleTickerProviderStateMixin {
  late final StoreApi _api = widget.api ?? StoreApi();
  late final TabController _tabs = TabController(
      length: 3, vsync: this, initialIndex: widget.initialTab.clamp(0, 2));
  Future<ManageStoreResponse>? _future;
  Future<StoreSummary>? _summary;
  ManagedStore? _latest; // updated by saves, for the summary card
  final _ordersKey = GlobalKey<ManageOrdersTabState>();

  @override
  void initState() {
    super.initState();
    if (widget.companyId != 0) _reload();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _latest = null;
      _future = _api.manageStore(widget.companyId);
      _summary = _api.summary(widget.companyId);
    });
  }

  void _refreshSummary() => setState(() {
        _summary = _api.summary(widget.companyId);
      });

  void _storeSaved(ManagedStore store, {required bool created}) {
    _latest = store;
    if (created) {
      _reload();
    } else {
      _refreshSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.companyId == 0) {
      return const StoreScaffold(
        title: 'My store',
        backTo: '/store',
        body: AppEmptyState(
          title: 'Sign in with your company',
          message:
              'Store management is for signed-in company accounts. Sign in to set up your store.',
          icon: Iconsax.shop,
        ),
      );
    }
    return StoreScaffold(
      title: 'My store',
      subtitle: Constants.business_name,
      backTo: '/store',
      actions: [
        IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              _reload();
              _ordersKey.currentState?.reload();
            },
            icon: Icon(Iconsax.refresh, color: GasPalette.ink)),
      ],
      body: StoreFuture<ManageStoreResponse>(
        future: _future,
        onRetry: _reload,
        errorTitle: 'Your store could not be loaded',
        loadingLabel: 'Loading your store…',
        builder: (context, data) {
          final store = data.store;
          if (store == null) {
            return StoreSettingsForm(
              companyId: widget.companyId,
              api: _api,
              defaults: data.defaults,
              header: const StoreNote(
                'Set up your store: add its name and details, then save. '
                'You can add products and publish it after that.',
                icon: Iconsax.shop_add,
              ),
              onSaved: _storeSaved,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StoreSummaryCard(
                future: _summary,
                store: _latest ?? store,
                onRetry: _refreshSummary,
                onShowNew: () {
                  _tabs.animateTo(0);
                  _ordersKey.currentState?.setFilter('new');
                },
              ),
              Material(
                color: Colors.transparent,
                child: TabBar(
                  controller: _tabs,
                  labelColor: GasPalette.primary,
                  unselectedLabelColor: GasPalette.ink2,
                  indicatorColor: GasPalette.primary,
                  tabs: const [
                    Tab(
                        text: 'Orders',
                        icon: Icon(Iconsax.receipt_2, size: 18)),
                    Tab(text: 'Products', icon: Icon(Iconsax.box, size: 18)),
                    Tab(
                        text: 'Settings',
                        icon: Icon(Iconsax.setting_2, size: 18)),
                  ],
                ),
              ),
              Divider(height: 1, color: GasPalette.border),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    ManageOrdersTab(
                        key: _ordersKey,
                        companyId: widget.companyId,
                        api: _api,
                        onChanged: _refreshSummary),
                    ManageProductsTab(
                        companyId: widget.companyId,
                        api: _api,
                        onChanged: _refreshSummary),
                    StoreSettingsForm(
                        companyId: widget.companyId,
                        api: _api,
                        store: store,
                        onSaved: _storeSaved),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// `manage/<id>/summary/`: new and open orders at a glance.
class StoreSummaryCard extends StatelessWidget {
  const StoreSummaryCard({
    super.key,
    required this.future,
    required this.store,
    required this.onRetry,
    this.onShowNew,
  });
  final Future<StoreSummary>? future;
  final ManagedStore store;
  final VoidCallback onRetry;
  final VoidCallback? onShowNew;

  @override
  Widget build(BuildContext context) {
    final pad = isPhoneLayout(context) ? 12.0 : 20.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, pad, pad, 4),
      child: GPanel(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<StoreSummary>(
          future: future,
          builder: (context, snap) {
            if (snap.hasError) {
              return Row(children: [
                Expanded(
                    child: Text(
                        'Order summary unavailable: ${storeErrorText(snap.error!)}',
                        style: gasSmall(context))),
                TextButton(onPressed: onRetry, child: const Text('Try again')),
              ]);
            }
            final s = snap.data;
            final published = s?.published ?? store.isPublished;
            final tiles = [
              _tile(context, 'New orders', s == null ? '…' : '${s.newOrders}',
                  highlight: (s?.newOrders ?? 0) > 0, onTap: onShowNew),
              _tile(
                  context, 'Open orders', s == null ? '…' : '${s.openOrders}'),
              _tile(context, 'Products', s == null ? '…' : '${s.products}'),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  StoreNetImage(
                      url: store.logoUrl,
                      width: 36,
                      height: 36,
                      icon: Iconsax.shop),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: gasTitle(context)),
                  ),
                  GChip(published ? 'Published' : 'Not published',
                      tone: published ? GChipTone.good : GChipTone.warn,
                      dot: true),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: tiles[i]),
                  ]
                ]),
                if (published && store.slug.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () => context.push('/store/${store.slug}'),
                      icon: const Icon(Iconsax.eye, size: 16),
                      label: const Text('View as a shopper'),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, String label, String value,
      {bool highlight = false, VoidCallback? onTap}) {
    final body = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: highlight ? GasPalette.flameSoft : GasPalette.panelAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GasPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: gasSmall(context)),
          Text(value,
              style: gasData(context,
                  size: 20, color: highlight ? GasPalette.flameDeep : null)),
        ],
      ),
    );
    return onTap == null
        ? body
        : InkWell(
            borderRadius: BorderRadius.circular(10), onTap: onTap, child: body);
  }
}

// ---------------------------------------------------------------- orders

class ManageOrdersTab extends StatefulWidget {
  const ManageOrdersTab(
      {super.key, required this.companyId, required this.api, this.onChanged});
  final int companyId;
  final StoreApi api;
  final VoidCallback? onChanged;

  @override
  State<ManageOrdersTab> createState() => ManageOrdersTabState();
}

class ManageOrdersTabState extends State<ManageOrdersTab>
    with AutomaticKeepAliveClientMixin {
  static const _pageSize = 50;
  String _status = 'open';
  final _search = TextEditingController();
  String _q = '';
  OrdersPage? _page;
  final List<OrderRow> _rows = [];
  Object? _error;
  bool _loading = false;
  bool _loadingMore = false;
  int _request = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void setFilter(String status) {
    if (_status == status) return;
    setState(() => _status = status);
    reload();
  }

  Future<void> reload() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.api.manageOrders(widget.companyId,
          status: _status, q: _q, limit: _pageSize);
      if (!mounted || request != _request) return;
      setState(() {
        _page = page;
        _rows
          ..clear()
          ..addAll(page.orders);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.api.manageOrders(widget.companyId,
          status: _status, q: _q, offset: _rows.length, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _page = page;
        _rows.addAll(page.orders);
      });
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _open(OrderRow row) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => ManageOrderScreen(
            companyId: widget.companyId,
            reference: row.reference,
            api: widget.api)));
    if (changed == true) {
      reload();
      widget.onChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final counts = _page?.counts ?? const <String, int>{};
    final filters = ['open', 'all', ...kOrderStatuses];
    final pad = isPhoneLayout(context) ? 12.0 : 20.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 0),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              _q = v.trim();
              reload();
            },
            decoration: mobileInputDecoration(
              context,
              InputDecoration(
                labelText: 'Search orders',
                hintText: 'Reference, customer name or email',
                border: const OutlineInputBorder(),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        onPressed: () {
                          _search.clear();
                          _q = '';
                          reload();
                        },
                        icon: const Icon(Icons.close)),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 4),
            children: [
              for (final f in filters)
                if (f == 'open' ||
                    f == 'all' ||
                    (counts[f] ?? 0) > 0 ||
                    f == _status)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: ValueKey('order-filter-$f'),
                      selected: _status == f,
                      onSelected: (_) => setFilter(f),
                      label: Text(_filterLabel(f, counts)),
                    ),
                  ),
            ],
          ),
        ),
        Expanded(child: _list(context, pad)),
      ],
    );
  }

  String _filterLabel(String f, Map<String, int> counts) {
    final n = f == 'all'
        ? counts.entries
            .where((e) => e.key != 'open')
            .fold<int>(0, (sum, e) => sum + e.value)
        : counts[f];
    return n == null || (_page == null)
        ? statusLabel(f)
        : '${statusLabel(f)} ($n)';
  }

  Widget _list(BuildContext context, double pad) {
    if (_error != null && _rows.isEmpty) {
      return StoreError(
          error: _error!,
          onRetry: reload,
          title: 'Orders could not be loaded',
          compact: true);
    }
    if (_loading && _rows.isEmpty) {
      return const StoreLoading(label: 'Loading orders…');
    }
    if (_rows.isEmpty) {
      return RefreshIndicator(
        onRefresh: reload,
        child: ListView(children: [
          AppEmptyState(
            compact: true,
            title: _q.isNotEmpty
                ? 'No matching orders'
                : _status == 'open'
                    ? 'No open orders'
                    : 'No ${statusLabel(_status).toLowerCase()} orders',
            message: _q.isNotEmpty
                ? 'Try another reference, name or email.'
                : 'New orders appear here as soon as shoppers place them.',
            icon: Iconsax.receipt_2,
          ),
        ]),
      );
    }
    final more = (_page?.total ?? 0) > _rows.length;
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(pad, 8, pad, 32),
        itemCount: _rows.length + (more ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          if (i == _rows.length) {
            return Center(
              child: StoreSecondaryButton(
                  label: 'Load more orders',
                  busy: _loadingMore,
                  onPressed: _loadMore),
            );
          }
          final o = _rows[i];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: InkWell(
                key: ValueKey('manage-order-${o.reference}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => _open(o),
                child: GPanel(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              o.customerName.isEmpty
                                  ? o.reference
                                  : o.customerName,
                              style: gasBody(context).copyWith(
                                  color: GasPalette.ink,
                                  fontWeight: FontWeight.w700)),
                          Text(
                              [
                                o.reference,
                                if (o.createdAt != null)
                                  formatStoreDate(o.createdAt),
                                '${o.itemCount} item${o.itemCount == 1 ? '' : 's'}',
                                o.fulfilment == kCollection
                                    ? 'Collection'
                                    : 'Delivery',
                              ].join(' · '),
                              style: gasSmall(context)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            OrderStatusChip(o.status, label: o.label),
                            PaymentStatusChip(o.paymentStatus),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(formatRand(o.total),
                        style: gasBody(context).copyWith(
                            color: GasPalette.ink,
                            fontWeight: FontWeight.w700)),
                    Icon(Iconsax.arrow_right_3,
                        size: 16, color: GasPalette.ink2),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- one order

class ManageOrderScreen extends StatefulWidget {
  const ManageOrderScreen(
      {super.key,
      required this.companyId,
      required this.reference,
      required this.api});
  final int companyId;
  final String reference;
  final StoreApi api;

  @override
  State<ManageOrderScreen> createState() => _ManageOrderScreenState();
}

class _ManageOrderScreenState extends State<ManageOrderScreen> {
  Future<StoreOrder>? _future;
  StoreOrder? _order;
  bool _changed = false;
  String? _busy;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
        _future = widget.api
            .manageOrder(widget.companyId, widget.reference)
            .then((o) => _order = o);
      });

  void _apply(StoreOrder order, String message) {
    setState(() {
      _order = order;
      _future = Future.value(order);
      _changed = true;
    });
    showStoreMessage(context, message);
  }

  Future<void> _setStatus(StatusOption option) async {
    final input = await showMobileDialog<_StatusInput>(
      context: context,
      builder: (_) => _StatusDialog(option: option),
    );
    if (input == null || !mounted) return;
    setState(() => _busy = option.status);
    try {
      final order = await widget.api.setOrderStatus(
          widget.companyId, widget.reference, option.status,
          note: input.note,
          courier: input.courier,
          trackingNumber: input.trackingNumber,
          trackingUrl: input.trackingUrl);
      if (!mounted) return;
      _apply(order,
          'Order marked ${option.label.toLowerCase()}. The customer has been emailed.');
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
      if (e.statusCode == 409) _reload();
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _markPaid() async {
    final input = await showMobileDialog<_StatusInput>(
      context: context,
      builder: (_) => const _StatusDialog(
          option: StatusOption('paid', 'Paid'), markPaid: true),
    );
    if (input == null || !mounted) return;
    setState(() => _busy = 'paid');
    try {
      final order = await widget.api
          .markOrderPaid(widget.companyId, widget.reference, note: input.note);
      if (!mounted) return;
      _apply(order, 'Order marked paid. The customer has been emailed.');
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(_changed);
        },
        child: StoreScaffold(
          title: 'Order ${widget.reference}',
          subtitle: _order?.customerName,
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
            loadingLabel: 'Loading order…',
            builder: _body,
          ),
        ),
      );

  Widget _body(BuildContext context, StoreOrder order) {
    final actions = [
      for (final option in order.nextStatuses)
        option.status == 'cancelled'
            ? StoreSecondaryButton(
                key: ValueKey('status-action-${option.status}'),
                label: 'Cancel order',
                icon: Iconsax.close_circle,
                destructive: true,
                busy: _busy == option.status,
                onPressed: _busy == null ? () => _setStatus(option) : null,
              )
            : StorePrimaryButton(
                key: ValueKey('status-action-${option.status}'),
                label: 'Mark ${option.label.toLowerCase()}',
                icon: _statusIcon(option.status),
                busy: _busy == option.status,
                onPressed: _busy == null ? () => _setStatus(option) : null,
              ),
      if (order.canMarkPaid)
        StoreSecondaryButton(
          key: const ValueKey('status-action-mark-paid'),
          label: 'Mark as paid',
          icon: Iconsax.money_tick,
          busy: _busy == 'paid',
          onPressed: _busy == null ? _markPaid : null,
        ),
    ];
    final panels = [
      StorePanel(
        title: 'Customer',
        icon: Iconsax.user,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoreInfoLine('Name', order.customerName),
            if (order.customerEmail.isNotEmpty)
              StoreInfoLine('Email', order.customerEmail,
                  onTap: () => openStoreLink(context,
                      'mailto:${order.customerEmail}?subject=Order ${order.reference}')),
            if (order.customerPhone.isNotEmpty)
              StoreInfoLine('Phone', order.customerPhone,
                  onTap: () => openStoreLink(context,
                      'tel:${order.customerPhone.replaceAll(' ', '')}')),
            if (order.customerNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Note from the customer', style: gasEyebrow(context)),
              const SizedBox(height: 4),
              Text(order.customerNote,
                  style: gasBody(context).copyWith(color: GasPalette.ink)),
            ],
          ],
        ),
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
        title: 'Payment',
        icon: Iconsax.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StoreInfoLine('Method', paymentMethodLabel(order.paymentMethod)),
            StoreInfoLine('Status', paymentStatusLabel(order.paymentStatus)),
            if (order.paidAt != null)
              StoreInfoLine('Paid', formatStoreDate(order.paidAt)),
          ],
        ),
      ),
      StorePanel(
        title: 'Timeline',
        icon: Iconsax.activity,
        child: OrderTimeline(events: order.events, showByStore: true),
      ),
    ];
    return StoreContent(children: [
      GPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              OrderStatusChip(order.status, label: order.label),
              PaymentStatusChip(order.paymentStatus),
              GChip(order.isDelivery ? 'Delivery' : 'Collection',
                  tone: GChipTone.neutral),
            ]),
            const SizedBox(height: 10),
            Text(formatRand(order.total), style: gasData(context, size: 24)),
            if (order.createdAt != null)
              Text('Placed ${formatStoreDate(order.createdAt)}',
                  style: gasSmall(context)),
            if (order.status == 'awaiting_payment') ...[
              const SizedBox(height: 10),
              const StoreNote(
                  'Waiting for the shopper to pay online. Do not send this order yet. '
                  'Unpaid online orders are cancelled after 2 hours.'),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Next step', style: gasEyebrow(context)),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 10, children: actions),
            ] else ...[
              const SizedBox(height: 10),
              Text('This order is complete. There is nothing more to do.',
                  style: gasSmall(context)),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      StoreGrid(minWidth: 380, gap: 16, children: panels),
    ]);
  }

  IconData _statusIcon(String status) => switch (status) {
        'confirmed' => Iconsax.tick_circle,
        'packed' => Iconsax.box,
        'dispatched' => Iconsax.truck_fast,
        'ready_for_collection' => Iconsax.building,
        'delivered' || 'collected' => Iconsax.tick_square,
        _ => Iconsax.arrow_right_1,
      };
}

class _StatusInput {
  const _StatusInput(
      {this.note = '',
      this.courier = '',
      this.trackingNumber = '',
      this.trackingUrl = ''});
  final String note, courier, trackingNumber, trackingUrl;
}

class _StatusDialog extends StatefulWidget {
  const _StatusDialog({required this.option, this.markPaid = false});
  final StatusOption option;
  final bool markPaid;

  @override
  State<_StatusDialog> createState() => _StatusDialogState();
}

class _StatusDialogState extends State<_StatusDialog> {
  final _note = TextEditingController();
  final _courier = TextEditingController();
  final _tracking = TextEditingController();
  final _url = TextEditingController();
  String? _courierError, _urlError;

  bool get _dispatch => widget.option.status == 'dispatched';
  bool get _cancel => widget.option.status == 'cancelled';

  @override
  void dispose() {
    for (final c in [_note, _courier, _tracking, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_dispatch) {
      final url = _url.text.trim();
      setState(() {
        _courierError =
            _courier.text.trim().isEmpty ? 'Enter the courier.' : null;
        _urlError = url.isNotEmpty &&
                !(url.startsWith('http://') || url.startsWith('https://'))
            ? 'Enter a link starting with https://'
            : null;
      });
      if (_courierError != null || _urlError != null) return;
    }
    Navigator.of(context).pop(_StatusInput(
      note: _note.text.trim(),
      courier: _courier.text.trim(),
      trackingNumber: _tracking.text.trim(),
      trackingUrl: _url.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.markPaid
        ? 'Mark as paid'
        : _cancel
            ? 'Cancel this order?'
            : 'Mark ${widget.option.label.toLowerCase()}';
    return MobileAlertDialog(
      title: Text(title),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                widget.markPaid
                    ? 'Record that you have received the money. The customer is emailed a receipt.'
                    : _cancel
                        ? 'The customer is emailed and any reserved stock is released. This cannot be undone.'
                        : 'The customer is emailed about this update.',
                style: gasBody(context)),
            const SizedBox(height: 16),
            if (_dispatch) ...[
              StoreTextField(
                key: const ValueKey('dispatch-courier'),
                controller: _courier,
                label: 'Courier',
                hint: 'The Courier Guy, own driver…',
                error: _courierError,
              ),
              const SizedBox(height: 12),
              StoreTextField(
                key: const ValueKey('dispatch-tracking-number'),
                controller: _tracking,
                label: 'Tracking number',
                helper: 'Leave blank if there is none.',
              ),
              const SizedBox(height: 12),
              StoreTextField(
                key: const ValueKey('dispatch-tracking-url'),
                controller: _url,
                label: 'Tracking link (optional)',
                keyboardType: TextInputType.url,
                error: _urlError,
              ),
              const SizedBox(height: 12),
            ],
            StoreTextField(
              key: const ValueKey('status-note'),
              controller: _note,
              label: _cancel
                  ? 'Reason for the customer (optional)'
                  : 'Note to the customer (optional)',
              maxLines: 3,
              minLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(_cancel ? 'Keep order' : 'Cancel')),
        FilledButton(
          key: const ValueKey('status-confirm'),
          style: _cancel
              ? FilledButton.styleFrom(backgroundColor: GasPalette.crit)
              : null,
          onPressed: _submit,
          child: Text(widget.markPaid
              ? 'Mark as paid'
              : _cancel
                  ? 'Cancel order'
                  : 'Mark ${widget.option.label.toLowerCase()}'),
        ),
      ],
    );
  }
}
