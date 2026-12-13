# Company stores (deployed 2026-12-13)

Each company can run one store. Shoppers buy from one store per order, as guests
or signed in. Money goes straight to the company:

- **Paystack**: the company links its bank account as a subaccount of the Artic
  Sentinel Paystack account with a 0% platform share (`bearer: subaccount`), so
  payments settle to the company's bank. Account numbers go to Paystack and are
  not stored (only bank name and last four digits).
- **Pay later**: pay on delivery or collection, or by EFT using the store's own
  instructions. The company marks the order paid.

Server: `~/exvr/store/`, mounted at `api/store/`. `install.py` added the settings
block (`STORE_*`, `PAYSTACK_SECRET_KEY` from the environment) and two Celery beat
jobs: `store.tasks.deliver_pending` (order emails, every 60 s, retries with
backoff) and `store.tasks.expire_unpaid` (every 10 min: Paystack orders unpaid
after 2 hours are checked with Paystack, then cancelled and their stock released).

Until `PAYSTACK_SECRET_KEY` is set in `~/exvr/.env` (and the web and Celery
containers are recreated), stores can only take pay-later orders.

## Tests

```sh
cd backend && DJANGO_SETTINGS_MODULE=store.test_settings python3 -m django test store -v 2
```

In-memory database, local mail, Paystack mocked.

## API

Amounts are strings in rand with two decimals (`"45.00"`). Errors are
`{"error": "...", "field": "..."}` with 400 (validation), 403, 404, 409 (not
allowed in this state) or 502 (Paystack). Authentication is the usual
`Authorization: Token <token>`.

### Public (no login)

| Method | Path | Notes |
| --- | --- | --- |
| GET | `stores/` | Published stores with at least one active product: `{stores: [Store + product_count]}` |
| GET | `stores/<slug>/` | `Store` + `products: [Product]` |
| GET | `products/?q=&store=&category=` | `{products: [Product + store{slug,name}]}` (max 200) |
| GET | `products/<id>/` | `Product + store` |
| POST | `checkout/` | Creates an order. Body below. 201 `{order: Order, access_token, tracking_url, payment_url?, payment_error?}` |
| GET | `orders/<reference>/?t=<access_token>` | `Order`. The buyer, signed in, may omit `t`. |
| POST | `orders/<reference>/pay/?t=` | New Paystack attempt for an unpaid online order: `{payment_url}` |
| POST | `orders/<reference>/verify/?t=` | After returning from Paystack, body `{reference}` (Paystack appends `reference` to the return URL): returns `Order` |
| GET | `orders/mine/` | Signed in: `{orders: [OrderRow + access_token]}` (orders placed while signed in or with the same email) |
| POST | `paystack/webhook/` | Paystack only (signature checked, payment re-verified) |

Checkout body:

```json
{"store": "leon-co", "items": [{"product_id": 12, "quantity": 2}],
 "customer_name": "", "customer_email": "", "customer_phone": "",
 "fulfilment": "delivery | collection",
 "address_line1": "", "address_line2": "", "suburb": "", "city": "", "province": "", "postal_code": "",
 "customer_note": "", "payment_method": "paystack | pay_later", "accept_terms": true}
```

Prices, delivery fee and stock are checked on the server. Delivery needs
`address_line1`, `city`, `postal_code`; if the store lists delivery areas, the
suburb, city or postal code must match one. Rate limit: 20 checkouts per hour
per address. For `paystack`, open `payment_url`; Paystack returns the shopper to
`tracking_url&paid=1&reference=...`, where the page calls `verify`.

**Store**: `slug, name, tagline, description, logo_url, supplier{legal_name,
registration_number, vat_number, email, phone, address}, returns_policy,
delivery{offered, fee, free_over, areas[], time}, collection{offered, address,
hours}, payment_methods[] ("paystack", "pay_later"), pay_later_instructions`.

**Product**: `id, name, description, category, sku, price, compare_at_price,
stock (null = not tracked), in_stock, is_active, sort_order, images[{id, url}]`.

