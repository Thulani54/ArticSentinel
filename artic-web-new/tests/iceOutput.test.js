import test from 'node:test';
import assert from 'node:assert/strict';
import { parseIceFactor, estimatedIceKg, iceKg } from '../src/lib/iceOutput.js';

test('ice output accepts measured precision and clearing, rejects invalid factors', () => {
  for (const value of [null, '', ' ']) assert.equal(parseIceFactor(value), null);
  for (const value of ['0.001', '2.5', 10000]) assert.equal(parseIceFactor(value), Number(value));
  for (const value of [0, -1, 10001, 'NaN', 'Infinity', '2.1234', true, 'abc']) assert.throws(() => parseIceFactor(value));
});
test('output is harvest count times factor, with missing distinct from zero', () => {
  assert.equal(estimatedIceKg(32, 2.5), 80);
  assert.equal(estimatedIceKg(3, .123), .369);
  assert.equal(estimatedIceKg(0, 2.5), 0);
  assert.equal(estimatedIceKg(null, 2.5), null);
  assert.equal(estimatedIceKg(32, null), null);
  assert.equal(iceKg(null), '—');
  assert.equal(iceKg(0), '0 kg');
});
