/// Shared look for the shop and store management screens, built on the
/// gas-module tokens (GPanel, gasTitle, ...) so they match the rest of the app.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../gasmon/gas_theme.dart';
import '../gasmon/gas_widgets.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_tone.dart';
import '../widgets/mobile_forms.dart';
import 'store_api.dart';
import 'store_cart.dart';

/// Page frame: a slim header (back, title, actions) over the page colour.
class StoreScaffold extends StatelessWidget {
  const StoreScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
    this.backTo,
    this.bottomBar,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;

  /// Where "back" goes when there is nothing to pop (a deep link).
  final String? backTo;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    final canPop = Navigator.of(context).canPop();
    VoidCallback? back;
    if (canPop) {
      back = () => Navigator.of(context).maybePop();
    } else if (backTo != null && router != null) {
      back = () => router.go(backTo!);
    }
    final phone = isPhoneLayout(context);
    return Scaffold(
      backgroundColor: GasPalette.page,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Tone.bg(Colors.white),
            child: Container(
              decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: GasPalette.border))),
              padding: EdgeInsets.fromLTRB(
                  back == null ? (phone ? 16 : 24) : 4, 8, phone ? 8 : 16, 8),
              child: Row(children: [
                if (back != null)
                  IconButton(
                      tooltip: 'Back',
                      onPressed: back,
                      icon: Icon(Iconsax.arrow_left, color: GasPalette.ink)),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: gasTitle(context).copyWith(fontSize: 18)),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: gasSmall(context)),
                  ],
                )),
                ...actions,
              ]),
            ),
          ),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}

/// Centered, width-limited page content with phone/tablet padding.
class StoreContent extends StatelessWidget {
  const StoreContent(
      {super.key,
      required this.children,
      this.maxWidth = 1040,
      this.controller});
  final List<Widget> children;
  final double maxWidth;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final pad = isPhoneLayout(context) ? 16.0 : 24.0;
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

class StoreLoading extends StatelessWidget {
  const StoreLoading({super.key, this.label = 'Loading…'});
  final String label;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(height: 14),
            Text(label, style: gasBody(context)),
          ]),
        ),
      );
}

class StoreError extends StatelessWidget {
  const StoreError(
      {super.key,
      required this.error,
      required this.onRetry,
      this.title = 'Could not load this page',
      this.compact = false});
  final Object error;
  final VoidCallback onRetry;
  final String title;
  final bool compact;

  @override
  Widget build(BuildContext context) => AppEmptyState(
        kind: AppEmptyStateKind.offline,
        title: title,
        message: storeErrorText(error),
        actionLabel: 'Try again',
        onAction: onRetry,
        compact: compact,
      );
}

String storeErrorText(Object error) => error is StoreApiException
    ? error.message
    : 'Something went wrong. Try again.';

/// FutureBuilder with the shop's loading and error-with-retry states.
class StoreFuture<T> extends StatelessWidget {
  const StoreFuture({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
    this.errorTitle = 'Could not load this page',
    this.loadingLabel = 'Loading…',
  });
  final Future<T>? future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;
  final String errorTitle, loadingLabel;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (context, snap) {
          if (snap.hasError) {
            return StoreError(
                error: snap.error!, onRetry: onRetry, title: errorTitle);
          }
          if (snap.connectionState != ConnectionState.done || !snap.hasData) {
            return StoreLoading(label: loadingLabel);
          }
          return builder(context, snap.data as T);
        },
      );
}

/// GPanel that list tiles, switches and ink splashes can draw on.
class StoreInkPanel extends StatelessWidget {
  const StoreInkPanel(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => GPanel(
        padding: padding,
        child: Material(type: MaterialType.transparency, child: child),
      );
}

/// Section panel: title, optional trailing, body.
class StorePanel extends StatelessWidget {
  const StorePanel(
      {super.key,
      required this.title,
      required this.child,
      this.trailing,
      this.subtitle,
      this.icon});
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => StoreInkPanel(
        padding: EdgeInsets.all(isPhoneLayout(context) ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: GasPalette.primary),
                const SizedBox(width: 8),
              ],
              Expanded(
                  child: Text(title,
                      style: gasTitle(context).copyWith(fontSize: 15))),
              if (trailing != null) trailing!,
            ]),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: gasSmall(context)),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}

/// "Label    value" line used in details panels.
class StoreInfoLine extends StatelessWidget {
  const StoreInfoLine(this.label, this.value,
      {super.key, this.onTap, this.bold = false});
  final String label, value;
  final VoidCallback? onTap;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final valueStyle = gasBody(context).copyWith(
        color: onTap != null ? GasPalette.series : GasPalette.ink,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        decoration: onTap != null ? TextDecoration.underline : null);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: isPhoneLayout(context) ? 110 : 150,
              child: Text(label, style: gasSmall(context))),
          Expanded(child: Text(value, style: valueStyle)),
        ],
      ),
    );
    return onTap == null
        ? row
        : InkWell(
            onTap: onTap, borderRadius: BorderRadius.circular(6), child: row);
  }
}

