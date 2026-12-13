// The company's own store: orders, products and settings (signed in).
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, NavLink, useNavigate, useParams } from 'react-router-dom';
import { Empty, Panel, Spinner } from '../../components/bits';
import Modal from '../../components/Modal';
import { useAuth } from '../../auth';
import { manage } from '../../lib/store/storeApi';
import { orderDate, rand, STATUS_TONE } from '../../lib/store/format';
import './store.css';

function useManage() {
  const { token, business } = useAuth();
  return useMemo(() => manage(business?.business_uid, token), [business?.business_uid, token]);
}

function Tabs({ summary }) {
  return <nav className="store-tabs" aria-label="Store sections">
    <NavLink to="/store-admin" end>Orders{summary?.new_orders > 0 && <span className="shop-badge">{summary.new_orders}</span>}</NavLink>
    <NavLink to="/store-admin/products">Products</NavLink>
    <NavLink to="/store-admin/settings">Store settings</NavLink>
  </nav>;
}

function Shell({ children, summary, actions }) {
  return <div className="store-admin">
    <div className="page-head"><div><h1 className="page-title">Store</h1><p className="page-sub">Sell your products online. Customers pay you directly, and you deliver or let them collect.</p></div>
      <div className="heading-actions">{summary?.has_store && (summary.published ? <a className="btn" href={`/store/${summary.slug}`} target="_blank" rel="noreferrer">View public store</a> : <span className="chip warn">Not published</span>)}{actions}</div></div>
    <Tabs summary={summary} />{children}
  </div>;
}

function useSummary() {
  const api = useManage();
  const [summary, setSummary] = useState(null);
  const refresh = useCallback(() => api.summary().then(setSummary).catch(() => setSummary(null)), [api]);
  useEffect(() => { refresh(); }, [refresh]);
  return [summary, refresh];
}

const FILTERS = [['open', 'Open'], ['awaiting_payment', 'Awaiting payment'], ['new', 'New'], ['dispatched', 'Dispatched'], ['ready_for_collection', 'Ready for collection'], ['delivered', 'Delivered'], ['collected', 'Collected'], ['cancelled', 'Cancelled'], ['all', 'All']];

export function StoreOrders() {
  const api = useManage();
  const [summary] = useSummary();
  const [filter, setFilter] = useState('open'), [q, setQ] = useState(''), [search, setSearch] = useState('');
  const [data, setData] = useState(null), [error, setError] = useState('');
  const load = useCallback(() => { setError(''); setData(null); api.orders({ status: filter, q: search }).then(setData, e => setError(e.message)); }, [api, filter, search]);
  useEffect(() => { load(); }, [load]);
  if (summary && !summary.has_store) return <Shell summary={summary}><NoStore /></Shell>;
  return <Shell summary={summary}>
    <div className="store-toolbar"><div className="seg store-filters" role="group" aria-label="Order status">{FILTERS.map(([id, label]) => <button key={id} className={filter === id ? 'on' : ''} onClick={() => setFilter(id)}>{label}{data?.counts?.[id] ? ` (${data.counts[id]})` : ''}</button>)}</div>
      <form onSubmit={e => { e.preventDefault(); setSearch(q.trim()); }} role="search"><input type="search" placeholder="Order number, name or email" value={q} onChange={e => { setQ(e.target.value); if (!e.target.value) setSearch(''); }} aria-label="Search orders" /></form></div>
    <Panel>{error ? <p className="form-err">{error} <button className="btn sm" onClick={load}>Retry</button></p> : !data ? <Spinner /> : !data.orders.length ? <Empty>{filter === 'open' ? 'No open orders. New orders appear here and are emailed to you.' : 'No orders match.'}</Empty> :
      <div className="table-wrap"><table><thead><tr><th>Order</th><th>Customer</th><th>Items</th><th>Total</th><th>Payment</th><th>Status</th><th>Placed</th></tr></thead><tbody>{data.orders.map(o => <tr key={o.reference}>
        <td><Link to={`/store-admin/orders/${o.reference}`}><strong>{o.reference}</strong></Link><span className="muted small block">{o.fulfilment === 'delivery' ? 'Delivery' : 'Collection'}</span></td><td>{o.customer_name}</td><td>{o.item_count}</td><td>{rand(o.total)}</td>
        <td><span className={`chip ${o.payment_status === 'paid' ? 'good' : 'warn'}`}>{o.payment_status === 'paid' ? 'Paid' : o.payment_method === 'paystack' ? 'Unpaid (online)' : 'Pay later'}</span></td>
        <td><span className={`chip ${STATUS_TONE[o.status] || 'neutral'}`}>{o.status_label}</span></td><td>{orderDate(o.created_at)}</td></tr>)}</tbody></table></div>}</Panel>
  </Shell>;
}