**Order** (public): `reference, status, status_label, created_at, fulfilment,
payment_method, payment_status (unpaid|paid|failed|refunded), can_pay_online,
items[{name, sku, unit_price, quantity, line_total, product_id}], subtotal,
delivery_fee, total, currency, address{line1, line2, suburb, city, province,
postal_code}|null, collection{address, hours}|null, courier, tracking_number,
tracking_url, pay_later_instructions, store{slug, name, email, phone,
returns_policy}, events[{title, status, note, at}]`.

Statuses: `awaiting_payment` (online payment not yet received), `new`,
`confirmed`, `packed`, `dispatched`, `ready_for_collection`, `delivered`,
`collected`, `cancelled`.

### Company store management (signed in, member of the company)

`<company_id>` is the business id (`business_uid`). Another company's id gives 403.

| Method | Path | Notes |
| --- | --- | --- |
| GET | `manage/<id>/summary/` | `{has_store, published, slug, new_orders, open_orders, products}` |
| GET | `manage/<id>/store/` | `{store: StoreManage}` or `{store: null, defaults{name, contact_email, contact_phone, physical_address}}` |
| PATCH | `manage/<id>/store/` | Creates on first save (needs `name`). Any of the store fields below. 200 `{store}` |
| POST/DELETE | `manage/<id>/store/logo/` | multipart `image` (JPEG/PNG/WebP, max 5 MB) |
| GET | `paystack/banks/` | `{banks: [{name, code}]}` (South Africa) |
| POST | `manage/<id>/paystack/` | `{bank_code, account_number}`: links or updates the payout account |
| GET/POST | `manage/<id>/products/` | list / create (`name`, `price` required) |
| GET/PATCH/DELETE | `manage/<id>/products/<pid>/` | |
| POST | `manage/<id>/products/<pid>/images/` | multipart `image`, up to 8 photos |
| DELETE | `manage/<id>/products/<pid>/images/<image_id>/` | |
| GET | `manage/<id>/orders/?status=open|all|<status>&q=&offset=&limit=` | `{orders: [OrderRow], total, counts{<status>: n, open: n}}` |
| GET | `manage/<id>/orders/<reference>/` | `{order: OrderManage}` |
| POST | `manage/<id>/orders/<reference>/status/` | `{status, note?, courier?, tracking_number?, tracking_url?}`; must be one of `next_statuses` (409 otherwise). Emails the shopper. |
| POST | `manage/<id>/orders/<reference>/paid/` | `{note?}`: marks a pay-later order paid. Emails the shopper. |

Store fields (PATCH): `name, slug, tagline, description, is_published,
legal_name, registration_number, vat_number, contact_email, contact_phone,
physical_address, returns_policy, order_email, offers_delivery, delivery_fee,
free_delivery_over (null = never free), delivery_areas (list or comma/newline
text), delivery_time, offers_collection, collection_address, collection_hours,
accepts_paystack, accepts_pay_later, pay_later_instructions`. Publishing needs a
contact email, physical address, returns policy, delivery or collection, and a
payment method. **StoreManage** = Store + those fields + `paystack{available,
linked, bank_name, account_last4}` + `public_url`.

**OrderRow**: `reference, status, status_label, payment_status, payment_method,
fulfilment, customer_name, total, item_count, created_at, store{slug, name}`.

**OrderManage** = Order + `customer{name, email, phone}, customer_note, paid_at,
next_statuses[{status, label}], can_mark_paid`, and events include `by_store`.

Product fields (POST/PATCH): `name, description, category, sku, price,
compare_at_price, stock ("" or null = not tracked), is_active, sort_order`.

## Emails

Queued in `StoreEmail` with the change and sent by Celery (Reply-To set so the
shopper and company can answer each other):

- Shopper: order received (with payment instructions), payment received, and
  each status change (confirmed, packed, dispatched with courier and tracking,
  ready for collection, delivered, collected, cancelled), with the tracking link.
- Company (`order_email`, else `contact_email`, else the company email): new
  order, for pay-later orders at once and for Paystack orders once paid.
