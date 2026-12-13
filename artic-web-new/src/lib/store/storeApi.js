// Store API client (backend/store/README.md is the contract). Errors carry the
// server's message and the field it refers to, for inline form errors.
const BASE = (import.meta.env?.VITE_API_BASE || '') + '/api/store';

export class StoreError extends Error {
  constructor(message, status, field) { super(message); this.status = status; this.field = field || null; }
}

export async function storeFetch(path, { method = 'GET', body, token, signal } = {}) {
  const multipart = typeof FormData !== 'undefined' && body instanceof FormData;
  const headers = token ? { Authorization: `Token ${token}` } : {};
  if (body != null && !multipart) headers['Content-Type'] = 'application/json';
  let res;
  try {
    res = await fetch(BASE + path, { method, headers, signal, ...(body != null ? { body: multipart ? body : JSON.stringify(body) } : {}) });
  } catch (e) {
    if (e.name === 'AbortError') throw e;
    throw new StoreError('Could not reach the store. Check your connection and try again.', 0);
  }
  if (res.status === 204) return null;
  const data = await res.json().catch(() => null);
  if (!res.ok) throw new StoreError(data?.error || data?.detail || `Request failed (${res.status})`, res.status, data?.field);
  return data;
}

const q = params => { const s = new URLSearchParams(Object.entries(params).filter(([, v]) => v != null && v !== '')).toString(); return s ? `?${s}` : ''; };

export const shop = {
  stores: signal => storeFetch('/stores/', { signal }),
  store: (slug, signal) => storeFetch(`/stores/${encodeURIComponent(slug)}/`, { signal }),
  products: (params, signal) => storeFetch(`/products/${q(params)}`, { signal }),
  product: (id, signal) => storeFetch(`/products/${encodeURIComponent(id)}/`, { signal }),
  checkout: (body, token) => storeFetch('/checkout/', { method: 'POST', body, token }),
  order: (ref, t, token) => storeFetch(`/orders/${encodeURIComponent(ref)}/${q({ t })}`, { token }),
  pay: (ref, t, token) => storeFetch(`/orders/${encodeURIComponent(ref)}/pay/${q({ t })}`, { method: 'POST', body: {}, token }),
  verify: (ref, t, reference, token) => storeFetch(`/orders/${encodeURIComponent(ref)}/verify/${q({ t })}`, { method: 'POST', body: { reference }, token }),
  mine: token => storeFetch('/orders/mine/', { token }),
};

export const manage = (companyId, token) => {
  const at = path => `/manage/${encodeURIComponent(companyId)}${path}`;
  return {
    summary: () => storeFetch(at('/summary/'), { token }),
    store: () => storeFetch(at('/store/'), { token }),
    saveStore: body => storeFetch(at('/store/'), { method: 'PATCH', body, token }),
    uploadLogo: file => { const f = new FormData(); f.append('image', file); return storeFetch(at('/store/logo/'), { method: 'POST', body: f, token }); },
    removeLogo: () => storeFetch(at('/store/logo/'), { method: 'DELETE', token }),
    banks: () => storeFetch('/paystack/banks/', { token }),
    linkPaystack: body => storeFetch(at('/paystack/'), { method: 'POST', body, token }),
    products: () => storeFetch(at('/products/'), { token }),
    createProduct: body => storeFetch(at('/products/'), { method: 'POST', body, token }),
    updateProduct: (id, body) => storeFetch(at(`/products/${id}/`), { method: 'PATCH', body, token }),
    deleteProduct: id => storeFetch(at(`/products/${id}/`), { method: 'DELETE', token }),
    addImage: (id, file) => { const f = new FormData(); f.append('image', file); return storeFetch(at(`/products/${id}/images/`), { method: 'POST', body: f, token }); },
    removeImage: (id, imageId) => storeFetch(at(`/products/${id}/images/${imageId}/`), { method: 'DELETE', token }),
    orders: params => storeFetch(at(`/orders/${q(params)}`), { token }),
    order: ref => storeFetch(at(`/orders/${encodeURIComponent(ref)}/`), { token }),
    setStatus: (ref, body) => storeFetch(at(`/orders/${encodeURIComponent(ref)}/status/`), { method: 'POST', body, token }),
    markPaid: (ref, note) => storeFetch(at(`/orders/${encodeURIComponent(ref)}/paid/`), { method: 'POST', body: { note }, token }),
  };
};