export function StoreOrder() {
  const { reference } = useParams();
  const api = useManage();
  const [order, setOrder] = useState(null), [error, setError] = useState(''), [action, setAction] = useState(null);
  const load = useCallback(() => api.order(reference).then(r => setOrder(r.order), e => setError(e.message)), [api, reference]);
  useEffect(() => { load(); }, [load]);
  if (error) return <Shell><p className="form-err">{error}</p><Link to="/store-admin">Back to orders</Link></Shell>;
  if (!order) return <Shell><Spinner /></Shell>;
  const a = order.address;
  return <Shell>
    <Link to="/store-admin" className="shop-back">← All orders</Link>
    <div className="store-order-head"><div><h2>Order {order.reference}</h2><p className="muted">{orderDate(order.created_at)} · {order.fulfilment === 'delivery' ? 'Delivery' : 'Collection'}</p></div>
      <div className="store-order-status"><span className={`chip ${STATUS_TONE[order.status] || 'neutral'}`}>{order.status_label}</span><span className={`chip ${order.payment_status === 'paid' ? 'good' : 'warn'}`}>{order.payment_status === 'paid' ? 'Paid' : 'Unpaid'}</span></div></div>
    {order.status === 'awaiting_payment' && <p className="shop-notice">The customer chose to pay online and has not paid yet. Don't send anything until it shows as paid. Unpaid orders are cancelled after 2 hours and the stock is put back.</p>}
    {(order.next_statuses.length > 0 || order.can_mark_paid) && <div className="store-actions">{order.next_statuses.filter(s => s.status !== 'cancelled').map(s => <button key={s.status} className="btn primary" onClick={() => setAction(s)}>Mark {s.label.toLowerCase()}</button>)}
      {order.can_mark_paid && order.payment_method === 'pay_later' && <button className="btn" onClick={() => setAction({ status: 'paid', label: 'Paid' })}>Mark as paid</button>}
      {order.next_statuses.some(s => s.status === 'cancelled') && <button className="btn danger" onClick={() => setAction({ status: 'cancelled', label: 'Cancelled' })}>Cancel order</button>}</div>}
    <div className="shop-order-grid">
      <Panel title="Items"><ul className="shop-order-items">{order.items.map((x, i) => <li key={i}><span>{x.quantity} × {x.name}{x.sku && <span className="muted small"> · {x.sku}</span>}</span><span>{rand(x.line_total)}</span></li>)}</ul>
        <div className="shop-sum-row"><span>Subtotal</span><span>{rand(order.subtotal)}</span></div>{order.fulfilment === 'delivery' && <div className="shop-sum-row"><span>Delivery</span><span>{rand(order.delivery_fee)}</span></div>}<div className="shop-sum-row total"><span>Total</span><strong>{rand(order.total)}</strong></div>
        <p className="muted small">{order.payment_method === 'paystack' ? 'Paid online with Paystack, settled to your bank account.' : 'Pay on delivery/collection or EFT. Mark it paid when you receive the money.'}</p></Panel>
      <Panel title="Customer"><dl className="kv"><dt>Name</dt><dd>{order.customer.name}</dd><dt>Email</dt><dd><a href={`mailto:${order.customer.email}?subject=Your order ${order.reference}`}>{order.customer.email}</a></dd><dt>Phone</dt><dd><a href={`tel:${order.customer.phone}`}>{order.customer.phone}</a></dd>
        <dt>{a ? 'Deliver to' : 'Collects from'}</dt><dd>{a ? [a.line1, a.line2, a.suburb, a.city, a.province, a.postal_code].filter(Boolean).join(', ') : order.collection?.address}</dd>
        {order.customer_note && <><dt>Note</dt><dd className="shop-pre">{order.customer_note}</dd></>}{order.courier && <><dt>Courier</dt><dd>{order.courier} {order.tracking_number}</dd></>}</dl></Panel>
      <Panel title="History"><ul className="shop-events">{[...order.events].reverse().map((e, i) => <li key={i}><strong>{e.title}</strong><span className="muted small">{orderDate(e.at)}{e.by_store ? ' · by your store' : ''}</span>{e.note && <p className="shop-pre small">{e.note}</p>}</li>)}</ul></Panel>
    </div>
    {action && <StatusDialog order={order} action={action} onClose={() => setAction(null)} onDone={o => { setOrder(o); setAction(null); }} />}
  </Shell>;
}

function StatusDialog({ order, action, onClose, onDone }) {
  const api = useManage();
  const [f, setF] = useState({ note: '', courier: '', tracking_number: '', tracking_url: '' }), [busy, setBusy] = useState(false), [error, setError] = useState('');
  const submit = async e => {
    e.preventDefault(); setBusy(true); setError('');
    try { onDone((action.status === 'paid' ? await api.markPaid(order.reference, f.note) : await api.setStatus(order.reference, { status: action.status, ...f })).order); }
    catch (err) { setError(err.message); setBusy(false); }
  };
  const cancelling = action.status === 'cancelled';
  return <Modal label={`Mark order ${action.label}`} onClose={onClose}><form className="modal store-dialog" onSubmit={submit}>
    <h2>{cancelling ? 'Cancel this order?' : action.status === 'paid' ? 'Mark as paid' : `Mark ${action.label.toLowerCase()}`}</h2>
    <p className="muted">{cancelling ? `The customer is emailed and the stock is put back.${order.payment_status === 'paid' ? ' They paid: refund them yourself (Paystack dashboard or EFT).' : ''}` : action.status === 'paid' ? 'Use this when you have received the money (cash, card or EFT). The customer is emailed a receipt.' : 'The customer is emailed about this update.'}</p>
    {action.status === 'dispatched' && <div className="form-grid"><div><label htmlFor="courier">Courier</label><input id="courier" value={f.courier} onChange={e => setF({ ...f, courier: e.target.value })} placeholder="Our driver, The Courier Guy…" /></div><div><label htmlFor="trk">Tracking number</label><input id="trk" value={f.tracking_number} onChange={e => setF({ ...f, tracking_number: e.target.value })} /></div><div className="full"><label htmlFor="trkurl">Tracking link (optional)</label><input id="trkurl" type="url" value={f.tracking_url} onChange={e => setF({ ...f, tracking_url: e.target.value })} placeholder="https://" /></div></div>}
    <label htmlFor="note">{cancelling ? 'Reason for the customer' : 'Message to the customer (optional)'}</label><textarea id="note" rows="3" value={f.note} onChange={e => setF({ ...f, note: e.target.value })} />
    {error && <p className="form-err" role="alert">{error}</p>}
    <div className="store-dialog-actions"><button type="button" className="btn" onClick={onClose}>Back</button><button className={`btn ${cancelling ? 'danger' : 'primary'}`} disabled={busy}>{busy ? 'Saving…' : cancelling ? 'Cancel order' : 'Confirm'}</button></div>
  </form></Modal>;
}

function NoStore() {
  return <Panel><div className="store-empty"><h2>Open your store</h2><p>Add your products, set delivery and payment, and publish. Customers order from your public store page and you get an email for every order.</p><Link className="btn flame" to="/store-admin/settings">Set up your store</Link></div></Panel>;
}

const EMPTY_PRODUCT = { name: '', description: '', category: '', sku: '', price: '', compare_at_price: '', stock: '', is_active: true };

export function StoreProducts() {
  const api = useManage();
  const [summary, refreshSummary] = useSummary();
  const [list, setList] = useState(null), [error, setError] = useState(''), [editing, setEditing] = useState(null);
  const load = useCallback(() => api.products().then(r => setList(r.products), e => setError(e.status === 404 ? 'nostore' : e.message)), [api]);
  useEffect(() => { load(); }, [load]);
  if (error === 'nostore' || (summary && !summary.has_store)) return <Shell summary={summary}><NoStore /></Shell>;
  return <Shell summary={summary} actions={<button className="btn flame" onClick={() => setEditing({ ...EMPTY_PRODUCT })}>Add product</button>}>
    {error ? <p className="form-err">{error}</p> : !list ? <Spinner /> : !list.length ? <Panel><Empty>No products yet. Add your first product to start selling.</Empty></Panel> :
      <div className="store-products">{list.map(p => <button key={p.id} className="store-product" onClick={() => setEditing(p)}>{p.images[0] ? <img src={p.images[0].url} alt="" /> : <div className="shop-noimg" />}<div><strong>{p.name}</strong><span>{rand(p.price)}</span><span className="muted small">{p.stock == null ? 'Stock not tracked' : `${p.stock} in stock`}</span>{!p.is_active && <span className="chip neutral">Hidden</span>}</div></button>)}</div>}
    {editing && <ProductDialog product={editing} onClose={() => setEditing(null)} onSaved={() => { load(); refreshSummary(); }} />}
  </Shell>;
}

function ProductDialog({ product, onClose, onSaved }) {
  const api = useManage();
  const [p, setP] = useState({ ...product, price: product.price ?? '', compare_at_price: product.compare_at_price ?? '', stock: product.stock ?? '' });
  const [busy, setBusy] = useState(''), [error, setError] = useState(null);
  const set = (k, v) => setP(x => ({ ...x, [k]: v }));
  const save = async e => {
    e.preventDefault(); setBusy('save'); setError(null);
    const body = Object.fromEntries(Object.keys(EMPTY_PRODUCT).map(k => [k, p[k]]));
    try { const r = p.id ? await api.updateProduct(p.id, body) : await api.createProduct(body); setP({ ...r.product, price: r.product.price, compare_at_price: r.product.compare_at_price ?? '', stock: r.product.stock ?? '' }); onSaved(); if (p.id) onClose(); }
    catch (err) { setError(err); }
    setBusy('');
  };
  const photo = async file => { if (!file) return; setBusy('photo'); setError(null); try { const r = await api.addImage(p.id, file); setP(x => ({ ...x, images: r.product.images })); onSaved(); } catch (err) { setError(err); } setBusy(''); };
  const dropPhoto = async id => { setBusy('photo'); try { const r = await api.removeImage(p.id, id); setP(x => ({ ...x, images: r.product.images })); onSaved(); } catch (err) { setError(err); } setBusy(''); };
  const remove = async () => { if (!window.confirm(`Delete ${p.name}? Past orders keep their details.`)) return; setBusy('delete'); try { await api.deleteProduct(p.id); onSaved(); onClose(); } catch (err) { setError(err); setBusy(''); } };
  const err = k => error?.field === k ? <span className="form-err small" role="alert">{error.message}</span> : null;
  return <Modal label={p.id ? `Edit ${p.name}` : 'Add product'} onClose={onClose}><form className="modal store-dialog wide" onSubmit={save}>
    <h2>{p.id ? 'Edit product' : 'Add product'}</h2>
    <div className="form-grid">
      <div className="full"><label htmlFor="pn">Name</label><input id="pn" value={p.name} onChange={e => set('name', e.target.value)} required />{err('name')}</div>
      <div className="full"><label htmlFor="pd">Description</label><textarea id="pd" rows="4" value={p.description} onChange={e => set('description', e.target.value)} /></div>
      <div><label htmlFor="pp">Price (R)</label><input id="pp" inputMode="decimal" value={p.price} onChange={e => set('price', e.target.value)} required />{err('price')}</div>
      <div><label htmlFor="pc">Was price (optional)</label><input id="pc" inputMode="decimal" value={p.compare_at_price} onChange={e => set('compare_at_price', e.target.value)} />{err('compare_at_price')}</div>
      <div><label htmlFor="ps">Stock</label><input id="ps" inputMode="numeric" value={p.stock} onChange={e => set('stock', e.target.value)} placeholder="Leave empty if not tracked" />{err('stock')}</div>
      <div><label htmlFor="pk">SKU (optional)</label><input id="pk" value={p.sku} onChange={e => set('sku', e.target.value)} /></div>
      <div><label htmlFor="pcat">Category (optional)</label><input id="pcat" value={p.category} onChange={e => set('category', e.target.value)} /></div>
      <label className="shop-accept"><input type="checkbox" checked={p.is_active} onChange={e => set('is_active', e.target.checked)} /> Show in my store</label>
    </div>
    {p.id ? <section className="store-photos"><h3>Photos</h3><div>{(p.images || []).map(im => <figure key={im.id}><img src={im.url} alt="" /><button type="button" className="btn sm danger" disabled={!!busy} onClick={() => dropPhoto(im.id)}>Remove</button></figure>)}
      {(p.images || []).length < 8 && <label className="store-add-photo">{busy === 'photo' ? 'Uploading…' : '+ Add photo'}<input type="file" accept="image/jpeg,image/png,image/webp" hidden disabled={!!busy} onChange={e => { photo(e.target.files[0]); e.target.value = ''; }} /></label>}</div>{err('image')}<p className="hint">JPEG, PNG or WebP, up to 5 MB. The first photo is the main one.</p></section>
      : <p className="hint">Save the product first, then add photos.</p>}
    {error && !['name', 'price', 'compare_at_price', 'stock', 'image'].includes(error.field) && <p className="form-err" role="alert">{error.message}</p>}
    <div className="store-dialog-actions">{p.id && <button type="button" className="btn danger" onClick={remove} disabled={!!busy}>Delete</button>}<span className="spacer" /><button type="button" className="btn" onClick={onClose}>Close</button><button className="btn primary" disabled={!!busy}>{busy === 'save' ? 'Saving…' : p.id ? 'Save changes' : 'Save product'}</button></div>
  </form></Modal>;
}

const TEXT = (k, label, opts = {}) => ({ k, label, ...opts });
const SECTIONS = [
  ['Store', 'How your store appears to customers.', [TEXT('name', 'Store name'), TEXT('slug', 'Store address', { hint: 'Your store page: /store/<address>' }), TEXT('tagline', 'Tagline'), TEXT('description', 'About your store', { area: 4 })]],
  ['Supplier details', 'Required by law for online sales (ECT Act): who customers buy from and how to reach you.', [TEXT('legal_name', 'Registered business name'), TEXT('registration_number', 'Company registration number'), TEXT('vat_number', 'VAT number (if registered)'), TEXT('contact_email', 'Customer contact email', { type: 'email' }), TEXT('contact_phone', 'Customer contact phone'), TEXT('physical_address', 'Physical address', { area: 2 }), TEXT('order_email', 'Send new-order emails to', { type: 'email', hint: 'Leave empty to use the contact email.' })]],
  ['Delivery', 'You deliver orders yourself or with your own courier.', [TEXT('offers_delivery', 'We deliver', { check: true }), TEXT('delivery_fee', 'Delivery fee (R)', { money: true }), TEXT('free_delivery_over', 'Free delivery on orders over (R)', { money: true, hint: 'Leave empty for no free delivery.' }), TEXT('delivery_areas', 'Delivery areas', { area: 2, hint: 'Cities, suburbs or postal codes, separated by commas. Leave empty to deliver anywhere in South Africa.' }), TEXT('delivery_time', 'Delivery time', { hint: 'For example: 2 to 4 working days.' })]],
  ['Collection', 'Let customers collect from you.', [TEXT('offers_collection', 'Customers can collect', { check: true }), TEXT('collection_address', 'Collection address', { area: 2 }), TEXT('collection_hours', 'Collection hours')]],
  ['Returns', 'Shown on your store and at checkout.', [TEXT('returns_policy', 'Returns and refunds policy', { area: 5, hint: 'Include how to return items, timeframes and refunds. Consumer law gives customers rights you cannot remove.' })]],
  ['Pay later', 'Customers pay on delivery or collection, or by EFT.', [TEXT('accepts_pay_later', 'Accept pay on delivery, collection or EFT', { check: true }), TEXT('pay_later_instructions', 'Payment instructions for customers', { area: 3, hint: 'For example your EFT banking details, and whether you take cash or card on delivery.' })]],
];

export function StoreSettings() {
  const api = useManage();
  const navigate = useNavigate();
  const [summary, refreshSummary] = useSummary();
  const [store, setStore] = useState(undefined), [form, setForm] = useState(null), [busy, setBusy] = useState(''), [problem, setProblem] = useState(null), [saved, setSaved] = useState('');
  const load = useCallback(() => api.store().then(r => { setStore(r.store); setForm(r.store ? toForm(r.store) : { ...r.defaults, offers_delivery: true, accepts_pay_later: true, delivery_fee: '0.00' }); }, e => setProblem({ message: e.message })), [api]);
  useEffect(() => { load(); }, [load]);
  if (store === undefined || !form) return <Shell summary={summary}>{problem ? <p className="form-err">{problem.message}</p> : <Spinner />}</Shell>;
  const set = (k, v) => setForm(f => ({ ...f, [k]: v }));
  const save = async (extra = {}) => {
    setBusy('save'); setProblem(null); setSaved('');
    try { const r = await api.saveStore({ ...form, ...extra }); const first = !store; setStore(r.store); setForm(toForm(r.store)); setSaved(extra.is_published === true ? 'Your store is published.' : extra.is_published === false ? 'Your store is hidden from customers.' : 'Saved.'); refreshSummary(); if (first) navigate('/store-admin/products'); }
    catch (e) { setProblem({ message: e.message, field: e.field }); }
    setBusy('');
  };
  const err = k => problem?.field === k ? <span className="form-err small" role="alert">{problem.message}</span> : null;
  return <Shell summary={summary}>
    {store && <Panel className="store-publish"><div><h3>{store.is_published ? 'Your store is live' : 'Your store is not published yet'}</h3><p className="muted">{store.is_published ? <>Customers can find it at <a href={`/store/${store.slug}`} target="_blank" rel="noreferrer">{store.public_url}</a>.</> : 'Publish when your details, delivery, returns policy and a payment method are set.'}</p>{err('is_published')}</div>
      <button className={`btn ${store.is_published ? '' : 'flame'}`} disabled={!!busy} onClick={() => save({ is_published: !store.is_published })}>{store.is_published ? 'Unpublish' : 'Publish store'}</button></Panel>}
    <form className="store-settings" onSubmit={e => { e.preventDefault(); save(); }}>
      {store && <Panel title="Logo"><div className="store-logo-row">{store.logo_url ? <img src={store.logo_url} alt="" /> : <div className="shop-noimg" />}<label className="btn">{busy === 'logo' ? 'Uploading…' : store.logo_url ? 'Change logo' : 'Upload logo'}<input type="file" accept="image/jpeg,image/png,image/webp" hidden onChange={async e => { const file = e.target.files[0]; e.target.value = ''; if (!file) return; setBusy('logo'); try { setStore((await api.uploadLogo(file)).store); } catch (x) { setProblem({ message: x.message }); } setBusy(''); }} /></label>{store.logo_url && <button type="button" className="btn danger" onClick={async () => setStore((await api.removeLogo()).store)}>Remove</button>}</div></Panel>}
      {SECTIONS.map(([title, sub, fields]) => (!store && title !== 'Store' && title !== 'Supplier details') ? null : <Panel key={title} title={title}><p className="muted small">{sub}</p><div className="form-grid">{fields.map(f => f.check ? <label key={f.k} className="shop-accept full"><input type="checkbox" checked={!!form[f.k]} onChange={e => set(f.k, e.target.checked)} /> {f.label}</label> :
        <div key={f.k} className={f.area ? 'full' : ''}><label htmlFor={`s-${f.k}`}>{f.label}</label>{f.area ? <textarea id={`s-${f.k}`} rows={f.area} value={form[f.k] ?? ''} onChange={e => set(f.k, e.target.value)} /> : <input id={`s-${f.k}`} type={f.type || 'text'} inputMode={f.money ? 'decimal' : undefined} value={form[f.k] ?? ''} onChange={e => set(f.k, e.target.value)} />}{f.hint && <p className="hint">{f.hint}</p>}{err(f.k)}</div>)}</div></Panel>)}
      {store && <PaystackPanel store={store} onLinked={s => { setStore(s); setForm(toForm(s)); }} />}
      {problem && !problem.field && <p className="form-err" role="alert">{problem.message}</p>}
      {problem?.field && !['is_published'].includes(problem.field) && <p className="form-err" role="alert">{problem.message}</p>}
      {saved && <p className="form-ok" role="status">{saved}</p>}
      <div className="store-save"><button className="btn primary" disabled={!!busy}>{busy === 'save' ? 'Saving…' : store ? 'Save settings' : 'Create store'}</button></div>
    </form>
  </Shell>;
}

function toForm(s) {
  const keys = ['name', 'slug', 'tagline', 'description', 'legal_name', 'registration_number', 'vat_number', 'contact_email', 'contact_phone', 'physical_address', 'returns_policy', 'order_email', 'offers_delivery', 'delivery_fee', 'free_delivery_over', 'delivery_time', 'offers_collection', 'collection_address', 'collection_hours', 'accepts_pay_later', 'pay_later_instructions', 'accepts_paystack'];
  return { ...Object.fromEntries(keys.map(k => [k, s[k] ?? ''])), delivery_areas: (s.delivery_areas || []).join(', '), free_delivery_over: s.free_delivery_over ?? '' };
}

function PaystackPanel({ store, onLinked }) {
  const api = useManage();
  const ps = store.paystack;
  const [open, setOpen] = useState(false), [banks, setBanks] = useState(null), [bank, setBank] = useState(''), [account, setAccount] = useState(''), [busy, setBusy] = useState(false), [error, setError] = useState(null);
  useEffect(() => { if (open && !banks) api.banks().then(r => setBanks(r.banks), e => setError({ message: e.message })); }, [open, banks, api]);
  const link = async () => { setBusy(true); setError(null); try { const r = await api.linkPaystack({ bank_code: bank, account_number: account }); setAccount(''); setOpen(false); onLinked(r.store); } catch (e) { setError(e); } setBusy(false); };
  return <Panel title="Pay now with Paystack">
    {!ps.available ? <p className="muted">Online card and Instant EFT payments are being set up for Artic Sentinel stores. Until then customers can pay on delivery, on collection or by EFT.</p> : <>
      <p className="muted small">Customers pay by card or Instant EFT. Paystack pays the money into your bank account (Paystack's fees apply). Artic Sentinel does not hold your money.</p>
      {ps.linked ? <p>Paying out to <strong>{ps.bank_name || 'your bank'}</strong> account ending <strong>{ps.account_last4}</strong>. <label className="shop-accept inline"><input type="checkbox" checked={store.accepts_paystack} onChange={async e => onLinked((await api.saveStore({ accepts_paystack: e.target.checked })).store)} /> Offer Pay now at checkout</label></p> : <p>Not linked yet.</p>}
      {!open ? <button type="button" className="btn" onClick={() => setOpen(true)}>{ps.linked ? 'Change payout account' : 'Link your bank account'}</button> :
        <div className="form-grid"><div><label htmlFor="bank">Bank</label><select id="bank" value={bank} onChange={e => setBank(e.target.value)}><option value="">{banks ? 'Choose your bank' : 'Loading banks…'}</option>{(banks || []).map(b => <option key={b.code + b.name} value={b.code}>{b.name}</option>)}</select>{error?.field === 'bank_code' && <span className="form-err small">{error.message}</span>}</div>
          <div><label htmlFor="acct">Account number</label><input id="acct" inputMode="numeric" autoComplete="off" value={account} onChange={e => setAccount(e.target.value)} />{error?.field === 'account_number' && <span className="form-err small">{error.message}</span>}</div>
          <p className="hint full">Sent securely to Paystack to set up your payouts. Artic Sentinel keeps only the bank name and last four digits.</p>
          {error && !error.field && <p className="form-err full">{error.message}</p>}
          <div className="full store-dialog-actions"><button type="button" className="btn" onClick={() => setOpen(false)}>Cancel</button><button type="button" className="btn primary" disabled={busy || !bank || !account} onClick={link}>{busy ? 'Linking…' : 'Link account'}</button></div></div>}
    </>}
  </Panel>;
}
