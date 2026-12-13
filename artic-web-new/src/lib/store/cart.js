// One store per cart, kept in this browser. Pure helpers plus storage wrappers.
const KEY = 'artic_store_cart_v1';
const ORDERS = 'artic_store_orders_v1';
export const emptyCart = () => ({ store: null, storeName: '', items: [] });

export function addItem(cart, store, product, quantity = 1) {
  if (cart.store && cart.store !== store.slug) throw new Error('other-store');
  const items = [...cart.items];
  const i = items.findIndex(x => x.id === product.id);
  const max = product.stock == null ? 99 : Math.min(99, product.stock);
  const qty = Math.min(max, (i >= 0 ? items[i].quantity : 0) + quantity);
  const line = { id: product.id, name: product.name, price: product.price, image: product.images?.[0]?.url || null, quantity: qty, max };
  if (i >= 0) items[i] = line; else items.push(line);
  return { store: store.slug, storeName: store.name, items };
}

export function setQuantity(cart, id, quantity) {
  const items = cart.items.map(x => x.id === id ? { ...x, quantity: Math.max(0, Math.min(x.max ?? 99, quantity)) } : x).filter(x => x.quantity > 0);
  return items.length ? { ...cart, items } : emptyCart();
}

export const cartCount = cart => cart.items.reduce((a, x) => a + x.quantity, 0);
export const cartSubtotal = cart => cart.items.reduce((a, x) => a + Number(x.price) * x.quantity, 0);

export function deliveryFee(store, subtotal) {
  if (!store?.delivery?.offered) return null;
  const free = store.delivery.free_over == null ? null : Number(store.delivery.free_over);
  return free != null && subtotal >= free ? 0 : Number(store.delivery.fee || 0);
}

export function loadCart() { try { const c = JSON.parse(localStorage.getItem(KEY)); return c && Array.isArray(c.items) ? c : emptyCart(); } catch { return emptyCart(); } }
export function saveCart(cart) { try { localStorage.setItem(KEY, JSON.stringify(cart)); window.dispatchEvent(new Event('artic-cart')); } catch { /* private mode */ } }

// Orders placed in this browser, so guests can reopen them.
export function rememberOrder(reference, token, storeName) {
  try { const list = JSON.parse(localStorage.getItem(ORDERS) || '[]').filter(o => o.reference !== reference); localStorage.setItem(ORDERS, JSON.stringify([{ reference, token, storeName, at: new Date().toISOString() }, ...list].slice(0, 30))); } catch { /* ignore */ }
}
export function rememberedOrders() { try { return JSON.parse(localStorage.getItem(ORDERS) || '[]'); } catch { return []; } }
