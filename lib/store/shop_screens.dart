/// Shopping: all stores, one store with its products and terms, a product.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../constants/Constants.dart';
import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/mobile_forms.dart';
import 'store_api.dart';
import 'store_cart.dart';
import 'store_widgets.dart';

/// Adds to the cart, asking first when the cart holds another store.
/// Returns true when the product was added.
Future<bool> addToCartWithPrompt(
  BuildContext context, {
  required StoreCart cart,
  required String storeSlug,
  required String storeName,
  required StoreProduct product,
  int quantity = 1,
}) async {
  await cart.load();
  var result = await cart.add(
      storeSlug: storeSlug,
      storeName: storeName,
      product: product,
      quantity: quantity);
  if (result == CartAddResult.otherStore) {
    if (!context.mounted) return false;
    final replace = await confirmStoreAction(
      context,
      title: 'Start a new cart?',
      message: 'Your cart has items from ${cart.storeName}. An order can only '
          'come from one store. Replace them with ${product.name} from '
          '$storeName?',
      confirmLabel: 'Replace cart',
      cancelLabel: 'Keep my cart',
    );
    if (!replace) return false;
    result = await cart.add(
        storeSlug: storeSlug,
        storeName: storeName,
        product: product,
        quantity: quantity,
        replace: true);
  }
  if (context.mounted) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('${product.name} added to your cart'),
        action: SnackBarAction(
            label: 'View cart', onPressed: () => context.push('/store/cart')),
      ));
  }
  return result == CartAddResult.added;
}

bool get _companySignedIn =>
    Constants.authToken.isNotEmpty && Constants.myBusiness.businessUid != 0;

// ---------------------------------------------------------------- all stores

class StoreListScreen extends StatefulWidget {
  const StoreListScreen({super.key, this.api, this.cart});
  final StoreApi? api;
  final StoreCart? cart;

  @override
  State<StoreListScreen> createState() => _StoreListScreenState();
}

class _StoreListScreenState extends State<StoreListScreen> {
  late final StoreApi _api = widget.api ?? StoreApi();
  late final StoreCart _cart = widget.cart ?? StoreCart.instance;
  Future<List<ShopStore>>? _future;

  @override
  void initState() {
    super.initState();
    _cart.load();
    _reload();
  }

  void _reload() => setState(() {
        _future = _api.stores();
      });

  @override
  Widget build(BuildContext context) => StoreScaffold(
        title: 'Shop',
        subtitle: 'Buy from companies on Artic Sentinel',
        actions: [
          IconButton(
              tooltip: 'My orders',
              onPressed: () => context.push('/store/my-orders'),
              icon: Icon(Iconsax.receipt_2, color: GasPalette.ink)),
          CartButton(cart: _cart),
        ],
        body: StoreFuture<List<ShopStore>>(
          future: _future,
          onRetry: _reload,
          errorTitle: 'Stores could not be loaded',
          loadingLabel: 'Loading stores…',
          builder: (context, stores) => RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: StoreContent(children: [
              if (_companySignedIn) ...[
                GPanel(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Icon(Iconsax.shop, color: GasPalette.primary),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('Sell your own products and manage orders.',
                            style: gasBody(context))),
                    const SizedBox(width: 8),
                    StoreSecondaryButton(
                        label: 'My store',
                        onPressed: () => context.push('/my-store')),
                  ]),
                ),
                const SizedBox(height: 16),
              ],
              if (stores.isEmpty)
                const AppEmptyState(
                  title: 'No stores yet',
                  message:
                      'When companies publish their stores, you will find them here.',
                  icon: Iconsax.shop,
                )
              else
                StoreGrid(
                  minWidth: 300,
                  children: [
                    for (final s in stores)
                      _StoreCard(
                          store: s,
                          onTap: () => context
                              .push('/store/${Uri.encodeComponent(s.slug)}')),
                  ],
                ),
            ]),
          ),
        ),
      );
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store, required this.onTap});
  final ShopStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Open ${store.name}',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: GPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  StoreNetImage(
                      url: store.logoUrl,
                      width: 52,
                      height: 52,
                      icon: Iconsax.shop),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(store.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: gasTitle(context)),
                        if (store.tagline.isNotEmpty)
                          Text(store.tagline,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: gasBody(context)),
                      ],
                    ),
                  ),
                  Icon(Iconsax.arrow_right_3, color: GasPalette.ink2, size: 18),
                ]),
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  if (store.productCount != null)
                    GChip(
                        '${store.productCount} product${store.productCount == 1 ? '' : 's'}',
                        tone: GChipTone.neutral),
                  if (store.delivery.offered)
                    const GChip('Delivery', tone: GChipTone.neutral),
                  if (store.collection.offered)
                    const GChip('Collection', tone: GChipTone.neutral),
                  if (store.acceptsPaystack)
                    const GChip('Pay online', tone: GChipTone.good),
                ]),
              ],
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------- one store

