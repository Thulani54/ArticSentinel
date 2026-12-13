/// Store management: the product list and the product editor.
library;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_empty_state.dart';
import 'store_api.dart';
import 'store_widgets.dart';

const kMaxProductPhotos = 8;

/// Opens the image picker. Returns null when the user cancels.
Future<StoreUpload?> pickStoreImage() async {
  final result = await FilePicker.platform
      .pickFiles(type: FileType.image, allowMultiple: false, withData: true);
  final file = result?.files.firstOrNull;
  if (file == null) return null;
  return StoreUpload(name: file.name, bytes: file.bytes, path: file.path);
}

class ManageProductsTab extends StatefulWidget {
  const ManageProductsTab(
      {super.key, required this.companyId, required this.api, this.onChanged});
  final int companyId;
  final StoreApi api;
  final VoidCallback? onChanged;

  @override
  State<ManageProductsTab> createState() => _ManageProductsTabState();
}

class _ManageProductsTabState extends State<ManageProductsTab>
    with AutomaticKeepAliveClientMixin {
  Future<List<StoreProduct>>? _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() {
        _future = widget.api.manageProducts(widget.companyId);
      });

  Future<void> _edit([StoreProduct? product]) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => ProductEditorScreen(
            companyId: widget.companyId, api: widget.api, product: product)));
    if (changed == true) {
      _reload();
      widget.onChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StoreFuture<List<StoreProduct>>(
      future: _future,
      onRetry: _reload,
      errorTitle: 'Products could not be loaded',
      loadingLabel: 'Loading products…',
      builder: (context, products) {
        final add = StorePrimaryButton(
          key: const ValueKey('add-product'),
          label: 'Add product',
          icon: Iconsax.add,
          onPressed: () => _edit(),
        );
        if (products.isEmpty) {
          return ListView(children: [
            AppEmptyState(
              title: 'No products yet',
              message:
                  'Add the products you sell, with prices and photos. Shoppers see active products once your store is published.',
              icon: Iconsax.box,
              actionLabel: 'Add product',
              onAction: () => _edit(),
            ),
          ]);
        }
        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: StoreContent(children: [
            Row(children: [
              Expanded(
                  child: Text(
                      '${products.length} product${products.length == 1 ? '' : 's'}',
                      style: gasTitle(context))),
              add,
            ]),
            const SizedBox(height: 12),
            for (final p in products) ...[
              InkWell(
                key: ValueKey('manage-product-${p.id}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => _edit(p),
                child: GPanel(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    StoreNetImage(url: p.imageUrl, width: 56, height: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: gasBody(context).copyWith(
                                  color: GasPalette.ink,
                                  fontWeight: FontWeight.w700)),
                          StorePrice(
                              price: p.price,
                              compareAt: p.compareAtPrice,
                              size: 13),
                          const SizedBox(height: 6),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            GChip(p.isActive ? 'Active' : 'Hidden',
                                tone: p.isActive
                                    ? GChipTone.good
                                    : GChipTone.neutral),
                            GChip(
                                p.stock == null
                                    ? 'Stock not tracked'
                                    : p.stockLabel,
                                tone: p.stock != null && p.stock! <= 0
                                    ? GChipTone.crit
                                    : GChipTone.neutral),
                            if (p.images.isEmpty)
                              const GChip('No photos', tone: GChipTone.warn),
                          ]),
                        ],
                      ),
                    ),
                    Icon(Iconsax.edit_2, size: 18, color: GasPalette.ink2),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ]),
        );
      },
    );
  }
}

class ProductEditorScreen extends StatefulWidget {
  const ProductEditorScreen({
    super.key,
    required this.companyId,
    required this.api,
    this.product,
    this.pickImage,
  });
  final int companyId;
  final StoreApi api;
  final StoreProduct? product;

  /// Image picker (tests replace it).
  final Future<StoreUpload?> Function()? pickImage;

