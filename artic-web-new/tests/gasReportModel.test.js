import test from 'node:test';
import assert from 'node:assert/strict';
import {gasReportModel} from '../src/lib/gas/gasReportModel.js';
const now=new Date(2026,11,5,18);
const spec={tareKg:43,fullKg:91};
test('gas report preserves zero days, excludes unknowns and splits refills/offline gaps',()=>{
 const readings=[{at:new Date(2026,11,1),weightKg:60},{at:new Date(2026,11,2),weightKg:59},{at:new Date(2026,11,2,12),weightKg:70},{at:new Date(2026,11,5),weightKg:68}];
 const daily=[{day:new Date(2026,11,1),kg:0,cost:0},{day:new Date(2026,11,2),kg:.31,cost:12.09},{day:new Date(2026,11,3),kg:null,cost:null}];
 const m=gasReportModel({readings,spec},{daily},7,now);
 assert.equal(m.daily.length,2);assert.equal(m.daily[0].kg,0);assert.equal(m.totalKg,.31);assert.equal(m.totalCost,12.09);assert.equal(m.segments.length,3);assert.equal(m.refills,1);assert.equal(m.readings.length,4);
});
test('gas report distinguishes no measurement from zero usage',()=>{
 const m=gasReportModel({readings:[],spec},{daily:[]},30,now);
 assert.equal(m.average,null);assert.equal(m.daily.length,0);assert.equal(m.segments.length,0);
});
test('gas report excludes out-of-range and future values',()=>{
 const m=gasReportModel({spec,readings:[{at:new Date(2027,0,1),weightKg:60}]},{daily:[{day:new Date(2026,0,1),kg:3,cost:117}]},30,now);
 assert.equal(m.daily.length,0);assert.equal(m.readings.length,0);
});
test('gas analysis averages recorded dates only and excludes partial today from prior average',()=>{
 const daily=[
  {day:new Date(2026,11,1),kg:0,cost:0},
  {day:new Date(2026,11,2),kg:.6,cost:23.4},
  {day:new Date(2026,11,4),kg:.3,cost:11.7},
  {day:new Date(2026,11,5),kg:.9,cost:35.1},
 ];
 const m=gasReportModel({spec,readings:[]},{daily},7,now);
 assert.equal(m.recordedDays,4); assert.equal(m.missingDays,3);
 assert.ok(Math.abs(m.average-.45)<1e-9);
 assert.ok(Math.abs(m.priorAverage-.3)<1e-9);
 assert.equal(m.priorDayCount,3);assert.equal(m.coverage.length,7);
 assert.equal(m.coverage.at(-1).partial,true);
 assert.equal(m.coverage.filter(p=>p.recorded).length,4);
 assert.equal(m.cumulative.length,2);
 assert.ok(Math.abs(m.cumulative.at(-1).at(-1).kg-1.8)<1e-9);
 assert.equal(m.topDays[0].day.getDate(),5);
 assert.equal(m.latestNetKg,null);
});
test('today-only gas report has no prior daily average; genuine zero remains recorded',()=>{
 const m=gasReportModel({spec,readings:[{at:now,weightKg:43}]},
  {daily:[{day:new Date(2026,11,5),kg:0,cost:0}]},0,now);
 assert.equal(m.days,1);assert.equal(m.average,0);assert.equal(m.priorAverage,null);
 assert.equal(m.recordedDays,1);assert.equal(m.topDays.length,0);assert.equal(m.latestNetKg,0);
});
