import test from 'node:test';
import assert from 'node:assert/strict';
import { missingIceSensors, iceSensorMessage } from '../src/lib/iceSensorHealth.js';
test('all missing temperatures explain the fault rather than normal', () => {
  const readings = {hs_temp:null,ls_temp:null,ice_temp:null,air_temp:null};
  assert.equal(missingIceSensors(readings).length,4);
  assert.match(iceSensorMessage(readings), /no valid temperature readings/);
});
test('zero and negative temperatures are valid; partial readings are identified', () => {
  assert.deepEqual(missingIceSensors({hs_temp:20,ls_temp:0,ice_temp:-15,air_temp:0}),[]);
  assert.deepEqual(missingIceSensors({hs_temp:20,ls_temp:NaN,ice_temp:-15,air_temp:22}),['Low side']);
  assert.deepEqual(missingIceSensors({hsTemp:20,lsTemp:0,iceTemp:-15,airTemp:22}),[]);
});