class StoreDetailScreen extends StatefulWidget {
  const StoreDetailScreen({super.key, required this.slug, this.api, this.cart});
  final String slug;
  final StoreApi? api;
  final StoreCart? cart;

  @override
  State<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends State<StoreDetailScreen> {
  late final StoreApi _api = widget.api ?? StoreApi();
  late final StoreCart _cart = widget.cart ?? StoreCart.instance;
  Future<ShopStore>? _future;
  String? _category;

  @override
  void initState() {
    super.initState();
    _cart.load();
    _reload();
  }

  void _reload() => setState(() {
        _future = _api.store(widget.slug);
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<ShopStore>(
        future: _future,
        builder: (context, snap) {
          final store = snap.data;
          return StoreScaffold(
            title: store?.name ?? 'Store',
            subtitle: store?.tagline,
            backTo: '/store',
            actions: [CartButton(cart: _cart)],
            body: StoreFuture<ShopStore>(
              future: _future,
              onRetry: _reload,
              errorTitle: 'This store could not be loaded',
              loadingLabel: 'Loading store…',
              builder: _body,
            ),
          );
        },
      );

  Widget _body(BuildContext context, ShopStore store) {
    final categories = {
      for (final p in store.products)
        if (p.category.trim().isNotEmpty) p.category.trim()
    }.toList()
      ..sort();
    final products = _category == null
        ? store.products
        : store.products.where((p) => p.category.trim() == _category).toList();
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        await _future;
      },
      child: StoreContent(children: [
        GPanel(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            StoreNetImage(
                url: store.logoUrl, width: 64, height: 64, icon: Iconsax.shop),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(store.name,
                      style: gasTitle(context).copyWith(fontSize: 18)),
                  if (store.tagline.isNotEmpty)
                    Text(store.tagline, style: gasBody(context)),
                  if (store.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(store.description,
                        style:
                            gasBody(context).copyWith(color: GasPalette.ink)),
                  ],
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        if (categories.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final c in [null, ...categories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c ?? 'All'),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        if (products.isEmpty)
          const AppEmptyState(
            compact: true,
            title: 'No products here yet',
            message:
                'This store has nothing for sale right now. Check back soon.',
            icon: Iconsax.box,
          )
        else
          StoreGrid(
            minWidth: isPhoneLayout(context) ? 160 : 220,
            children: [
              for (final p in products)
                _ProductCard(
                  product: p,
                  onOpen: () => context.push('/store/product/${p.id}'),
                  onAdd: p.inStock
                      ? () => addToCartWithPrompt(context,
                          cart: _cart,
                          storeSlug: store.slug,
                          storeName: store.name,
                          product: p)
                      : null,
                ),
            ],
          ),
        const SizedBox(height: 20),
        StoreGrid(minWidth: 320, children: [
          StoreTermsPanel(store: store),
          StorePaymentPanel(store: store),
          StorePanel(
            title: 'Returns policy',
            icon: Iconsax.refresh_left_square,
            child: Text(
                store.returnsPolicy.isEmpty
                    ? 'Ask the store about returns before you order.'
                    : store.returnsPolicy,
                style: gasBody(context).copyWith(color: GasPalette.ink)),
          ),
          SupplierPanel(store: store),
        ]),
      ]),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(
      {required this.product, required this.onOpen, required this.onAdd});
  final StoreProduct product;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => GPanel(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onOpen,
              borderRadius: BorderRadius.circular(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: StoreNetImage(url: product.imageUrl),
                  ),
                  const SizedBox(height: 8),
                  Text(product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: gasBody(context).copyWith(
                          color: GasPalette.ink, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  StorePrice(
                      price: product.price,
                      compareAt: product.compareAtPrice,
                      size: 14),
                  if (!product.inStock)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Out of stock',
                          style: gasSmall(context)
                              .copyWith(color: GasPalette.critInk)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: ValueKey('add-to-cart-${product.id}'),
              onPressed: onAdd,
              icon: const Icon(Iconsax.add, size: 16),
              label: Text(product.inStock ? 'Add' : 'Sold out'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                foregroundColor: GasPalette.primary,
                side: BorderSide(color: GasPalette.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32)),
              ),
            ),
          ],
        ),
      );
}

/// Delivery and collection details.
class StoreTermsPanel extends StatelessWidget {
  const StoreTermsPanel({super.key, required this.store});
  final ShopStore store;

  @override
  Widget build(BuildContext context) {
    final d = store.delivery;
    final c = store.collection;
    return StorePanel(
      title: 'Delivery and collection',
      icon: Iconsax.truck_fast,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!d.offered && !c.offered)
            Text('This store has not set up delivery or collection yet.',
                style: gasBody(context)),
          if (d.offered) ...[
            Text('Delivery',
                style: gasBody(context).copyWith(
                    color: GasPalette.ink, fontWeight: FontWeight.w700)),
            StoreInfoLine('Fee', d.fee == 0 ? 'Free' : formatRand(d.fee)),
            if (d.freeOver != null)
              StoreInfoLine('Free delivery',
                  'On orders of ${formatRand(d.freeOver)} or more'),
            if (d.time.isNotEmpty) StoreInfoLine('Delivery time', d.time),
            StoreInfoLine(
                'Areas', d.areas.isEmpty ? 'All areas' : d.areas.join(', ')),
          ],
          if (d.offered && c.offered) const SizedBox(height: 10),
          if (c.offered) ...[
            Text('Collection',
                style: gasBody(context).copyWith(
                    color: GasPalette.ink, fontWeight: FontWeight.w700)),
            if (c.address.isNotEmpty) StoreInfoLine('Address', c.address),
            if (c.hours.isNotEmpty) StoreInfoLine('Hours', c.hours),
          ],
        ],
      ),
    );
  }
}

