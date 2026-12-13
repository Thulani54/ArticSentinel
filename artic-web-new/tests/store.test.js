import test from 'node:test';
import assert from 'node:assert/strict';
import { addItem, cartCount, cartSubtotal, deliveryFee, emptyCart, setQuantity } from '../src/lib/store/cart.js';
import { rand } from '../src/lib/store/format.js';

const store = { slug: 'leon', name: 'Leon Co.', delivery: { offered: true, fee: '80.00', free_over: '1000.00' } };
const ice = { id: 1, name: 'Ice bag', price: '45.00', stock: 3, images: [] };
const gas = { id: 2, name: 'LPG refill', price: '399.00', stock: null, images: [{ url: 'x.jpg' }] };

test('cart holds one store, caps quantity at stock and removes zero lines', () => {
  let cart = addItem(emptyCart(), store, ice, 2);
  cart = addItem(cart, store, ice, 5);
  assert.equal(cart.items[0].quantity, 3, 'capped at stock');
  cart = addItem(cart, store, gas, 1);
  assert.equal(cartCount(cart), 4);
  assert.equal(cartSubtotal(cart), 3 * 45 + 399);
  assert.throws(() => addItem(cart, { slug: 'other', name: 'Other' }, ice, 1), /other-store/);
  cart = setQuantity(cart, 1, 0);
  assert.deepEqual(cart.items.map(i => i.id), [2]);
  assert.deepEqual(setQuantity(cart, 2, 0), emptyCart());
});

test('delivery fee follows the store, with the free-delivery threshold', () => {
  assert.equal(deliveryFee(store, 534), 80);
  assert.equal(deliveryFee(store, 1000), 0);
  assert.equal(deliveryFee({ delivery: { offered: true, fee: '50.00', free_over: null } }, 5000), 50);
  assert.equal(deliveryFee({ delivery: { offered: false } }, 10), null);
});

test('rand formatting uses spaces for thousands', () => {
  assert.equal(rand('1234.5'), 'R 1 234.50');
  assert.equal(rand(45), 'R 45.00');
  assert.equal(rand(null), '');
});
