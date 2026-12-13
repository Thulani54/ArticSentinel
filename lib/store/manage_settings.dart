/// Store management: store settings, logo, publishing and Paystack payouts.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';

import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_tone.dart';
import '../widgets/mobile_forms.dart';
import 'manage_products.dart';
import 'store_api.dart';
import 'store_widgets.dart';

class StoreSettingsForm extends StatefulWidget {
  const StoreSettingsForm({
    super.key,
    required this.companyId,
    required this.api,
    this.store,
    this.defaults = const {},
    this.header,
    this.onSaved,
    this.pickImage,
  });

  final int companyId;
  final StoreApi api;

  /// Null until the store's first save.
  final ManagedStore? store;
  final Map<String, String> defaults;
  final Widget? header;
  final void Function(ManagedStore store, {required bool created})? onSaved;
  final Future<StoreUpload?> Function()? pickImage;

  @override
  State<StoreSettingsForm> createState() => _StoreSettingsFormState();
}

class _StoreSettingsFormState extends State<StoreSettingsForm>
    with AutomaticKeepAliveClientMixin {
  ManagedStore? _store;

  final _c = <String, TextEditingController>{};
  TextEditingController _t(String field) =>
      _c.putIfAbsent(field, TextEditingController.new);

  bool _published = false;
  bool _offersDelivery = false;
  bool _offersCollection = false;
  bool _acceptsPayLater = true;
  bool _acceptsPaystack = false;

  final Map<String, String> _errors = {};
  String? _generalError;
  bool _saving = false;
  bool _publishing = false;
  bool _logoBusy = false;
  final Map<String, GlobalKey> _keys = {};
  GlobalKey _key(String field) => _keys.putIfAbsent(field, GlobalKey.new);

  // Paystack linking. The account number is only held while typing.
  Future<List<PaystackBank>>? _banks;
  String? _bankCode;
  final _account = TextEditingController();
  bool _linking = false;
  bool _changingAccount = false;
  String? _bankError, _accountError;

  static const _textFields = [
    'name',
    'slug',
    'tagline',
    'description',
    'legal_name',
    'registration_number',
    'vat_number',
    'contact_email',
    'contact_phone',
    'physical_address',
    'returns_policy',
    'order_email',
    'delivery_fee',
    'free_delivery_over',
    'delivery_areas',
    'delivery_time',
    'collection_address',
    'collection_hours',
    'pay_later_instructions',
  ];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _store = widget.store;
    _fill(widget.store);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _account.dispose();
    super.dispose();
  }

  void _fill(ManagedStore? s) {
    if (s == null) {
      final d = widget.defaults;
      _t('name').text = d['name'] ?? '';
      _t('contact_email').text = d['contact_email'] ?? '';
      _t('contact_phone').text = d['contact_phone'] ?? '';
      _t('physical_address').text = d['physical_address'] ?? '';
      _t('delivery_fee').text = '0.00';
      _acceptsPayLater = true;
      return;
    }
    final values = {
      'name': s.name,
      'slug': s.slug,
      'tagline': s.tagline,
      'description': s.description,
      'legal_name': s.legalName,
      'registration_number': s.registrationNumber,
      'vat_number': s.vatNumber,
      'contact_email': s.contactEmail,
      'contact_phone': s.contactPhone,
      'physical_address': s.physicalAddress,
      'returns_policy': s.returnsPolicy,
      'order_email': s.orderEmail,
      'delivery_fee': amountText(s.deliveryFee ?? 0),
      'free_delivery_over': amountText(s.freeDeliveryOver),
      'delivery_areas': s.deliveryAreas.join(', '),
      'delivery_time': s.deliveryTime,
      'collection_address': s.collectionAddress,
      'collection_hours': s.collectionHours,
      'pay_later_instructions': s.payLaterInstructions,
    };
    for (final e in values.entries) {
      _t(e.key).text = e.value;
    }
    _published = s.isPublished;
    _offersDelivery = s.offersDelivery;
    _offersCollection = s.offersCollection;
    _acceptsPayLater = s.acceptsPayLater;
    _acceptsPaystack = s.acceptsPaystack;
  }

  String _v(String field) => _t(field).text.trim();

  Map<String, dynamic> _fields({required bool publish}) {
    final fee = _v('delivery_fee').replaceAll(',', '.');
    final freeOver = _v('free_delivery_over').replaceAll(',', '.');
    return {
      for (final f in _textFields)
        if (!(f == 'slug' && _v(f).isEmpty) &&
            f != 'delivery_fee' &&
            f != 'free_delivery_over')
          f: _v(f),
      'delivery_fee': fee.isEmpty ? '0' : fee,
      'free_delivery_over': freeOver.isEmpty ? null : freeOver,
      'offers_delivery': _offersDelivery,
      'offers_collection': _offersCollection,
      'accepts_pay_later': _acceptsPayLater,
      'accepts_paystack': _acceptsPaystack,
      'is_published': publish,
    };
  }

  Map<String, String> _validate() {
    final e = <String, String>{};
    if (_v('name').isEmpty) e['name'] = 'Give your store a name.';
    for (final f in ['delivery_fee', 'free_delivery_over']) {
      final v = _v(f).replaceAll(',', '.');
      if (v.isNotEmpty && (double.tryParse(v) == null || double.parse(v) < 0)) {
        e[f] = 'Enter an amount in rand, for example 49.99.';
      }
    }
    for (final f in ['contact_email', 'order_email']) {
      final v = _v(f);
      if (v.isNotEmpty && !v.contains('@')) {
        e[f] = 'Enter a valid email address.';
      }
    }
    return e;
  }

  void _scrollToFirstError() {
    final first = [
      'is_published',
      ..._textFields,
      'offers_delivery',
      'offers_collection',
      'accepts_pay_later',
      'accepts_paystack'
    ].firstWhere(_errors.containsKey, orElse: () => '');
    final target =
        first.isEmpty ? (_generalError != null ? 'general' : null) : first;
    if (target == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[target]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 250), alignment: 0.2);
      }
    });
  }

  /// Saves every field. [publish] sets is_published (the publish switch).
  Future<void> _save({bool? publish}) async {
    final errors = _validate();
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _generalError = null;
    });
    if (errors.isNotEmpty) {
      _scrollToFirstError();
      return;
    }
    final created = _store == null;
    setState(() {
      _saving = true;
      _publishing = publish != null;
    });
    try {
      final saved = await widget.api
          .saveStore(widget.companyId, _fields(publish: publish ?? _published));
      if (!mounted) return;
      setState(() {
        _store = saved;
        _fill(saved);
      });
      showStoreMessage(
          context,
          publish == true
              ? 'Your store is published. Shoppers can now find it.'
              : publish == false
                  ? 'Your store is hidden from shoppers.'
                  : created
                      ? 'Store created.'
                      : 'Store settings saved.');
      widget.onSaved?.call(saved, created: created);
    } on StoreApiException catch (e) {
      if (!mounted) return;
      setState(() {
        final field = e.field;
        if (field != null &&
            (field == 'is_published' ||
                _textFields.contains(field) ||
                field.startsWith('offers_') ||
                field.startsWith('accepts_'))) {
          _errors[field] = e.message;
        } else {
          _generalError = e.message;
        }
      });
      _scrollToFirstError();
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _publishing = false;
        });
      }
    }
  }

  Future<void> _uploadLogo() async {
    StoreUpload? file;
    try {
      file = await (widget.pickImage ?? pickStoreImage)();
    } catch (_) {
      if (mounted) showStoreMessage(context, 'Could not open your photos.');
      return;
    }
    if (file == null || !mounted) return;
    setState(() => _logoBusy = true);
    try {
      final saved = await widget.api.uploadLogo(widget.companyId, file);
      if (mounted) setState(() => _store = saved);
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _logoBusy = false);
    }
  }

  Future<void> _removeLogo() async {
    setState(() => _logoBusy = true);
    try {
      final saved = await widget.api.deleteLogo(widget.companyId);
      if (mounted) setState(() => _store = saved);
    } on StoreApiException catch (e) {
      if (mounted) showStoreMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _logoBusy = false);
    }
  }

  Future<void> _link() async {
    final account = _account.text.replaceAll(RegExp(r'\D'), '');
    setState(() {
      _bankError = _bankCode == null ? 'Choose your bank.' : null;
      _accountError = account.length < 6 || account.length > 20
          ? 'Enter your bank account number.'
          : null;
    });
    if (_bankError != null || _accountError != null) return;
    setState(() => _linking = true);
    try {
      final saved =
          await widget.api.linkPaystack(widget.companyId, _bankCode!, account);
      if (!mounted) return;
      _account.clear();
      setState(() {
        _store = saved;
        _acceptsPaystack = saved.acceptsPaystack;
        _changingAccount = false;
      });
      showStoreMessage(context,
          'Bank account linked. Shoppers can now pay online and the money goes to ${saved.paystack.bankName}.');
      widget.onSaved?.call(saved, created: false);
    } on StoreApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.field == 'bank_code') {
          _bankError = e.message;
        } else if (e.field == 'account_number') {
          _accountError = e.message;
        } else {
          _accountError = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _linking = false);
    }
  }

  Widget _field(String field, String label,
          {String? hint,
          String? helper,
          int maxLines = 1,
          int? minLines,
          TextInputType? keyboard}) =>
      StoreTextField(
        key: _key(field),
        controller: _t(field),
        label: label,
        hint: hint,
        helper: helper,
        maxLines: maxLines,
        minLines: minLines,
        keyboardType: keyboard,
        error: _errors[field],
        onChanged: (_) {
          if (_errors.containsKey(field)) setState(() => _errors.remove(field));
        },
      );

  Widget _switch(
          String field, String title, bool value, ValueChanged<bool> onChanged,
          {String? subtitle}) =>
      Column(
        key: _key(field),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: ValueKey('switch-$field'),
            contentPadding: EdgeInsets.zero,
            value: value,
            onChanged: (v) {
              setState(() => _errors.remove(field));
              onChanged(v);
            },
            title: Text(title,
                style: gasBody(context).copyWith(
                    color: GasPalette.ink, fontWeight: FontWeight.w600)),
            subtitle: subtitle == null
                ? null
                : Text(subtitle, style: gasSmall(context)),
          ),
          StoreFieldError(_errors[field]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final store = _store;
    const gap = SizedBox(height: 12);
    const section = SizedBox(height: 16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StoreContent(maxWidth: 820, children: [
            if (widget.header != null) ...[widget.header!, section],
            if (store != null) ...[
              _publishPanel(context, store),
              section,
            ],
            StorePanel(
              title: 'Basics',
              icon: Iconsax.shop,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (store != null) ...[_logo(context, store), gap],
                  _field('name', 'Store name'),
                  gap,
                  _field('slug', 'Store web address',
                      hint: 'leon-co',
                      helper: store == null
                          ? 'Letters, numbers and dashes. Leave blank to use the store name.'
                          : store.publicUrl.isEmpty
                              ? 'Letters, numbers and dashes.'
                              : store.publicUrl),
                  gap,
                  _field('tagline', 'Tagline',
                      hint: 'One line about what you sell'),
                  gap,
                  _field('description', 'Description',
                      maxLines: 6, minLines: 3),
                ],
              ),
            ),
            section,
            StorePanel(
              title: 'Supplier details',
              icon: Iconsax.building,
              subtitle: 'Shown to shoppers on your store page and on orders.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field('legal_name', 'Legal name',
                      helper: 'Leave blank to use the store name.'),
                  gap,
                  StoreFieldRow(children: [
                    _field('registration_number', 'Registration number'),
                    _field('vat_number', 'VAT number'),
                  ]),
                  gap,
                  StoreFieldRow(children: [
                    _field('contact_email', 'Contact email',
                        keyboard: TextInputType.emailAddress),
                    _field('contact_phone', 'Contact phone',
                        keyboard: TextInputType.phone),
                  ]),
                  gap,
                  _field('physical_address', 'Physical address',
                      maxLines: 3, minLines: 2),
                  gap,
                  _field('order_email', 'Send new orders to (optional)',
                      keyboard: TextInputType.emailAddress,
                      helper: 'Leave blank to use the contact email.'),
                  gap,
                  _field('returns_policy', 'Returns policy',
                      maxLines: 6,
                      minLines: 3,
                      helper:
                          'Shoppers accept this at checkout. Required to publish.'),
                ],
              ),
            ),
            section,
            StorePanel(
              title: 'Delivery',
              icon: Iconsax.truck_fast,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _switch('offers_delivery', 'Offer delivery', _offersDelivery,
                      (v) => setState(() => _offersDelivery = v)),
                  if (_offersDelivery) ...[
                    gap,
                    StoreFieldRow(children: [
                      _field('delivery_fee', 'Delivery fee (R)',
                          keyboard: const TextInputType.numberWithOptions(
                              decimal: true)),
                      _field('free_delivery_over', 'Free delivery over (R)',
                          helper: 'Leave blank if delivery is never free.',
                          keyboard: const TextInputType.numberWithOptions(
                              decimal: true)),
                    ]),
                    gap,
                    _field('delivery_areas', 'Delivery areas',
                        hint: 'Sandton, Randburg, 2196',
                        helper:
                            'Suburbs, cities or postal codes, separated by commas. Leave blank to deliver everywhere.',
                        maxLines: 3,
                        minLines: 1),
                    gap,
                    _field('delivery_time', 'Delivery time',
                        hint: '2 to 4 working days'),
                  ],
                ],
              ),
            ),
            section,
            StorePanel(
              title: 'Collection',
              icon: Iconsax.building_4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _switch(
                      'offers_collection',
                      'Let shoppers collect',
                      _offersCollection,
                      (v) => setState(() => _offersCollection = v)),
                  if (_offersCollection) ...[
                    gap,
                    _field('collection_address', 'Collection address',
                        helper: 'Leave blank to use the physical address.',
                        maxLines: 3,
                        minLines: 2),
                    gap,
                    _field('collection_hours', 'Collection hours',
                        hint: 'Mon to Fri, 08:00 to 16:30'),
                  ],
                ],
              ),
            ),
            section,
            StorePanel(
              title: 'Payment',
              icon: Iconsax.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _switch(
                      'accepts_pay_later',
                      'Pay on delivery/collection or EFT',
                      _acceptsPayLater,
                      (v) => setState(() => _acceptsPayLater = v),
                      subtitle:
                          'You mark these orders paid when the money arrives.'),
                  if (_acceptsPayLater) ...[
                    gap,
                    _field('pay_later_instructions', 'Payment instructions',
                        helper:
                            'Shown at checkout and in the order email: your banking details for EFT, or cash/card on delivery.',
                        maxLines: 5,
                        minLines: 2),
                  ],
                  if (store != null) ...[
                    const SizedBox(height: 16),
                    Divider(color: GasPalette.border, height: 1),
                    const SizedBox(height: 16),
                    _paystack(context, store),
                  ],
                ],
              ),
            ),
            section,
            if (_generalError != null)
              KeyedSubtree(
                  key: _key('general'),
                  child: StoreErrorBanner(_generalError!)),
          ]),
        ),
        Container(
          decoration: BoxDecoration(
            color: Tone.bg(Colors.white),
            border: Border(top: BorderSide(color: GasPalette.border)),
          ),
          padding: EdgeInsets.fromLTRB(
              16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: StorePrimaryButton(
                key: const ValueKey('store-settings-save'),
                label: store == null ? 'Create store' : 'Save settings',
                icon: Iconsax.tick_circle,
                busy: _saving && !_publishing,
                onPressed: _saving ? null : () => _save(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _publishPanel(BuildContext context, ManagedStore store) =>
      KeyedSubtree(
        key: _key('is_published'),
        child: StoreInkPanel(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: SwitchListTile(
                    key: const ValueKey('store-publish'),
                    contentPadding: EdgeInsets.zero,
                    value: _published,
                    onChanged: _saving ? null : (v) => _save(publish: v),
                    title: Text('Published',
                        style: gasTitle(context).copyWith(fontSize: 15)),
                    subtitle: Text(
                        _published
                            ? 'Shoppers can find your store and order.'
                            : 'Only you can see your store. Publishing also saves your other changes.',
                        style: gasSmall(context)),
                  ),
                ),
                if (_publishing)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
              ]),
              if (_errors['is_published'] != null)
                StoreErrorBanner(_errors['is_published']!),
              Text(
                  'To publish you need a contact email, a physical address, a returns policy, delivery or collection, and a payment method.',
                  style: gasSmall(context)),
            ],
          ),
        ),
      );

  Widget _logo(BuildContext context, ManagedStore store) => Row(children: [
        StoreNetImage(
            url: store.logoUrl, width: 64, height: 64, icon: Iconsax.shop),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            StoreSecondaryButton(
              key: const ValueKey('store-logo-upload'),
              label: store.logoUrl == null ? 'Upload logo' : 'Change logo',
              icon: Iconsax.gallery_add,
              busy: _logoBusy,
              onPressed: _uploadLogo,
            ),
            if (store.logoUrl != null)
              TextButton(
                  onPressed: _logoBusy ? null : _removeLogo,
                  child: const Text('Remove')),
          ]),
        ),
      ]);

  Widget _paystack(BuildContext context, ManagedStore store) {
    final p = store.paystack;
    final title = Row(children: [
      Icon(Iconsax.card_tick, size: 18, color: GasPalette.primary),
      const SizedBox(width: 8),
      Expanded(
          child: Text('Pay now with Paystack',
              style: gasBody(context).copyWith(
                  color: GasPalette.ink, fontWeight: FontWeight.w700))),
      if (p.linked) const GChip('Linked', tone: GChipTone.good, dot: true),
    ]);
    if (!p.available) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const SizedBox(height: 8),
          const StoreNote(
              'Online payment is being set up. Pay-later orders still work in the meantime.'),
        ],
      );
    }
    final showForm = !p.linked || _changingAccount;
    _banks ??= showForm ? widget.api.banks() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        const SizedBox(height: 6),
        Text(
            'Shoppers pay by card or instant EFT and Paystack pays the money straight into your bank account.',
            style: gasSmall(context)),
        if (p.linked) ...[
          const SizedBox(height: 10),
          StoreInfoLine('Paid into',
              '${p.bankName.isEmpty ? 'Your bank' : p.bankName} ····${p.accountLast4}'),
          _switch('accepts_paystack', 'Take online payments', _acceptsPaystack,
              (v) => setState(() => _acceptsPaystack = v),
              subtitle: 'Save settings to apply.'),
          if (!_changingAccount)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() {
                  _changingAccount = true;
                  _banks ??= widget.api.banks();
                }),
                child: const Text('Change bank account'),
              ),
            ),
        ],
        if (showForm) ...[
          const SizedBox(height: 12),
          FutureBuilder<List<PaystackBank>>(
            future: _banks,
            builder: (context, snap) {
              if (snap.hasError) {
                return Row(children: [
                  Expanded(
                      child: Text(
                          'Banks could not be loaded: ${storeErrorText(snap.error!)}',
                          style: gasSmall(context))),
                  TextButton(
                      onPressed: () => setState(() {
                            _banks = widget.api.banks();
                          }),
                      child: const Text('Try again')),
                ]);
              }
              if (!snap.hasData) {
                return const StoreLoading(label: 'Loading banks…');
              }
              final banks = snap.data!;
              return DropdownButtonFormField<String>(
                key: const ValueKey('paystack-bank'),
                initialValue:
                    banks.any((b) => b.code == _bankCode) ? _bankCode : null,
                isExpanded: true,
                items: [
                  for (final b in banks)
                    DropdownMenuItem(value: b.code, child: Text(b.name)),
                ],
                onChanged: (v) => setState(() {
                  _bankCode = v;
                  _bankError = null;
                }),
                decoration: mobileInputDecoration(
                  context,
                  InputDecoration(
                    labelText: 'Bank',
                    errorText: _bankError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('paystack-account'),
            controller: _account,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) {
              if (_accountError != null) setState(() => _accountError = null);
            },
            decoration: mobileInputDecoration(
              context,
              InputDecoration(
                labelText: 'Account number',
                helperText:
                    'Sent to Paystack to set up your payouts. Artic Sentinel does not store it.',
                helperMaxLines: 3,
                errorText: _accountError,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            StorePrimaryButton(
              key: const ValueKey('paystack-link'),
              label: p.linked ? 'Update bank account' : 'Link bank account',
              icon: Iconsax.link,
              busy: _linking,
              onPressed: _link,
            ),
            if (_changingAccount)
              TextButton(
                  onPressed: () => setState(() {
                        _changingAccount = false;
                        _account.clear();
                      }),
                  child: const Text('Cancel')),
          ]),
        ],
      ],
    );
  }
}