/// Amount line for totals.
class StoreTotalLine extends StatelessWidget {
  const StoreTotalLine(this.label, this.amount,
      {super.key, this.strong = false, this.note});
  final String label;
  final double? amount;
  final bool strong;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? gasTitle(context)
        : gasBody(context).copyWith(color: GasPalette.ink);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(label, style: style)),
        Text(note ?? formatRand(amount), style: style),
      ]),
    );
  }
}

/// Price with an optional struck-through compare-at price.
class StorePrice extends StatelessWidget {
  const StorePrice(
      {super.key, required this.price, this.compareAt, this.size = 15});
  final double price;
  final double? compareAt;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(formatRand(price),
              style: gasData(context, size: size, color: GasPalette.ink)),
          if (compareAt != null && compareAt! > price)
            Text(formatRand(compareAt),
                style: gasSmall(context).copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: GasPalette.muted)),
        ],
      );
}

GChipTone statusTone(String status) => switch (status) {
      'awaiting_payment' => GChipTone.warn,
      'new' => GChipTone.demo,
      'delivered' || 'collected' => GChipTone.good,
      'cancelled' => GChipTone.crit,
      _ => GChipTone.neutral,
    };

GChipTone paymentTone(String paymentStatus) => switch (paymentStatus) {
      'paid' => GChipTone.good,
      'failed' => GChipTone.crit,
      'refunded' => GChipTone.neutral,
      _ => GChipTone.warn,
    };

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip(this.status, {super.key, this.label});
  final String status;
  final String? label;

  @override
  Widget build(BuildContext context) =>
      GChip(label == null || label!.isEmpty ? statusLabel(status) : label!,
          tone: statusTone(status), dot: true);
}

class PaymentStatusChip extends StatelessWidget {
  const PaymentStatusChip(this.paymentStatus, {super.key});
  final String paymentStatus;

  @override
  Widget build(BuildContext context) => GChip(paymentStatusLabel(paymentStatus),
      tone: paymentTone(paymentStatus));
}

/// Network image with a quiet placeholder when absent or broken.
class StoreNetImage extends StatelessWidget {
  const StoreNetImage(
      {super.key,
      this.url,
      this.width,
      this.height,
      this.radius = 10,
      this.fit = BoxFit.cover,
      this.icon = Iconsax.box});
  final String? url;
  final double? width, height;
  final double radius;
  final BoxFit fit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: GasPalette.panelAlt,
      alignment: Alignment.center,
      child: Icon(icon, color: GasPalette.muted, size: 22),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null || url!.isEmpty
          ? placeholder
          : Image.network(
              url!,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => placeholder,
              frameBuilder: (_, child, frame, sync) =>
                  sync || frame != null ? child : placeholder,
            ),
    );
  }
}

/// Error strip (server message, wrong state).
class StoreErrorBanner extends StatelessWidget {
  const StoreErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: GBanner(lead: message, critical: true),
      );
}

/// Muted information strip.
class StoreNote extends StatelessWidget {
  const StoreNote(this.text, {super.key, this.icon = Iconsax.info_circle});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: GasPalette.panelAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: GasPalette.border),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 16, color: GasPalette.ink2),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: gasBody(context))),
        ]),
      );
}

/// Inline field-level error for groups that are not text fields.
class StoreFieldError extends StatelessWidget {
  const StoreFieldError(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => message == null || message!.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(message!,
              style: gasSmall(context).copyWith(color: GasPalette.critInk)),
        );
}

/// Selectable option card (fulfilment, payment method).
class StoreChoiceTile extends StatelessWidget {
  const StoreChoiceTile({
    super.key,
    required this.selected,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.child,
  });
  final bool selected;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected ? GasPalette.seriesSoft : GasPalette.panel,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: selected ? GasPalette.series : GasPalette.border,
                    width: selected ? 1.5 : 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected ? GasPalette.series : GasPalette.ink2),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        if (icon != null) ...[
                          Icon(icon, size: 16, color: GasPalette.ink),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                            child: Text(title,
                                style: gasBody(context).copyWith(
                                    color: GasPalette.ink,
                                    fontWeight: FontWeight.w700))),
                      ]),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(subtitle!, style: gasSmall(context)),
                      ],
                      if (child != null) ...[
                        const SizedBox(height: 8),
                        child!,
                      ],
                    ],
                  )),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Cart icon with item-count badge; opens /store/cart.
class CartButton extends StatelessWidget {
  const CartButton({super.key, required this.cart});
  final StoreCart cart;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          final n = cart.itemCount;
          return IconButton(
            key: const ValueKey('store-cart-button'),
            tooltip: n == 0 ? 'Cart' : 'Cart, $n items',
            onPressed: () => context.push('/store/cart'),
            icon: Badge(
              isLabelVisible: n > 0,
              label: Text('$n'),
              child: Icon(Iconsax.shopping_cart, color: GasPalette.ink),
            ),
          );
        },
      );
}