  @override
  State<ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<ProductEditorScreen> {
  StoreProduct? _product;
  late final _name = TextEditingController(text: widget.product?.name);
  late final _description =
      TextEditingController(text: widget.product?.description);
  late final _category = TextEditingController(text: widget.product?.category);
  late final _sku = TextEditingController(text: widget.product?.sku);
  late final _price = TextEditingController(
      text: widget.product == null ? '' : amountText(widget.product!.price));
  late final _compare =
      TextEditingController(text: amountText(widget.product?.compareAtPrice));
  late final _stock = TextEditingController(
      text: widget.product?.stock == null ? '' : '${widget.product!.stock}');
  late bool _active = widget.product?.isActive ?? true;

  final Map<String, String> _errors = {};
  String? _generalError;
  bool _saving = false;
  bool _uploading = false;
  int? _deletingImage;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _category,
      _sku,
      _price,
      _compare,
      _stock
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _validate() {
    final e = <String, String>{};
    if (_name.text.trim().isEmpty) e['name'] = 'Give the product a name.';
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (price == null || price <= 0) {
      e['price'] = 'Enter a price in rand, for example 49.99.';
    }
    final compare = _compare.text.trim();
    if (compare.isNotEmpty &&
        double.tryParse(compare.replaceAll(',', '.')) == null) {
      e['compare_at_price'] = 'Enter an amount in rand, or leave it blank.';
    }
    final stock = _stock.text.trim();
    if (stock.isNotEmpty &&
        (int.tryParse(stock) == null || int.parse(stock) < 0)) {
      e['stock'] =
          'Enter a whole number, or leave it blank to not track stock.';
    }
    return e;
  }

  Future<void> _save() async {
    final errors = _validate();
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _generalError = null;
    });
    if (errors.isNotEmpty) return;
    final compare = _compare.text.trim().replaceAll(',', '.');
    final stock = _stock.text.trim();
    final fields = <String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'category': _category.text.trim(),
      'sku': _sku.text.trim(),
      'price': _price.text.trim().replaceAll(',', '.'),
      'compare_at_price': compare.isEmpty ? null : compare,
      'stock': stock.isEmpty ? null : int.parse(stock),
      'is_active': _active,
    };
    setState(() => _saving = true);
    try {
      final saved = _product == null
          ? await widget.api.createProduct(widget.companyId, fields)
          : await widget.api
              .updateProduct(widget.companyId, _product!.id, fields);
      if (!mounted) return;
      final created = _product == null;
      setState(() {
        _product = saved;
        _changed = true;
      });
      showStoreMessage(
          context,
          created
              ? 'Product added. You can add photos now.'
              : 'Product saved.');
    } on StoreApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field != null &&
            const {
              'name',
              'description',
              'category',
              'sku',
              'price',
              'compare_at_price',
              'stock'
            }.contains(e.field)) {
          _errors[e.field!] = e.message;
        } else {
          _generalError = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addPhoto() async {
    final product = _product;
    if (product == null) return;
    StoreUpload? file;
    try {
      file = await (widget.pickImage ?? pickStoreImage)();
    } catch (_) {
      if (mounted) showStoreMessage(context, 'Could not open your photos.');
      return;
    }
    if (file == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final saved = await widget.api
          .uploadProductImage(widget.companyId, product.id, file);
      if (!mounted) return;
      setState(() {
        _product = saved;
        _changed = true;
      });
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deletePhoto(StoreImage image) async {
    final product = _product;
    if (product == null) return;
    final ok = await confirmStoreAction(context,
        title: 'Remove this photo?',
        message: 'Shoppers will no longer see it.',
        confirmLabel: 'Remove photo',
        destructive: true);
    if (!ok || !mounted) return;
    setState(() => _deletingImage = image.id);
    try {
      final saved = await widget.api
          .deleteProductImage(widget.companyId, product.id, image.id);
      if (!mounted) return;
      setState(() {
        _product = saved;
        _changed = true;
      });
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _deletingImage = null);
    }
  }

  Future<void> _delete() async {
    final product = _product;
    if (product == null) return;
    final ok = await confirmStoreAction(context,
        title: 'Delete ${product.name}?',
        message:
            'The product and its photos are removed from your store. Past orders keep their copy of the name and price. '
            'To stop selling it for a while, turn off "Show in store" instead.',
        confirmLabel: 'Delete product',
        destructive: true);
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.api.deleteProduct(widget.companyId, product.id);
      if (!mounted) return;
      showStoreMessage(context, '${product.name} deleted.');
      Navigator.of(context).pop(true);
    } on StoreApiException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showStoreMessage(context, e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(_changed);
        },
        child: StoreScaffold(
          title: _product == null ? 'Add product' : 'Edit product',
          subtitle: _product?.name,
          body: StoreContent(maxWidth: 760, children: [
            StorePanel(
              title: 'Details',
              icon: Iconsax.box,
              child: Column(children: [
                StoreTextField(
                    key: const ValueKey('product-name'),
                    controller: _name,
                    label: 'Name',
                    error: _errors['name']),
                const SizedBox(height: 12),
                StoreTextField(
                    controller: _description,
                    label: 'Description',
                    maxLines: 6,
                    minLines: 3,
                    error: _errors['description']),
                const SizedBox(height: 12),
                StoreFieldRow(children: [
                  StoreTextField(
                      controller: _category,
                      label: 'Category',
                      hint: 'e.g. Spares',
                      error: _errors['category']),
                  StoreTextField(
                      controller: _sku,
                      label: 'SKU (optional)',
                      error: _errors['sku']),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
            StorePanel(
              title: 'Price and stock',
              icon: Iconsax.money,
              child: Column(children: [
                StoreFieldRow(children: [
                  StoreTextField(
                      key: const ValueKey('product-price'),
                      controller: _price,
                      label: 'Price (R)',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      error: _errors['price']),
                  StoreTextField(
                      controller: _compare,
                      label: 'Compare-at price (R, optional)',
                      helper:
                          'Shown struck through when higher than the price.',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      error: _errors['compare_at_price']),
                ]),
                const SizedBox(height: 12),
                StoreTextField(
                    key: const ValueKey('product-stock'),
                    controller: _stock,
                    label: 'Stock',
                    helper: 'Leave blank if you do not track stock.',
                    keyboardType: TextInputType.number,
                    error: _errors['stock']),
                const SizedBox(height: 4),
                SwitchListTile(
                  key: const ValueKey('product-active'),
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: Text('Show in store',
                      style: gasBody(context).copyWith(color: GasPalette.ink)),
                  subtitle: Text(
                      _active
                          ? 'Shoppers can see and buy this product.'
                          : 'Hidden from shoppers.',
                      style: gasSmall(context)),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            _photos(context),
            const SizedBox(height: 16),
            if (_generalError != null) StoreErrorBanner(_generalError!),
            StorePrimaryButton(
              key: const ValueKey('product-save'),
              label: _product == null ? 'Add product' : 'Save product',
              icon: Iconsax.tick_circle,
              busy: _saving,
              onPressed: _save,
            ),
            if (_product != null) ...[
              const SizedBox(height: 12),
              StoreSecondaryButton(
                key: const ValueKey('product-delete'),
                label: 'Delete product',
                icon: Iconsax.trash,
                destructive: true,
                onPressed: _saving ? null : _delete,
              ),
            ],
          ]),
        ),
      );

  Widget _photos(BuildContext context) {
    final product = _product;
    final images = product?.images ?? const <StoreImage>[];
    return StorePanel(
      title: 'Photos',
      icon: Iconsax.gallery,
      subtitle: product == null
          ? 'Save the product first, then add photos.'
          : 'Up to $kMaxProductPhotos photos (JPEG, PNG or WebP, 5 MB each). The first is the main photo.',
      child: product == null
          ? const SizedBox.shrink()
          : Wrap(spacing: 10, runSpacing: 10, children: [
              for (final image in images)
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(children: [
                    Positioned.fill(child: StoreNetImage(url: image.url)),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: _deletingImage == image.id
                          ? const Padding(
                              padding: EdgeInsets.all(8),
                              child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)),
                            )
                          : Material(
                              color: Colors.black54,
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: 'Remove photo',
                                visualDensity: VisualDensity.compact,
                                onPressed: _deletingImage == null
                                    ? () => _deletePhoto(image)
                                    : null,
                                icon: const Icon(Icons.close,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                    ),
                  ]),
                ),
              if (images.length < kMaxProductPhotos)
                SizedBox(
                  width: 96,
                  height: 96,
                  child: OutlinedButton(
                    key: const ValueKey('product-add-photo'),
                    onPressed: _uploading ? null : _addPhoto,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: GasPalette.border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _uploading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Iconsax.gallery_add,
                                color: GasPalette.primary),
                            const SizedBox(height: 4),
                            Text('Add photo',
                                style: gasSmall(context)
                                    .copyWith(color: GasPalette.primary)),
                          ]),
                  ),
                ),
            ]),
    );
  }
}
