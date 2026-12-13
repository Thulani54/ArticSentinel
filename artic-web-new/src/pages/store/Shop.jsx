// Public shop: no sign-in needed. One store per cart; guest checkout.
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, Outlet, useLocation, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import Brand from '../../components/Brand';
import { Spinner } from '../../components/bits';
import { useAuth } from '../../auth';
import { shop } from '../../lib/store/storeApi';
import { addItem, cartCount, cartSubtotal, deliveryFee, emptyCart, loadCart, rememberOrder, rememberedOrders, saveCart, setQuantity } from '../../lib/store/cart';
import { orderDate, rand, STATUS_TONE } from '../../lib/store/format';
import './store.css';

function useCart() {
  const [cart, setCart] = useState(loadCart);
  useEffect(() => { const sync = () => setCart(loadCart()); window.addEventListener('artic-cart', sync); window.addEventListener('storage', sync); return () => { window.removeEventListener('artic-cart', sync); window.removeEventListener('storage', sync); }; }, []);
  const update = useCallback(next => { saveCart(next); setCart(next); }, []);
  return [cart, update];
}

function useLoad(load, deps) {
  const [state, setState] = useState({ data: null, error: null, loading: true });
  const run = useCallback(() => {
    const ctl = new AbortController();
    setState(s => ({ ...s, loading: true, error: null }));
    load(ctl.signal).then(data => setState({ data, error: null, loading: false }), e => { if (e.name !== 'AbortError') setState({ data: null, error: e.message, loading: false }); });
    return () => ctl.abort();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  useEffect(run, [run]);
  return { ...state, retry: run };
}

const Problem = ({ error, retry }) => <div className="shop-problem" role="alert"><p>{error}</p>{retry && <button className="btn" onClick={retry}>Try again</button>}</div>;
const Loading = () => <div className="shop-loading"><Spinner /></div>;
const Img = ({ src, alt, className }) => src ? <img className={className} src={src} alt={alt} loading="lazy" /> : <div className={`${className} shop-noimg`} aria-hidden="true"><svg viewBox="0 0 24 24" width="28" height="28" fill="none" stroke="currentColor" strokeWidth="1.5"><rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="10" r="2"/><path d="m21 17-5-5-8 8"/></svg></div>;

export function ShopLayout() {
  const [cart] = useCart();
  const { auth } = useAuth();
  return <div className="shop">
    <header className="shop-top">
      <Link to="/store" className="shop-brand" aria-label="Artic Sentinel store"><Brand /><span className="shop-brand-tag">Store</span></Link>
      <nav className="shop-nav">
        <Link to="/store/orders">My orders</Link>
        {auth && <Link to="/">Back to dashboard</Link>}
        <Link to="/store/cart" className="shop-cart-link" aria-label={`Cart, ${cartCount(cart)} items`}>Cart{cartCount(cart) > 0 && <span className="shop-badge">{cartCount(cart)}</span>}</Link>
      </nav>
    </header>
    <main className="shop-main"><Outlet /></main>
    <footer className="shop-foot">Each store sells and delivers its own products and handles its own returns. Payments go directly to the store. <Link to="/store">All stores</Link></footer>
  </div>;
}

function ProductCard({ product, storeSlug }) {
  return <Link to={`/store/${storeSlug || product.store?.slug}/p/${product.id}`} className="shop-card">
    <Img className="shop-card-img" src={product.images?.[0]?.url} alt="" />
    <div className="shop-card-body">
      {product.store && <span className="shop-card-store">{product.store.name}</span>}
      <strong>{product.name}</strong>
      <span className="shop-price">{rand(product.price)}{product.compare_at_price && Number(product.compare_at_price) > Number(product.price) && <s>{rand(product.compare_at_price)}</s>}</span>
      {!product.in_stock && <span className="chip crit">Out of stock</span>}
    </div>
  </Link>;
}

export function StoreHome() {
  const [query, setQuery] = useState('');
  const [search, setSearch] = useState('');
  const stores = useLoad(signal => shop.stores(signal), []);
  const results = useLoad(signal => search ? shop.products({ q: search }, signal) : Promise.resolve(null), [search]);
  return <>
    <section className="shop-hero"><h1>Shop from our businesses</h1><p>Buy straight from the businesses on Artic Sentinel. Each store delivers or offers collection, and you pay the store directly.</p>
      <form className="shop-search" onSubmit={e => { e.preventDefault(); setSearch(query.trim()); }} role="search"><label className="sr-only" htmlFor="shop-q">Search products</label><input id="shop-q" type="search" placeholder="Search products or stores" value={query} onChange={e => { setQuery(e.target.value); if (!e.target.value) setSearch(''); }} /><button className="btn primary">Search</button></form>
    </section>
    {search ? <section><h2 className="shop-h2">Results for “{search}”</h2>{results.loading ? <Loading /> : results.error ? <Problem {...results} /> : !results.data?.products.length ? <p className="muted">No products match. Try another word.</p> : <div className="shop-grid">{results.data.products.map(p => <ProductCard key={p.id} product={p} />)}</div>}</section>
      : <section><h2 className="shop-h2">Stores</h2>{stores.loading ? <Loading /> : stores.error ? <Problem {...stores} /> : !stores.data.stores.length ? <p className="muted">No stores are open yet. Check back soon.</p> :
        <div className="shop-stores">{stores.data.stores.map(s => <Link key={s.slug} to={`/store/${s.slug}`} className="shop-store-card"><Img className="shop-logo" src={s.logo_url} alt="" /><div><strong>{s.name}</strong>{s.tagline && <span>{s.tagline}</span>}<small>{s.product_count} {s.product_count === 1 ? 'product' : 'products'} · {[s.delivery.offered && 'Delivery', s.collection.offered && 'Collection'].filter(Boolean).join(' & ')}</small></div></Link>)}</div>}</section>}
  </>;
}

function StoreTerms({ store }) {
  const d = store.delivery, c = store.collection, sup = store.supplier;
  return <aside className="shop-terms">
    <section><h3>Delivery</h3>{d.offered ? <p>{Number(d.fee) ? rand(d.fee) : 'Free'}{d.free_over && Number(d.fee) ? `, free over ${rand(d.free_over)}` : ''}.{d.time && ` ${d.time}.`}{d.areas.length ? ` Delivers to: ${d.areas.join(', ')}.` : ' Delivers in South Africa.'}</p> : <p>This store does not deliver.</p>}
      {c.offered && <p>Collection: {c.address}{c.hours && ` (${c.hours})`}.</p>}</section>
    <section><h3>Payment</h3><p>{store.payment_methods.includes('paystack') && 'Card or Instant EFT with Paystack. '}{store.payment_methods.includes('pay_later') && 'Pay on delivery or collection, or by EFT.'}</p></section>
    <section><h3>Returns</h3><p className="shop-pre">{store.returns_policy}</p></section>
    <section><h3>Sold by</h3><p>{sup.legal_name}{sup.registration_number && `, reg. ${sup.registration_number}`}{sup.vat_number && `, VAT ${sup.vat_number}`}<br />{sup.address}<br />{[sup.email, sup.phone].filter(Boolean).join(' · ')}</p></section>
  </aside>;
}

export function StorePage() {
  const { slug } = useParams();
  const [category, setCategory] = useState('');
  const { data: store, error, loading, retry } = useLoad(signal => shop.store(slug, signal), [slug]);
  if (loading) return <Loading />;
  if (error) return <Problem error={error} retry={retry} />;
  const categories = [...new Set(store.products.map(p => p.category).filter(Boolean))];
  const shown = store.products.filter(p => !category || p.category === category);
  return <>
    <section className="shop-store-head"><Img className="shop-logo lg" src={store.logo_url} alt="" /><div><h1>{store.name}</h1>{store.tagline && <p className="shop-tagline">{store.tagline}</p>}{store.description && <p className="shop-pre muted">{store.description}</p>}</div></section>
    <div className="shop-store-body">
      <section>{categories.length > 1 && <div className="seg shop-cats" role="group" aria-label="Category"><button className={!category ? 'on' : ''} onClick={() => setCategory('')}>All</button>{categories.map(c => <button key={c} className={category === c ? 'on' : ''} onClick={() => setCategory(c)}>{c}</button>)}</div>}
        {!shown.length ? <p className="muted">No products here yet.</p> : <div className="shop-grid">{shown.map(p => <ProductCard key={p.id} product={p} storeSlug={store.slug} />)}</div>}</section>
      <StoreTerms store={store} />
    </div>
  </>;
}

export function ProductPage() {
  const { slug, id } = useParams();
  const navigate = useNavigate();
  const [cart, setCart] = useCart();
  const [qty, setQty] = useState(1), [photo, setPhoto] = useState(0), [notice, setNotice] = useState('');
  const { data, error, loading, retry } = useLoad(signal => Promise.all([shop.product(id, signal), shop.store(slug, signal)]), [id, slug]);
  if (loading) return <Loading />;
  if (error) return <Problem error={error} retry={retry} />;
  const [product, store] = data;
  const add = () => {
    try { setCart(addItem(cart, store, product, qty)); setNotice('Added to your cart.'); }
    catch {
      if (window.confirm(`Your cart has items from ${cart.storeName}. Start a new cart with ${store.name}?`)) { setCart(addItem(emptyCart(), store, product, qty)); setNotice('Added to a new cart.'); }
    }
  };
  return <>
    <Link to={`/store/${slug}`} className="shop-back">← {store.name}</Link>
    <div className="shop-product">
      <div className="shop-gallery"><Img className="shop-photo" src={product.images[photo]?.url} alt={product.name} />{product.images.length > 1 && <div className="shop-thumbs">{product.images.map((im, i) => <button key={im.id} className={i === photo ? 'on' : ''} onClick={() => setPhoto(i)} aria-label={`Photo ${i + 1}`}><img src={im.url} alt="" /></button>)}</div>}</div>
      <div className="shop-product-info">
        {product.category && <span className="eyebrow">{product.category}</span>}
        <h1>{product.name}</h1>
        <p className="shop-price lg">{rand(product.price)}{product.compare_at_price && Number(product.compare_at_price) > Number(product.price) && <s>{rand(product.compare_at_price)}</s>}</p>
        {product.description && <p className="shop-pre">{product.description}</p>}
        {product.sku && <p className="muted small">SKU {product.sku}</p>}
        {product.in_stock ? <div className="shop-buy"><label htmlFor="qty">Quantity</label><input id="qty" type="number" min="1" max={product.stock ?? 99} value={qty} onChange={e => setQty(Math.max(1, Math.min(product.stock ?? 99, Number(e.target.value) || 1)))} /><button className="btn flame" onClick={add}>Add to cart</button></div> : <p className="chip crit">Out of stock</p>}
        {product.stock != null && product.stock > 0 && product.stock <= 5 && <p className="muted small">Only {product.stock} left.</p>}
        {notice && <p className="form-ok" role="status">{notice} <button className="btn sm" onClick={() => navigate('/store/cart')}>View cart</button></p>}
      </div>
    </div>
  </>;
}

export function CartPage() {
  const [cart, setCart] = useCart();
  const navigate = useNavigate();
  if (!cart.items.length) return <div className="shop-empty"><h1>Your cart is empty</h1><Link className="btn primary" to="/store">Browse stores</Link></div>;
  const subtotal = cartSubtotal(cart);
  return <div className="shop-cart">
    <h1>Your cart</h1><p className="muted">From <Link to={`/store/${cart.store}`}>{cart.storeName}</Link></p>
    <ul className="shop-lines">{cart.items.map(x => <li key={x.id}><Img className="shop-line-img" src={x.image} alt="" /><div><strong>{x.name}</strong><span className="muted">{rand(x.price)} each</span></div>
      <div className="shop-qty"><button className="btn sm" aria-label={`One fewer ${x.name}`} onClick={() => setCart(setQuantity(cart, x.id, x.quantity - 1))}>−</button><span aria-live="polite">{x.quantity}</span><button className="btn sm" aria-label={`One more ${x.name}`} disabled={x.quantity >= (x.max ?? 99)} onClick={() => setCart(setQuantity(cart, x.id, x.quantity + 1))}>+</button></div>
      <strong>{rand(Number(x.price) * x.quantity)}</strong><button className="btn sm danger" onClick={() => setCart(setQuantity(cart, x.id, 0))}>Remove</button></li>)}</ul>
    <div className="shop-total"><span>Subtotal</span><strong>{rand(subtotal)}</strong></div>
    <p className="muted small">Delivery is added at checkout. Prices and stock are confirmed when you place the order.</p>
    <div className="shop-actions"><Link className="btn" to={`/store/${cart.store}`}>Keep shopping</Link><button className="btn flame" onClick={() => navigate('/store/checkout')}>Checkout</button></div>
  </div>;
}

const FIELDS = [['customer_name', 'Full name', 'name'], ['customer_email', 'Email', 'email'], ['customer_phone', 'Phone', 'tel']];
const ADDRESS = [['address_line1', 'Street address', 'address-line1', true], ['address_line2', 'Apartment, unit, building (optional)', 'address-line2'], ['suburb', 'Suburb', 'address-level3'], ['city', 'City or town', 'address-level2', true], ['province', 'Province', 'address-level1'], ['postal_code', 'Postal code', 'postal-code', true]];

export function CheckoutPage() {
  const [cart, setCart] = useCart();
  const { token, user } = useAuth() || {};
  const navigate = useNavigate();
  const storeState = useLoad(signal => cart.store ? shop.store(cart.store, signal) : Promise.resolve(null), [cart.store]);
  const [form, setForm] = useState(() => ({ customer_name: [user?.first_name, user?.last_name].filter(Boolean).join(' ') || user?.name || '', customer_email: user?.email || '', customer_phone: user?.phone || '', fulfilment: '', payment_method: '', accept_terms: false }));
  const [busy, setBusy] = useState(false), [problem, setProblem] = useState(null);
  const store = storeState.data;
  useEffect(() => {
    if (!store) return;
    setForm(f => ({ ...f, fulfilment: f.fulfilment || (store.delivery.offered ? 'delivery' : 'collection'), payment_method: f.payment_method || store.payment_methods[0] || '' }));
  }, [store]);
  if (!cart.items.length) return <div className="shop-empty"><h1>Your cart is empty</h1><Link className="btn primary" to="/store">Browse stores</Link></div>;
  if (storeState.loading) return <Loading />;
  if (storeState.error) return <Problem error={storeState.error} retry={storeState.retry} />;
  const subtotal = cartSubtotal(cart);
  const fee = form.fulfilment === 'delivery' ? deliveryFee(store, subtotal) : 0;
  const set = (k, v) => setForm(f => ({ ...f, [k]: v }));
  const fieldError = k => problem?.field === k ? <span className="form-err small" role="alert">{problem.message}</span> : null;
  const submit = async e => {
    e.preventDefault(); setBusy(true); setProblem(null);
    try {
      const res = await shop.checkout({ ...form, store: cart.store, items: cart.items.map(x => ({ product_id: x.id, quantity: x.quantity })) }, token);
      rememberOrder(res.order.reference, res.access_token, store.name);
      setCart(emptyCart());
      if (res.payment_url) { window.location.assign(res.payment_url); return; }
      navigate(`/store/order/${res.order.reference}?t=${encodeURIComponent(res.access_token)}${res.payment_error ? '&payfail=1' : ''}`);
    } catch (err) { setProblem({ message: err.message, field: err.field }); setBusy(false); }
  };
  return <form className="shop-checkout" onSubmit={submit} noValidate>
    <div className="shop-checkout-main">
      <h1>Checkout</h1>
      <fieldset><legend>Your details</legend>{FIELDS.map(([k, label, auto]) => <div key={k}><label htmlFor={k}>{label}</label><input id={k} autoComplete={auto} type={auto === 'email' ? 'email' : auto === 'tel' ? 'tel' : 'text'} value={form[k] || ''} onChange={e => set(k, e.target.value)} required aria-invalid={problem?.field === k} />{fieldError(k)}</div>)}</fieldset>
      <fieldset><legend>Delivery or collection</legend>
        <div className="shop-choice">{store.delivery.offered && <label className={form.fulfilment === 'delivery' ? 'on' : ''}><input type="radio" name="fulfilment" checked={form.fulfilment === 'delivery'} onChange={() => set('fulfilment', 'delivery')} /><span><strong>Delivery</strong><small>{deliveryFee(store, subtotal) ? rand(deliveryFee(store, subtotal)) : 'Free'}{store.delivery.time && ` · ${store.delivery.time}`}</small></span></label>}
          {store.collection.offered && <label className={form.fulfilment === 'collection' ? 'on' : ''}><input type="radio" name="fulfilment" checked={form.fulfilment === 'collection'} onChange={() => set('fulfilment', 'collection')} /><span><strong>Collect</strong><small>Free · {store.collection.address}{store.collection.hours && ` (${store.collection.hours})`}</small></span></label>}</div>
        {fieldError('fulfilment')}
        {form.fulfilment === 'delivery' && <div className="form-grid">{ADDRESS.map(([k, label, auto, req]) => <div key={k} className={k === 'address_line1' || k === 'address_line2' ? 'full' : ''}><label htmlFor={k}>{label}</label><input id={k} autoComplete={auto} value={form[k] || ''} onChange={e => set(k, e.target.value)} required={!!req} aria-invalid={problem?.field === k} />{fieldError(k)}</div>)}
          {store.delivery.areas.length > 0 && <p className="hint full">Delivers to: {store.delivery.areas.join(', ')}.</p>}</div>}
        <label htmlFor="customer_note">Note for the store (optional)</label><textarea id="customer_note" rows="2" value={form.customer_note || ''} onChange={e => set('customer_note', e.target.value)} />
      </fieldset>
      <fieldset><legend>Payment</legend>
        <div className="shop-choice">{store.payment_methods.includes('paystack') && <label className={form.payment_method === 'paystack' ? 'on' : ''}><input type="radio" name="pay" checked={form.payment_method === 'paystack'} onChange={() => set('payment_method', 'paystack')} /><span><strong>Pay now</strong><small>Card or Instant EFT with Paystack. You go to Paystack's secure page, then come back here.</small></span></label>}
          {store.payment_methods.includes('pay_later') && <label className={form.payment_method === 'pay_later' ? 'on' : ''}><input type="radio" name="pay" checked={form.payment_method === 'pay_later'} onChange={() => set('payment_method', 'pay_later')} /><span><strong>Pay on {form.fulfilment === 'collection' ? 'collection' : 'delivery'} or by EFT</strong><small className="shop-pre">{store.pay_later_instructions || 'The store will confirm how to pay.'}</small></span></label>}</div>
        {!store.payment_methods.length && <p className="form-err">This store is not taking orders right now.</p>}
        {fieldError('payment_method')}
      </fieldset>
      <label className="shop-accept"><input type="checkbox" checked={form.accept_terms} onChange={e => set('accept_terms', e.target.checked)} /> I accept {store.name}'s delivery and returns terms (below).</label>
      {fieldError('accept_terms')}
      {problem && !['customer_name', 'customer_email', 'customer_phone', 'fulfilment', 'payment_method', 'accept_terms', ...ADDRESS.map(a => a[0])].includes(problem.field) && <p className="form-err" role="alert">{problem.message}{problem.field === 'items' && <> <Link to="/store/cart">Review your cart</Link></>}</p>}
      <StoreTerms store={store} />
    </div>
    <aside className="shop-summary"><h2>Order summary</h2><ul>{cart.items.map(x => <li key={x.id}><span>{x.quantity} × {x.name}</span><span>{rand(Number(x.price) * x.quantity)}</span></li>)}</ul>
      <div className="shop-sum-row"><span>Subtotal</span><span>{rand(subtotal)}</span></div>
      {form.fulfilment === 'delivery' && <div className="shop-sum-row"><span>Delivery</span><span>{fee ? rand(fee) : 'Free'}</span></div>}
      <div className="shop-sum-row total"><span>Total</span><strong>{rand(subtotal + (fee || 0))}</strong></div>
      <button className="btn flame" disabled={busy || !store.payment_methods.length}>{busy ? 'Placing order…' : form.payment_method === 'paystack' ? 'Place order and pay' : 'Place order'}</button>
      <p className="muted small">You buy from {store.supplier.legal_name}. Artic Sentinel provides the store but is not the seller.</p>
    </aside>
  </form>;
}

const STEPS = { delivery: ['new', 'confirmed', 'packed', 'dispatched', 'delivered'], collection: ['new', 'confirmed', 'packed', 'ready_for_collection', 'collected'] };
const STEP_LABELS = { new: 'Placed', confirmed: 'Confirmed', packed: 'Packed', dispatched: 'Dispatched', delivered: 'Delivered', ready_for_collection: 'Ready', collected: 'Collected' };

export function OrderPage() {
  const { reference } = useParams();
  const [params] = useSearchParams();
  const t = params.get('t');
  const { token } = useAuth() || {};
  const [order, setOrder] = useState(null), [error, setError] = useState(''), [busy, setBusy] = useState(''), [notice, setNotice] = useState(params.get('payfail') ? 'Your order is reserved, but the payment page could not be opened. Try “Pay now” below.' : '');
  const load = useCallback(async () => {
    setError('');
    try {
      const returning = params.get('paid') === '1';
      const o = returning ? await shop.verify(reference, t, params.get('reference') || params.get('trxref'), token) : await shop.order(reference, t, token);
      setOrder(o);
      if (returning) setNotice(o.payment_status === 'paid' ? 'Payment received. Thank you!' : 'We have not received confirmation of your payment yet. If you paid, it can take a minute: use “Check payment” below.');
      if (t) rememberOrder(o.reference, t, o.store.name);
    } catch (e) { setError(e.message); }
  }, [reference, t, token, params]);
  useEffect(() => { load(); }, [load]);
  if (error) return <Problem error={error} retry={load} />;
  if (!order) return <Loading />;
  const steps = STEPS[order.fulfilment];
  const reached = order.status === 'cancelled' || order.status === 'awaiting_payment' ? -1 : steps.indexOf(order.status);
  const act = async (kind) => {
    setBusy(kind); setNotice('');
    try {
      if (kind === 'pay') { const r = await shop.pay(reference, t, token); window.location.assign(r.payment_url); return; }
      const o = await shop.verify(reference, t, null, token); setOrder(o); setNotice(o.payment_status === 'paid' ? 'Payment received. Thank you!' : 'No payment yet. If you have just paid, wait a minute and check again.');
    } catch (e) { setNotice(e.message); }
    setBusy('');
  };
  return <div className="shop-order">
    <p className="eyebrow">Order {order.reference} · {orderDate(order.created_at)}</p>
    <h1>{order.status === 'awaiting_payment' ? 'Waiting for your payment' : order.status === 'cancelled' ? 'Order cancelled' : order.status === 'new' ? 'Thank you, your order is placed' : `Your order is ${order.status_label.toLowerCase()}`}</h1>
    <p className="muted">From <Link to={`/store/${order.store.slug}`}>{order.store.name}</Link>. We email you at each step.</p>
    {notice && <p className="shop-notice" role="status">{notice}</p>}
    {order.can_pay_online && <div className="shop-paybox"><p>Your items are reserved for 2 hours while you pay.</p><button className="btn flame" disabled={!!busy} onClick={() => act('pay')}>{busy === 'pay' ? 'Opening Paystack…' : `Pay ${rand(order.total)} now`}</button><button className="btn" disabled={!!busy} onClick={() => act('check')}>{busy === 'check' ? 'Checking…' : 'Check payment'}</button></div>}
    {reached >= 0 && <ol className="shop-steps" aria-label="Order progress">{steps.map((s, i) => <li key={s} className={i <= reached ? 'done' : ''} aria-current={i === reached ? 'step' : undefined}><span>{STEP_LABELS[s]}</span></li>)}</ol>}
    <div className="shop-order-grid">
      <section className="panel"><h2>Items</h2><ul className="shop-order-items">{order.items.map((x, i) => <li key={i}><span>{x.quantity} × {x.name}</span><span>{rand(x.line_total)}</span></li>)}</ul>
        <div className="shop-sum-row"><span>Subtotal</span><span>{rand(order.subtotal)}</span></div>{order.fulfilment === 'delivery' && <div className="shop-sum-row"><span>Delivery</span><span>{Number(order.delivery_fee) ? rand(order.delivery_fee) : 'Free'}</span></div>}<div className="shop-sum-row total"><span>Total</span><strong>{rand(order.total)}</strong></div>
        <p><span className={`chip ${order.payment_status === 'paid' ? 'good' : 'warn'}`}>{order.payment_status === 'paid' ? 'Paid' : 'Not paid yet'}</span> {order.payment_method === 'pay_later' && order.payment_status !== 'paid' && <span className="muted small">Pay on {order.fulfilment} or by EFT.</span>}</p>
        {order.pay_later_instructions && order.payment_status !== 'paid' && <p className="shop-pre small">{order.pay_later_instructions}</p>}</section>
      <section className="panel"><h2>{order.fulfilment === 'delivery' ? 'Delivery' : 'Collection'}</h2>
        {order.address ? <p>{[order.address.line1, order.address.line2, order.address.suburb, order.address.city, order.address.province, order.address.postal_code].filter(Boolean).join(', ')}</p> : <p>{order.collection?.address}{order.collection?.hours && <><br /><span className="muted">{order.collection.hours}</span></>}</p>}
        {(order.courier || order.tracking_number) && <p>Courier: {order.courier || 'Not specified'}<br />Tracking: {order.tracking_url ? <a href={order.tracking_url} target="_blank" rel="noreferrer">{order.tracking_number || 'Track parcel'}</a> : order.tracking_number}</p>}
        <h3>Updates</h3><ul className="shop-events">{[...order.events].reverse().map((e, i) => <li key={i}><strong>{e.title}</strong><span className="muted small">{orderDate(e.at)}</span>{e.note && <p className="shop-pre small">{e.note}</p>}</li>)}</ul>
        <p className="muted small">Questions? Contact {order.store.name}{order.store.email && <>: <a href={`mailto:${order.store.email}?subject=Order ${order.reference}`}>{order.store.email}</a></>}{order.store.phone && `, ${order.store.phone}`}.</p></section>
    </div>
  </div>;
}

export function MyOrders() {
  const { token } = useAuth() || {};
  const local = useMemo(rememberedOrders, []);
  const mine = useLoad(() => token ? shop.mine(token) : Promise.resolve({ orders: [] }), [token]);
  const all = [...(mine.data?.orders || []).map(o => ({ reference: o.reference, token: o.access_token, storeName: o.store.name, at: o.created_at, total: o.total, status: o.status_label, tone: STATUS_TONE[o.status] })),
    ...local.filter(l => !(mine.data?.orders || []).some(o => o.reference === l.reference))];
  return <div className="shop-cart"><h1>My orders</h1>
    {!token && <p className="muted">Orders placed in this browser are listed here. Every order email has a link to track it.</p>}
    {mine.loading ? <Loading /> : !all.length ? <p className="muted">No orders yet.</p> : <ul className="shop-lines">{all.map(o => <li key={o.reference}><div><strong><Link to={`/store/order/${o.reference}?t=${encodeURIComponent(o.token)}`}>{o.reference}</Link></strong><span className="muted">{o.storeName} · {orderDate(o.at)}</span></div>{o.total && <strong>{rand(o.total)}</strong>}{o.status && <span className={`chip ${o.tone || 'neutral'}`}>{o.status}</span>}</li>)}</ul>}
  </div>;
}

export function ScrollTop() { const { pathname } = useLocation(); useEffect(() => { window.scrollTo(0, 0); }, [pathname]); return null; }
