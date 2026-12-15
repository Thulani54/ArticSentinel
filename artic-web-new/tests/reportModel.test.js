import test from 'node:test';
import assert from 'node:assert/strict';
import { number, makeReport, telemetryCharts, chartStatistics, chartCoverage, iceProductionSummary, storedReport } from '../src/lib/reports/reportModel.js';
import { buildReportPdf } from '../src/lib/reports/reportPdf.js';

test('missing telemetry remains a gap; zero and negative temperatures remain measurements', () => {
  const [c] = telemetryCharts({ device_type: 'device3' }, { temperature_analytics: { labels: ['a', 'b', 'c', 'd'], hs_temp: [null, 0, -12.5, ''], ice_temp: [4, null, 2, null] } });
  assert.deepEqual(c.rows.map(r => r.hs_temp), [null, 0, -12.5, null]);
  assert.deepEqual(chartStatistics(c)[0], { name: 'High side', count: 2, min: -12.5, max: 0, mean: -6.25 });
  for (const missing of [null, undefined, '', '   ', [], {}, true, 'bad', Infinity]) assert.equal(number(missing), null);
});
test('gas does not acquire temperature or pressure charts', () => {
  assert.deepEqual(telemetryCharts({ device_type: 'gas_cylinder' }, {}), []);
});
test('coverage counts returned buckets without converting missing channels into zeros', () => {
  const [c] = telemetryCharts({device_type:'device3'}, {temperature_analytics:{labels:['a','b','c'],hs_temp:[0,null,-4]}});
  const {availablePercent, ...coverage} = chartCoverage(c)[0];
  assert.deepEqual(coverage, {name:'High side',recorded:2,missing:1,first:0,latest:-4,change:-4});
  assert.ok(Math.abs(availablePercent - 66.6666667) < 0.00001);
  assert.equal(chartCoverage(c)[1].latest, null);
  const report = makeReport({kind:'device_performance',telemetry:[{device:{device_type:'device3',device_id:'TEST'},data:{temperature_analytics:{labels:['a','b'],hs_temp:[0,null]}}}]});
  assert.match(report.sections[0].insights.join(' '), /gaps in their readings/);
});
test('maintenance review retains action registers and distinguishes missing costs from zero', () => {
  const report = makeReport({kind:'maintenance_report',maintenance:{overall_statistics:{total_maintenance:3,completed_count:1,overdue_count:2},cost_analysis:{total_actual_cost:0},maintenance_by_priority:[{priority:'high',count:2}],maintenance_by_device:[{device_name:'Ice TEST',maintenance_count:3,overdue_count:2}],overdue_maintenance:[{device_name:'Test A',days_overdue:2},{device_name:'Test B',days_overdue:8}],recent_completed:[{device_name:'Test C',actual_cost:0}]}});
  assert.equal(report.sections.length,2);
  assert.equal(report.sections[0].tables[0].rows[0][0],'Test B');
  assert.equal(report.sections[1].charts[0].rows[0].cost,null);
  assert.equal(report.sections[1].charts[0].rows[1].cost,0);
  assert.match(report.sections[1].note,/different work orders/);
  assert.equal(report.sections[0].tables[2].rows[0][4],'0');
});
test('ice output uses backend totals and current coefficient, never recomputes cumulative harvests', () => {
  const report = makeReport({ kind: 'device_performance', start: '2026-11-01', end: '2026-11-07', telemetry: [{ device: { name: 'Ice 020', device_id: '0X000020', device_type: 'device3' }, data: { ice_machine_summary: { total_harvests: 45, estimated_ice_kg: 67.5, ice_kg_per_harvest: 1.5 } } }] });
  assert.equal(report.sections[0].metrics.find(([k]) => k === 'Harvest cycles')[1], 45);
  assert.equal(report.sections[0].metrics.find(([k]) => k === 'Estimated ice (kg)')[1], 67.5);
  assert.match(report.sections[0].note, /current kg-per-harvest/);
});
test('ice production keeps server totals, produces only supported estimates and skips other equipment', () => {
  const data = {ice_machine_summary:{total_readings:12,total_harvests:20,estimated_ice_kg:30,ice_kg_per_harvest:1.5},harvest_analytics:{labels:['a','b','c'],harvest_count:[0,null,3]}};
  const report = makeReport({kind:'ice_production',telemetry:[{device:{device_type:'device3',device_id:'ICE'},data},{device:{device_type:'gas_cylinder',device_id:'GAS'},data:{}}]});
  assert.equal(report.title,'Ice production');
  assert.equal(report.sections.length,1);
  assert.equal(report.sections[0].metrics[1][1],20);
  assert.deepEqual(report.sections[0].charts[1].rows.map(r=>r.estimated_kg),[0,null,4.5]);
  assert.match(report.sections[0].insights.join(' '),/not a measured or historical batch weight/);
  const metrics=Object.fromEntries(report.sections[0].metrics);
  assert.equal(metrics['Hours with data'],2);
  assert.equal(metrics['Hours with ice harvests'],1);
  assert.ok(!report.sections[0].metrics.some(([k])=>/bucket/i.test(k)));
  assert.doesNotMatch(report.sections[0].insights.join(' '),/bucket/i);
  for(const factor of [null,0,-1]) {
    const result=iceProductionSummary({...data,ice_machine_summary:{...data.ice_machine_summary,ice_kg_per_harvest:factor}});
    assert.equal(result.estimatedKg,null);
    assert.equal(result.harvests,20);
    assert.ok(result.outputRows.every(r=>r.estimated_kg===null));
  }
  assert.equal(iceProductionSummary({...data,ice_machine_summary:{...data.ice_machine_summary,total_readings:0}}).estimatedKg,null);
});
test('mobile ice history re-export retains the production title and subtype', () => {
  const report=storedReport({report_type:'device_performance',report_data:{summary:{report_kind:'ice_production'},devices:[{device_id:'ICE',analytics:{device_type:'device3',ice_machine_summary:{total_readings:1,total_harvests:0,ice_kg_per_harvest:2,estimated_ice_kg:0}}}]}});
  assert.equal(report.title,'Ice production');
  assert.equal(report.kind,'ice_production');
  assert.equal(report.sections[0].metrics[2][1],0);
});
test('API failure is disclosed, not fabricated as zero alert activity', () => {
  const report = makeReport({ kind: 'alerts_summary', errors: ['Alert data unavailable'] });
  assert.equal(report.sections.length, 0);
  assert.deepEqual(report.errors, ['Alert data unavailable']);
});
test('PDF renders empty periods and long multipage data tables', () => {
  const report = makeReport({ kind: 'device_performance', start: '2026-11-01', end: '2026-11-30', generatedAt: '2026-12-05T06:00:00Z', telemetry: [{ device: { name: 'Test-only fixture', device_id: 'TEST', device_type: 'device3' }, data: { temperature_analytics: { labels: Array.from({length:80}, (_,i) => `2026-11-${i + 1}`), hs_temp: Array.from({length:80}, (_,i) => i % 3 === 0 ? null : i - 20) } } }] });
  const doc = buildReportPdf(report, { includeData: true });
  assert.ok(doc.getNumberOfPages() > 3);
  assert.ok(doc.output('arraybuffer').byteLength > 4000);
});
test('explicit zero sample count suppresses backend default zero chart arrays', () => {
  const c = telemetryCharts({device_type: 'device3'}, {ice_machine_summary: {total_readings:0},temperature_analytics:{labels:['2026-11-01'],hs_temp:[0]}});
  assert.equal(c[0].rows.length, 0);
});
test('history re-export preserves saved dates and mobile ice totals', () => {
  const saved = {report_type:'device_performance',start_date:'2026-11-01T00:00:00Z',end_date:'2026-11-07T23:59:59Z',generated_at:'2026-11-08T10:00:00Z',report_data:{devices:[{device_id:'ICE',device_name:'Kitchen ice',analytics:{ice_machine_summary:{total_readings:100,total_harvests:4,estimated_ice_kg:6,ice_kg_per_harvest:1.5},harvest_analytics:{labels:['2026-11-01'],harvest_count:[4]}}}]}};
  const report = storedReport(saved);
  assert.equal(report.start, '2026-11-01');
  assert.equal(report.generatedAt, saved.generated_at);
  assert.equal(report.sections[0].metrics[1][1], 4);
  assert.equal(report.sections[0].charts[1].rows[0].harvest_count, 4);
});
test('old summary-only history never invents trend data', () => {
  const report = storedReport({report_type:'device_performance',report_data:{devices:[{device_name:'Old report',avg_temperature:0}]}});
  assert.deepEqual(report.sections[0].charts, []);
  assert.equal(report.sections[0].metrics[0][1], 0);
});
test('long daily charts are split into parts titled by the period they cover, not bucket positions', async () => {
  const { chartPartSubtitle } = await import('../src/lib/reports/reportPdf.js');
  assert.equal(chartPartSubtitle([{ label: '2026-12-05T14:00:00' }, { label: '2026-12-06 20:00' }], 4, 6), '05 Dec 2026 14:00 to 06 Dec 2026 20:00 · part 4 of 6');
  const labels = Array.from({ length: 40 }, (_, i) => new Date(Date.UTC(2026, 10, 1 + i)).toISOString().slice(0, 10));
  const report = makeReport({ kind: 'ice_production', start: '2026-11-01', end: '2026-12-10', telemetry: [{ device: { device_type: 'device3', device_id: 'ICE', name: 'Ice' }, data: { harvest_analytics: { labels, harvest_count: labels.map((_, i) => i % 5) } } }] });
  const pdf = buildReportPdf(report).internal.pages.flat().join('\n');
  assert.match(pdf, /01 Nov 2026 to 01 Dec 2026 · part 1 of 2/);
});
test('hourly series are drawn one day per chart with every hour labelled and missing hours left empty', async () => {
  const { hourlyDays } = await import('../src/lib/reports/reportPdf.js');
  const fields = [{ key: 'harvest_count', name: 'Harvests' }];
  const days = hourlyDays({ fields, rows: [{ label: '2026-12-05T22:00:00', harvest_count: 3 }, { label: '2026-12-05T23:00:00', harvest_count: 0 }, { label: '2026-12-06T01:00:00', harvest_count: 4 }] });
  assert.deepEqual(days.map(d => [d.date, d.weekday, d.rows.length]), [['2026-12-05', 'Saturday', 24], ['2026-12-06', 'Sunday', 24]]);
  assert.deepEqual(days[0].rows.slice(21).map(r => [r.hour, r.harvest_count]), [['21', null], ['22', 3], ['23', 0]]);
  assert.deepEqual(days[1].rows.slice(0, 2).map(r => r.harvest_count), [null, 4]);
  assert.equal(hourlyDays({ fields, rows: [{ label: '2026-12-05T22:15:00', harvest_count: 1 }] }), null, 'sub-hourly buckets are not reshaped');
  assert.equal(hourlyDays({ fields, rows: [{ label: '2026-12-05', harvest_count: 1 }] }), null, 'daily buckets are not reshaped');
  const labels = Array.from({ length: 40 }, (_, i) => `2026-12-${String(1 + Math.floor(i / 24)).padStart(2, '0')}T${String(i % 24).padStart(2, '0')}:00:00`);
  const report = makeReport({ kind: 'ice_production', start: '2026-12-01', end: '2026-12-02', telemetry: [{ device: { device_type: 'device3', device_id: 'ICE', name: 'Ice' }, data: { harvest_analytics: { labels, harvest_count: labels.map((_, i) => i % 5) } } }] });
  const pdf = buildReportPdf(report).internal.pages.flat().join('\n');
  assert.match(pdf, /Tuesday 01 Dec 2026 · hourly · day 1 of 2/);
  assert.match(pdf, /Hour of day/);
});
test('hourly harvest charts total the day and say how many hours the total covers', async () => {
  const { dayTotal } = await import('../src/lib/reports/reportPdf.js');
  const rows = h => Array.from({ length: 24 }, (_, i) => ({ harvest_count: h(i) }));
  const harvests = r => ({ unit: 'cycles', fields: [{ key: 'harvest_count', name: 'Harvests' }], rows: r });
  assert.equal(dayTotal(harvests(rows(() => 2))), 'Total harvests this day: 48');
  assert.equal(dayTotal(harvests(rows(i => i < 14 ? null : 3))), 'Total harvests this day: 30 (10 of 24 hours reported)');
  assert.equal(dayTotal(harvests(rows(() => null))), null);
  assert.equal(dayTotal({ unit: '°C', fields: [{ key: 't', name: 'T' }], rows: [{ t: 4 }] }), null, 'temperatures are not added up');
});
test('harvest chart axes use whole numbers', () => {
  const labels = Array.from({ length: 24 }, (_, i) => `2026-12-05T${String(i).padStart(2, '0')}:00:00`);
  const report = makeReport({ kind: 'ice_production', start: '2026-12-05', end: '2026-12-05', telemetry: [{ device: { device_type: 'device3', device_id: 'ICE', name: 'Ice' }, data: { harvest_analytics: { labels, harvest_count: labels.map((_, i) => i % 7) } } }] });
  const pdf = buildReportPdf(report).internal.pages.flat().join('\n');
  assert.match(pdf, /Total harvests this day: 66/);
  const chart = pdf.slice(pdf.indexOf('Saturday 05 Dec 2026'), pdf.indexOf('(00) Tj'));
  const ticks = [...chart.matchAll(/\(([^()]*)\) Tj/g)].map(m => m[1]).filter(t => /^-?[\d.,\s]+$/.test(t));
  assert.deepEqual(ticks.slice(0, 5), ['0', '2', '4', '6', '8'], 'axis ticks are drawn first');
  assert.deepEqual(ticks.slice(5, 12), ['0', '1', '2', '3', '4', '5', '6'], 'then each bar carries its value');
  assert.ok(ticks.every(t => !t.includes(',')), `non-integer tick: ${ticks.join(' ')}`);
});
test('ice production: plain output title, bar values and the day estimate under harvest charts', async () => {
  const { dayTotal } = await import('../src/lib/reports/reportPdf.js');
  const labels = Array.from({ length: 24 }, (_, i) => `2026-12-05T${String(i).padStart(2, '0')}:00:00`);
  const report = makeReport({ kind: 'ice_production', start: '2026-12-05', end: '2026-12-05', telemetry: [{ device: { device_type: 'device3', device_id: 'ICE', name: 'Ice' }, data: { ice_machine_summary: { ice_kg_per_harvest: 2.5 }, harvest_analytics: { labels, harvest_count: labels.map(() => 2) } } }] });
  const [harvests, output] = report.sections[0].charts;
  assert.equal(output.title, 'Estimated ice output');
  assert.equal(dayTotal({ ...harvests, rows: harvests.rows }), 'Total harvests this day: 48 · Estimated ice output: 120 kg');
  const pdf = buildReportPdf(report).internal.pages.flat().join('\n');
  assert.doesNotMatch(pdf, /by reporting bucket/);
  assert.match(pdf, /Total estimated output this day: 120 kg/);
  assert.ok((pdf.match(/\(5\) Tj/g) || []).length >= 24, 'each 5 kg bar is labelled');
});