class StorePaymentPanel extends StatelessWidget {
  const StorePaymentPanel({super.key, required this.store});
  final ShopStore store;

  @override
  Widget build(BuildContext context) => StorePanel(
        title: 'Payment',
        icon: Iconsax.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (store.paymentMethods.isEmpty)
              Text('This store is not taking orders right now.',
                  style: gasBody(context)),
            for (final m in store.paymentMethods) ...[
              Text(paymentMethodLabel(m),
                  style: gasBody(context).copyWith(
                      color: GasPalette.ink, fontWeight: FontWeight.w700)),
              if (m == kPaystack)
                Text('Card, EFT and other options through Paystack.',
                    style: gasSmall(context)),
              if (m == kPayLater && store.payLaterInstructions.isNotEmpty)
                Text(store.payLaterInstructions, style: gasSmall(context)),
              const SizedBox(height: 8),
            ],
          ],
        ),
      );
}

class SupplierPanel extends StatelessWidget {
  const SupplierPanel({super.key, required this.store});
  final ShopStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.supplier;
    return StorePanel(
      title: 'Supplier',
      icon: Iconsax.building,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StoreInfoLine(
              'Legal name', s.legalName.isEmpty ? store.name : s.legalName),
          if (s.registrationNumber.isNotEmpty)
            StoreInfoLine('Registration', s.registrationNumber),
          if (s.vatNumber.isNotEmpty) StoreInfoLine('VAT number', s.vatNumber),
          if (s.email.isNotEmpty)
            StoreInfoLine('Email', s.email,
                onTap: () => openStoreLink(context, 'mailto:${s.email}')),
          if (s.phone.isNotEmpty)
            StoreInfoLine('Phone', s.phone,
                onTap: () => openStoreLink(
                    context, 'tel:${s.phone.replaceAll(' ', '')}')),
          if (s.address.isNotEmpty) StoreInfoLine('Address', s.address),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- product

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen(
      {super.key, required this.productId, this.api, this.cart});
  final int productId;
  final StoreApi? api;
  final StoreCart? cart;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final StoreApi _api = widget.api ?? StoreApi();
  late final StoreCart _cart = widget.cart ?? StoreCart.instance;
  Future<StoreProduct>? _future;
  int _quantity = 1;
  int _photo = 0;
  final _pages = PageController();

  @override
  void initState() {
    super.initState();
    _cart.load();
    _reload();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _future = _api.product(widget.productId);
      });