/// Text field with the app's phone styling and an optional server error.
class StoreTextField extends StatelessWidget {
  const StoreTextField({
    super.key,
    required this.controller,
    required this.label,
    this.error,
    this.hint,
    this.helper,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.textInputAction,
    this.enabled = true,
    this.obscure = false,
    this.autofillHints,
  });
  final TextEditingController controller;
  final String label;
  final String? error, hint, helper;
  final TextInputType? keyboardType;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final bool enabled, obscure;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        obscureText: obscure,
        keyboardType:
            keyboardType ?? (maxLines != 1 ? TextInputType.multiline : null),
        maxLines: maxLines,
        minLines: minLines,
        onChanged: onChanged,
        autofillHints: autofillHints,
        textInputAction: textInputAction ??
            (maxLines != 1 ? TextInputAction.newline : TextInputAction.next),
        decoration: mobileInputDecoration(
          context,
          InputDecoration(
            labelText: label,
            hintText: hint,
            helperText: helper,
            helperMaxLines: 3,
            errorText: error,
            errorMaxLines: 3,
            alignLabelWithHint: maxLines != 1,
            border: const OutlineInputBorder(),
          ),
        ),
      );
}

/// Two fields side by side on tablets, stacked on phones.
class StoreFieldRow extends StatelessWidget {
  const StoreFieldRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            children[i],
          ]
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: children[i]),
        ]
      ],
    );
  }
}

final _dateFormat = DateFormat('d MMM yyyy, HH:mm');
String formatStoreDate(DateTime? t) => t == null ? '' : _dateFormat.format(t);

/// Opens a link in the browser or the right app; reports failure.
Future<bool> openStoreLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url.trim());
  var ok = false;
  if (uri != null) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Could not open $url')));
  }
  return ok;
}

void showStoreMessage(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}

/// Confirmation dialog in the app's mobile style.
Future<bool> confirmStoreAction(BuildContext context,
    {required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool destructive = false}) async {
  final ok = await showMobileDialog<bool>(
    context: context,
    builder: (dialogContext) => MobileAlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel)),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: GasPalette.crit)
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Responsive grid: as many columns of at least [minWidth] as fit.
class StoreGrid extends StatelessWidget {
  const StoreGrid(
      {super.key, required this.children, this.minWidth = 260, this.gap = 12});
  final List<Widget> children;
  final double minWidth, gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols =
            ((c.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, 6);
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final t in children) SizedBox(width: w, child: t)],
        );
      });
}

/// Primary button in the app's rounded style.
class StorePrimaryButton extends StatelessWidget {
  const StorePrimaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.icon,
      this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: GasPalette.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(120, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ]),
      );
}

class StoreSecondaryButton extends StatelessWidget {
  const StoreSecondaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.icon,
      this.busy = false,
      this.destructive = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy, destructive;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor:
              destructive ? GasPalette.critInk : GasPalette.primary,
          minimumSize: const Size(120, 48),
          side: BorderSide(
              color: destructive ? GasPalette.critLine : GasPalette.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ]),
      );
}

/// Vertical status timeline from order events.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline(
      {super.key, required this.events, this.showByStore = false});
  final List<OrderEvent> events;
  final bool showByStore;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Text('No updates yet.', style: gasBody(context));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 22,
                  child: Column(children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: i == events.length - 1
                            ? GasPalette.series
                            : GasPalette.panel,
                        shape: BoxShape.circle,
                        border: Border.all(color: GasPalette.series, width: 2),
                      ),
                    ),
                    if (i < events.length - 1)
                      Expanded(
                          child: Container(width: 2, color: GasPalette.border)),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(events[i].title,
                            style: gasBody(context).copyWith(
                                color: GasPalette.ink,
                                fontWeight: FontWeight.w700)),
                        if (events[i].at != null)
                          Text(
                              formatStoreDate(events[i].at) +
                                  (showByStore && events[i].byStore
                                      ? ' · by the store'
                                      : ''),
                              style: gasSmall(context)),
                        if (events[i].note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(events[i].note, style: gasBody(context)),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Order lines and totals.
class OrderItemsList extends StatelessWidget {
  const OrderItemsList({super.key, required this.order});
  final StoreOrder order;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name,
                            style: gasBody(context).copyWith(
                                color: GasPalette.ink,
                                fontWeight: FontWeight.w600)),
                        Text(
                            '${item.quantity} × ${formatRand(item.unitPrice)}'
                            '${item.sku.isEmpty ? '' : ' · SKU ${item.sku}'}',
                            style: gasSmall(context)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatRand(item.lineTotal),
                      style: gasBody(context).copyWith(
                          color: GasPalette.ink, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          Divider(color: GasPalette.border, height: 20),
          StoreTotalLine('Subtotal', order.subtotal),
          if (order.isDelivery)
            StoreTotalLine('Delivery', order.deliveryFee,
                note: order.deliveryFee == 0 ? 'Free' : null),
          StoreTotalLine('Total', order.total, strong: true),
        ],
      );
}