  @override
  Widget build(BuildContext context) => FutureBuilder<StoreProduct>(
        future: _future,
        builder: (context, snap) => StoreScaffold(
          title: snap.data?.name ?? 'Product',
          subtitle: snap.data?.storeName,
          backTo: snap.data == null || snap.data!.storeSlug.isEmpty
              ? '/store'
              : '/store/${snap.data!.storeSlug}',
          actions: [CartButton(cart: _cart)],
          body: StoreFuture<StoreProduct>(
            future: _future,
            onRetry: _reload,
            errorTitle: 'This product could not be loaded',
            loadingLabel: 'Loading product…',
            builder: _body,
          ),
        ),
      );

  Widget _photos(StoreProduct p) {
    if (p.images.isEmpty) {
      return const AspectRatio(
          aspectRatio: 4 / 3, child: StoreNetImage(radius: 14));
    }
    return Column(children: [
      AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: PageView.builder(
            controller: _pages,
            itemCount: p.images.length,
            onPageChanged: (i) => setState(() => _photo = i),
            itemBuilder: (_, i) => Semantics(
              image: true,
              label: 'Photo ${i + 1} of ${p.images.length}',
              child: StoreNetImage(
                  url: p.images[i].url, radius: 0, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
      if (p.images.length > 1) ...[
        const SizedBox(height: 10),
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: p.images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => InkWell(
              onTap: () => _pages.animateToPage(i,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color:
                          i == _photo ? GasPalette.series : GasPalette.border,
                      width: 2),
                ),
                child: StoreNetImage(
                    url: p.images[i].url, width: 52, height: 52, radius: 6),
              ),
            ),
          ),
        ),
      ],
    ]);
  }

  Widget _body(BuildContext context, StoreProduct p) {
    final maxQty = p.stock == null
        ? StoreCart.maxQuantity
        : p.stock!.clamp(0, StoreCart.maxQuantity);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(p.name, style: gasTitle(context).copyWith(fontSize: 20)),
        if (p.storeName.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => context.push('/store/${p.storeSlug}'),
              icon: const Icon(Iconsax.shop, size: 16),
              label: Text('From ${p.storeName}'),
            ),
          ),
        const SizedBox(height: 6),
        StorePrice(price: p.price, compareAt: p.compareAtPrice, size: 22),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          GChip(p.stockLabel,
              tone: p.inStock ? GChipTone.good : GChipTone.crit),
          if (p.category.isNotEmpty) GChip(p.category, tone: GChipTone.neutral),
          if (p.sku.isNotEmpty) GChip('SKU ${p.sku}', tone: GChipTone.neutral),
        ]),
        const SizedBox(height: 16),
        if (p.inStock)
          Row(children: [
            Text('Quantity', style: gasBody(context)),
            const Spacer(),
            QuantityStepper(
              value: _quantity,
              max: maxQty < 1 ? 1 : maxQty,
              onChanged: (v) => setState(() => _quantity = v),
            ),
          ]),
        const SizedBox(height: 12),
        StorePrimaryButton(
          key: const ValueKey('product-add-to-cart'),
          label: p.inStock ? 'Add to cart' : 'Out of stock',
          icon: Iconsax.shopping_cart,
          onPressed: p.inStock
              ? () => addToCartWithPrompt(context,
                  cart: _cart,
                  storeSlug: p.storeSlug,
                  storeName: p.storeName,
                  product: p,
                  quantity: _quantity)
              : null,
        ),
        if (p.description.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('About this product',
              style: gasTitle(context).copyWith(fontSize: 15)),
          const SizedBox(height: 6),
          Text(p.description,
              style: gasBody(context)
                  .copyWith(color: GasPalette.ink, height: 1.5)),
        ],
      ],
    );
    return StoreContent(children: [
      GPanel(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 14 : 20),
        child: LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 700
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _photos(p)),
                  const SizedBox(width: 24),
                  Expanded(child: details),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_photos(p), const SizedBox(height: 16), details]),
        ),
      ),
    ]);
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper(
      {super.key,
      required this.value,
      required this.onChanged,
      this.min = 1,
      this.max = StoreCart.maxQuantity});
  final int value, min, max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          border: Border.all(color: GasPalette.border),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Fewer',
            visualDensity: VisualDensity.compact,
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Iconsax.minus, size: 16),
          ),
          SizedBox(
            width: 28,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: gasBody(context).copyWith(
                    color: GasPalette.ink, fontWeight: FontWeight.w700)),
          ),
          IconButton(
            tooltip: 'More',
            visualDensity: VisualDensity.compact,
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Iconsax.add, size: 16),
          ),
        ]),
      );
}
