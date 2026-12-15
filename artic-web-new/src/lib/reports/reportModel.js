import { readingCount } from '../telemetry/details.js';
import { gasSections } from './gasReport.js';
// A shared, serializable report snapshot. Missing measurements stay missing.
export const reportGroups = [
  { id: 'operations', title: 'Operations', detail: 'Company-wide activity' },
  { id: 'equipment', title: 'Equipment', detail: 'Readings by equipment type' },
];
export const reportTypes = [
  { id: 'comprehensive_analytics', group: 'operations', title: 'Operations overview', detail: 'Equipment, alerts and maintenance in one report.' },
  { id: 'alerts_summary', group: 'operations', title: 'Alert analysis', detail: 'Alert volume, severity and affected equipment.' },
  { id: 'maintenance_report', group: 'operations', title: 'Maintenance review', detail: 'Workload, completion and upcoming work.' },
  { id: 'device_performance', group: 'equipment', title: 'Equipment performance', detail: 'Refrigeration, temperature, compressor and pressure readings.' },
  { id: 'refrigeration', group: 'equipment', noun: 'refrigeration units', deviceType: 'device1', title: 'Refrigeration', detail: 'Air, coil and drain temperatures, compressor current, pressure and doors.' },
  { id: 'temperature_zones', group: 'equipment', noun: 'zone temperature monitors', deviceType: 'device2', title: 'Temperature zones', detail: 'Temperature trends for each monitored zone.' },
  { id: 'ice_production', group: 'equipment', noun: 'ice machines', deviceType: 'device3', title: 'Ice production', detail: 'Harvests, estimated ice output and operating conditions.' },
  { id: 'compressor', group: 'equipment', noun: 'compressor monitors', deviceType: 'device4', title: 'Compressors', detail: 'Compressor current and running trends.' },
  { id: 'pressure', group: 'equipment', noun: 'pressure monitors', deviceType: 'device6', title: 'Pressure', detail: 'Pressure trends for each sensor.' },
  { id: 'gas_consumption', group: 'equipment', noun: 'gas cylinders', deviceType: 'gas_cylinder', title: 'Gas cylinders', detail: 'Gas used per day, cost, refills and gas remaining.' },
];
// Report kinds built from equipment readings (device-metrics), and the equipment each covers.
export const deviceTypeFor = kind => reportTypes.find(t => t.id === kind)?.deviceType || null;
export const isReadingsKind = kind => kind === 'device_performance' || (!!deviceTypeFor(kind) && kind !== 'gas_consumption');
export function equipmentFor(kind, devices = []) {
  const type = deviceTypeFor(kind);
  if (type) return devices.filter(d => d.device_type === type);
  if (kind === 'device_performance') return devices.filter(d => d.device_type !== 'gas_cylinder');
  return devices;
}
// Saved reports carry the type they were made with, including older and mobile-only types.
const savedTypes = {
  maintenance: 'maintenance_report', maintenance_history: 'maintenance_report',
  temperature_analytics: 'temperature_analysis', compliance_report: 'compliance',
};
const otherTypes = {
  temperature_analysis: { group: 'equipment', title: 'Temperature analysis' },
  energy_consumption: { group: 'equipment', title: 'Power usage' },
  compliance: { group: 'operations', title: 'Operational review' },
};
export function reportTypeOf(id) {
  const key = savedTypes[id] || id;
  const known = reportTypes.find(t => t.id === key) || otherTypes[key];
  return known ? { id: key, group: known.group, title: known.title } : { id: key || 'other', group: 'other', title: key ? label(String(key)) : 'Other' };
}
// Saved reports grouped by type, in the same order as the report types.
export function groupSavedReports(reports) {
  const order = [...reportTypes.map(t => t.id), ...Object.keys(otherTypes)];
  const groups = new Map();
  for (const r of reports) {
    const type = reportTypeOf(r.report_type);
    if (!groups.has(type.id)) groups.set(type.id, { ...type, reports: [] });
    groups.get(type.id).reports.push(r);
  }
  const rank = id => { const i = order.indexOf(id); return i < 0 ? order.length : i; };
  return [...groups.values()].sort((a, b) => rank(a.id) - rank(b.id) || a.title.localeCompare(b.title));
}
export const number = v => (typeof v === 'number' || (typeof v === 'string' && v.trim() !== '')) && Number.isFinite(Number(v)) ? Number(v) : null;
export const fmt = v => number(v) === null ? 'Not available' : number(v).toLocaleString('en-ZA', { maximumFractionDigits: 2 });
const deviceLabels = { device1: 'Refrigeration', device2: 'Multi-zone temperature', device3: 'Ice machine', device4: 'Compressor monitoring', device5: 'Relay controller', device6: 'Pressure monitoring', device7: 'Bottle vetting', gas_cylinder: 'Gas cylinder' };
export const label = key => deviceLabels[key] || key.replaceAll('_', ' ').replace(/([a-z])(\d)/g, '$1 $2').replace(/^./, s => s.toUpperCase());
const array = x => Array.isArray(x) ? x : [];
const fields = pairs => pairs.map(([key, name]) => ({ key, name }));
const chart = (title, unit, rows, pairs, type = 'line', axis = 'label') => ({ title, unit, type, fields: fields(pairs), rows: array(rows).map(r => ({ label: String(r[axis] ?? ''), ...Object.fromEntries(pairs.map(([k]) => [k, number(r[k])])) })) });
const series = (value, pairs) => array(value?.labels).map((v, i) => ({ label: v, ...Object.fromEntries(pairs.map(([k]) => [k, number(value[k]?.[i])])) }));
const numbered = (n, key, name) => Array.from({ length: n }, (_, i) => [key(i + 1), `${name} ${i + 1}`]);
export function telemetryCharts(device, data = {}) {
  const t = device.device_type;
  const result = [];
  const add = (title, unit, source, pairs, type) => result.push(chart(title, unit, series(data[source], pairs), pairs, type));
  if (t === 'device1') {
    add('Temperature trends', '°C', 'temperature_analytics', [['avg_air_temperature', 'Air'], ['avg_coil_temperature', 'Coil'], ['avg_drain_temperature', 'Drain']]);
    add('Compressor current', 'A', 'compressor_analytics', numbered(3, i => `avg_amp_ph${i}`, 'Phase'));
    add('Pressure trends', 'psi', 'pressure_analytics', [['avg_pressure_low', 'Low side'], ['avg_pressure_high', 'High side']]);
    add('Door activity', 'readings', 'door_analytics', [['door_open_count', 'Door open readings']], 'bar');
  } else if (t === 'device2') {
    add('Zone temperature trends', '°C', 'temperature_analytics', numbered(8, i => `zone${i}`, 'Zone'));
  } else if (t === 'device3') {
    add('Temperature trends', '°C', 'temperature_analytics', [['hs_temp', 'High side'], ['ls_temp', 'Low side'], ['ice_temp', 'Ice'], ['air_temp', 'Air']]);
    add('Harvest cycles', 'cycles', 'harvest_analytics', [['harvest_count', 'Harvests']], 'bar');
    add('Water level', '%', 'water_analytics', [['water_level', 'Water level']]);
    add('Current draw', 'A', 'amps_analytics', [['amps', 'Current']]);
  } else if (t === 'device4') {
    result.push(chart('Daily compressor current', 'A', data.daily_data, numbered(8, i => `compressor${i}_avg`, 'Compressor'), 'line', 'date'));
    result.push(chart('Daily compressor power', 'kW', data.daily_data, numbered(8, i => `compressor${i}_power_kw`, 'Compressor'), 'line', 'date'));
  } else if (t === 'device5') {
    for (const offset of [0, 8]) result.push(chart(`Relay duty cycles ${offset + 1}–${offset + 8}`, '%', data.daily_data, numbered(8, i => `relay${i + offset}_duty_cycle`, 'Relay').map(([k], i) => [k, `Relay ${i + offset + 1}`]), 'line', 'date'));
  } else if (t === 'device6') result.push(chart('Daily pressure trends', 'bar', data.daily_data, numbered(8, i => `sensor${i}`, 'Sensor'), 'line', 'date'));
  else if (t === 'device7') {
    result.push(chart('Daily verification', 'scans', data.daily_data, [['scans', 'Scans'], ['verified', 'Verified']], 'bar', 'date'));
    result.push(chart('Bottle movement', 'scans', data.daily_data, [['scans_in', 'Scanned in'], ['scans_out', 'Scanned out']], 'bar', 'date'));
  }
  return readingCount(data) === 0 ? result.map(c => ({ ...c, rows: [] })) : result;
}
const MONTHS_SHORT = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
// "2026-12-05T10:00:00" -> "05 Dec 2026 10:00".
function hourLabel(value) {
  const m = /^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?/.exec(String(value || ''));
  return m ? `${m[3]} ${MONTHS_SHORT[Number(m[2]) - 1] || m[2]} ${m[1]}${m[4] ? ` ${m[4]}:${m[5]}` : ''}` : String(value ?? '');
}
export function iceProductionSummary(data = {}) {
  const source = data.ice_machine_summary || {};
  const noReadings = readingCount(data) === 0;
  const coefficient = number(source.ice_kg_per_harvest);
  const factor = coefficient !== null && coefficient > 0 ? coefficient : null;
  const harvests = number(source.total_harvests);
  const output = number(source.estimated_ice_kg);
  const rows = noReadings ? [] : series(data.harvest_analytics, [['harvest_count','Harvests']]);
  const available = rows.filter(r => number(r.harvest_count) !== null);
  return {factor, harvests: noReadings ? null : harvests,
    estimatedKg: !noReadings && factor !== null && output !== null && output >= 0 ? output : null,
    availableBuckets: available.length, totalBuckets: rows.length,
    activeBuckets: available.filter(r => r.harvest_count > 0).length,
    outputRows: rows.map(r => ({...r, estimated_kg: factor !== null && r.harvest_count !== null && r.harvest_count >= 0 ? r.harvest_count * factor : null}))};
}

// Limits per-equipment rows of an alert or maintenance summary to the chosen
// equipment. Company totals and trends are left as reported (they are not per device).
const PER_DEVICE = ['alerts_by_device', 'recent_active_alerts', 'maintenance_by_device', 'recent_completed', 'upcoming_maintenance', 'overdue_maintenance'];
export function scopeToDevices(source, deviceIds) {
  if (!source || !deviceIds) return source;
  const keep = new Set(deviceIds.map(String));
  return Object.fromEntries(Object.entries(source).map(([k, v]) => [k, PER_DEVICE.includes(k) && Array.isArray(v) ? v.filter(r => keep.has(String(r?.device_id))) : v]));
}

export function chartStatistics(c) {
  return c.fields.map(f => {
    const values = c.rows.map(r => number(r[f.key])).filter(v => v !== null);
    return { name: f.name, count: values.length, min: values.length ? Math.min(...values) : null, max: values.length ? Math.max(...values) : null, mean: values.length ? values.reduce((a, b) => a + b, 0) / values.length : null };
  });
}
// Coverage is relative to the buckets returned by the API, never sensor uptime.
export function chartCoverage(c) {
  return c.fields.map(f => {
    const recorded = c.rows.filter(r => number(r[f.key]) !== null);
    return { name: f.name, recorded: recorded.length, missing: c.rows.length - recorded.length,
      availablePercent: c.rows.length ? recorded.length / c.rows.length * 100 : null,
      first: recorded.length ? number(recorded[0][f.key]) : null,
      latest: recorded.length ? number(recorded.at(-1)[f.key]) : null,
      change: recorded.length >= 2 ? number(recorded.at(-1)[f.key]) - number(recorded[0][f.key]) : null };
  });
}

export function makeReport({ kind, start, end, devices = [], alerts, maintenance, telemetry = [], gas = [], errors = [], company = 'Your operation', generatedBy = '', generatedAt = new Date().toISOString() }) {
  const sections = [];
  const table = (title, heads, rows) => ({ title, heads, rows });
  if (kind === 'comprehensive_analytics') sections.push({ title: 'Equipment snapshot', note: 'Connection status at generation time; this is not historical uptime.', metrics: [['Equipment', devices.length], ['Online now', devices.filter(d => d.is_online === true).length], ['Not online now', devices.filter(d => d.is_online !== true).length]], charts: [chart('Equipment by type', 'devices', [...new Set(devices.map(d => d.device_type))].map(t => ({ label: label(t || 'Unknown'), count: devices.filter(d => d.device_type === t).length })), [['count', 'Devices']], 'bar')], tables: [table('Equipment register', ['Name', 'Device ID', 'Type', 'Connection', 'Location'], devices.map(d => [d.name, d.device_id, label(d.device_type || 'Unknown'), d.is_online === true ? 'Online' : 'Not online', d.location || 'Not set']))] });
  if (alerts) {
    const os = alerts.overall_statistics || {};
    sections.push({ title: 'Alert analysis', note: 'Company-wide alert activity for the selected period.', metrics: [['Total alerts', os.total_alerts], ['Active', os.active_alerts], ['Resolved', os.resolved_alerts], ['Average resolution (min)', os.avg_resolution_time_minutes]], charts: [chart('Alerts over time', 'alerts', alerts.daily_trend, [['total_alerts', 'Total'], ['resolved_alerts', 'Resolved']], 'bar', 'date'), chart('Severity distribution', 'alerts', alerts.alerts_by_severity, [['count', 'Alerts']], 'bar', 'severity')], tables: [table('Alerts by equipment', ['Equipment', 'Total', 'Critical', 'High', 'Active'], array(alerts.alerts_by_device).map(d => [d.device_name || d.device_id, fmt(d.total_alerts), fmt(d.critical_alerts), fmt(d.high_alerts), fmt(d.active_alerts)]))] });
  }
  if (maintenance) {
    const os = maintenance.overall_statistics || {};
    const cost = maintenance.cost_analysis || {};
    const duration = maintenance.duration_analysis || {};
    const overdue = array(maintenance.overdue_maintenance);
    const insights = [];
    if (number(os.overdue_count) !== null) insights.push(`${fmt(os.overdue_count)} work orders reported overdue. Review the attention register for dates and priorities.`);
    if (number(os.completion_rate) !== null) insights.push(`${fmt(os.completion_rate)}% completion rate for the service's selected-period records.`);
    const equipment = array(maintenance.maintenance_by_device).filter(d => number(d.overdue_count) > 0).sort((a,b) => number(b.overdue_count)-number(a.overdue_count));
    if (equipment.length) insights.push(`${equipment[0].device_name || equipment[0].device_id}: ${fmt(equipment[0].overdue_count)} overdue work orders, the highest reported equipment backlog.`);
    sections.push({ title: 'Maintenance review', note: 'Company-wide service activity. Overdue and upcoming registers reflect the API snapshot at generation time; they are not a reconstruction of historical backlog.', insights,
      metrics: [['Work orders', os.total_maintenance], ['Completed', os.completed_count], ['Overdue', os.overdue_count], ['Completion (%)', os.completion_rate]],
      charts: [chart('Monthly maintenance activity', 'work orders', maintenance.monthly_trend, [['count', 'Total'], ['completed', 'Completed']], 'bar', 'month'), chart('Work by category', 'work orders', maintenance.maintenance_by_type, [['count', 'Total'], ['completed', 'Completed']], 'bar', 'maintenance_type'), chart('Work by priority', 'work orders', maintenance.maintenance_by_priority, [['count', 'Work orders']], 'bar', 'priority'), chart('Equipment workload', 'work orders', maintenance.maintenance_by_device, [['maintenance_count', 'Total'], ['completed_count', 'Completed'], ['overdue_count', 'Overdue']], 'bar', 'device_name')],
      tables: [table('Attention register: overdue work', ['Equipment', 'Work', 'Scheduled', 'Priority', 'Days overdue'], [...overdue].sort((a,b) => (number(b.days_overdue) ?? -1)-(number(a.days_overdue) ?? -1)).map(d => [d.device_name, d.maintenance_type, d.scheduled_date, d.priority, fmt(d.days_overdue)])), table('Upcoming maintenance', ['Equipment', 'Work', 'Scheduled', 'Priority'], array(maintenance.upcoming_maintenance).map(d => [d.device_name, d.maintenance_type, d.scheduled_date, d.priority])), table('Recent completed work', ['Equipment', 'Work', 'Completed', 'Hours', 'Actual cost (ZAR)', 'Outcome'], array(maintenance.recent_completed).map(d => [d.device_name, d.maintenance_type, d.actual_end_date, fmt(d.actual_duration_hours), fmt(d.actual_cost), d.outcome]))] });
    sections.push({ title: 'Maintenance costs and effort', note: 'Recorded costs in ZAR. Missing costs remain unavailable. Aggregate estimated and actual totals may cover different work orders; compare them only after confirming cost coverage.',
      insights: [number(cost.over_budget_count) !== null ? `${fmt(cost.over_budget_count)} work orders reported over budget.` : 'The source did not provide an over-budget count.', 'These are recorded service costs, not invoices or an estimate of equipment downtime.'],
      metrics: [['Estimated cost (ZAR)', cost.total_estimated_cost], ['Actual cost (ZAR)', cost.total_actual_cost], ['Reported variance (ZAR)', cost.total_cost_variance], ['Hours recorded', duration.total_hours_spent]],
      charts: [chart('Recorded service costs', 'ZAR', [{label:'Estimated',cost:cost.total_estimated_cost},{label:'Actual',cost:cost.total_actual_cost}], [['cost','Recorded cost']], 'bar'), chart('Average job duration', 'hours', [{label:'Estimated',hours:duration.avg_estimated_duration},{label:'Actual',hours:duration.avg_actual_duration}], [['hours','Average duration']], 'bar')],
      tables: [table('Cost by equipment', ['Equipment','Work orders','Average cost (ZAR)'], array(maintenance.maintenance_by_device).map(d=>[d.device_name,fmt(d.maintenance_count),fmt(d.avg_cost)]))] });
  }
  for (const { device, data } of telemetry) {
    if (deviceTypeFor(kind) && device.device_type !== deviceTypeFor(kind)) continue;
    const metrics = [['Recorded readings', readingCount(data)]];
    const ice = device.device_type === 'device3' ? iceProductionSummary(data) : null;
    if (ice) metrics.push(['Harvest cycles', ice.harvests], ['Estimated ice (kg)', ice.estimatedKg], ['Configured kg / harvest', ice.factor]);
    const charts = telemetryCharts(device, data);
    // Lets the PDF state a day's estimated output under the harvest chart.
    if (ice?.factor) charts.filter(c => c.unit === 'cycles').forEach(c => { c.kgPerHarvest = ice.factor; });
    if (kind === 'ice_production' && ice) {
      const harvestChart = charts.splice(1, 1)[0];
      charts.unshift(harvestChart, chart('Estimated ice output', 'kg', ice.outputRows, [['estimated_kg', 'Estimated output']], 'bar'));
      metrics.push(['Hours with data', ice.availableBuckets], ['Hours with ice harvests', ice.activeBuckets]);
    }
    const coverage = charts.flatMap(chartCoverage);
    const missingChannels = coverage.filter(c => c.recorded === 0);
    const incompleteChannels = coverage.filter(c => c.recorded > 0 && c.missing > 0);
    const tables = [];
    const insights = [
      `${coverage.filter(c => c.recorded > 0).length} of ${coverage.length} supported channels contain recorded values in this snapshot.`,
      ...(missingChannels.length ? [`${missingChannels.length} channels have no recorded values; blank channels are not healthy or zero readings.`] : []),
      ...(incompleteChannels.length ? [`${incompleteChannels.length} channels have gaps in their readings. Gaps remain visible in the charts.`] : []),
    ];
    if (ice && kind === 'ice_production') {
      insights.unshift(ice.factor === null ? 'Set kilograms per harvest in the device setup to enable estimated ice output. Harvest counts remain available.' : `Estimated output uses ${fmt(ice.factor)} kg per harvest saved with this report. This setting applies to the whole period; it is not a measured or historical batch weight.`);
      insights.push(`Harvest data was recorded for ${ice.availableBuckets} of ${ice.totalBuckets} hours; ice was harvested in ${ice.activeBuckets} of them. Hours without data are not zero production.`);
      const source = data.ice_machine_summary || {};
      tables.push(table('Operating ranges from the recorded summary', ['Channel', 'Minimum', 'Mean', 'Maximum', 'Unit'], [
        ['high_side_temp','High side','°C'],['low_side_temp','Low side','°C'],['ice_temp','Ice','°C'],['air_temp','Air','°C'],['water_level','Water level','%'],['amps','Current','A']
      ].map(([key,name,unit]) => [name,...['min','avg','max'].map(stat => fmt(readingCount(data) === 0 ? null : source[key]?.[stat])),unit])));
      const peak = ice.outputRows.filter(r => number(r.harvest_count) !== null).reduce((best,r) => best === null || r.harvest_count > best.harvest_count ? r : best,null);
      if (peak && peak.harvest_count > 0) insights.push(`Busiest hour: ${hourLabel(peak.label)}, ${fmt(peak.harvest_count)} harvests.`);
    }
    sections.push({ title: device.name || device.device_id, insights, note: `${device.device_id} · ${label(device.device_type)}. ${device.device_type === 'device3' ? 'Ice output uses the current kg-per-harvest setting; actual batch weight may vary.' : 'Charts show recorded readings; gaps are not zero readings.'}`, metrics, charts, tables });
  }
  if (kind === 'gas_consumption') sections.push(...gasSections(gas, { start, end, now: new Date(generatedAt) }));
  return { version: 1, kind, title: reportTypes.find(t => t.id === kind)?.title || 'Operations report', start, end, company, generatedBy, generatedAt, devices: devices.map(d => d.device_id), errors, sections };
}

// Re-export a historical snapshot without fetching today's readings or changing its period.
export function storedReport(record, devices = []) {
  const data = record.report_data || {};
  if (data.report_snapshot?.version === 1 && Array.isArray(data.report_snapshot.sections)) return data.report_snapshot;
  const kind = data.summary?.report_kind === 'ice_production' ? 'ice_production' : reportTypeOf(record.report_type).id;
  const common = { kind, start: String(record.start_date || '').slice(0, 10), end: String(record.end_date || '').slice(0, 10), generatedAt: record.generated_at || record.created_at || new Date().toISOString(), generatedBy: record.generated_by, company: record.business_name || 'Saved report', errors: [] };
  if (kind === 'gas_consumption' && Array.isArray(data.gas_report?.cylinders)) return makeReport({ ...common, gas: data.gas_report.cylinders });
  if (kind === 'alerts_summary') return makeReport({ ...common, alerts: data });
  if (kind === 'maintenance_report') return makeReport({ ...common, maintenance: data });
  if (isReadingsKind(kind)) {
    const report = makeReport({ ...common, telemetry: array(data.devices).filter(d => d.analytics && Object.keys(d.analytics).length).map(d => {
      const a = d.analytics;
      const known = devices.find(x => x.device_id === d.device_id);
      const type = a.device_type || known?.device_type || (a.ice_machine_summary ? 'device3' : a.zone_summary ? 'device2' : a.enhanced_temperature_analytics ? 'device1' : 'unknown');
      return { device: { name: d.device_name, device_id: d.device_id, device_type: type }, data: a };
    }) });
    for (const d of array(data.devices)) {
      if (d.data_error) report.errors.push(`${d.device_name || d.device_id}: ${d.data_error}`);
      if (!d.analytics || !Object.keys(d.analytics).length) report.sections.push({ title: d.device_name || d.device_id, note: 'This older report contains summary values only. Historical chart measurements were not saved.', metrics: [['Average temperature (°C)', d.avg_temperature], ['Minimum temperature (°C)', d.min_temperature], ['Maximum temperature (°C)', d.max_temperature]], charts: [], tables: [] });
    }
    return report;
  }
  if (kind === 'temperature_analysis') {
    const report = makeReport(common); report.title = 'Temperature analysis';
    report.sections = array(data.devices).map(d => ({ title: d.device_name || d.device_id, note: 'Historical temperature statistics from the saved report.', metrics: [['Recorded readings', d.total_readings], ['Average (°C)', d.avg_temperature], ['Minimum (°C)', d.min_temperature], ['Maximum (°C)', d.max_temperature]], charts: [chart('Daily temperatures', '°C', number(d.total_readings) === 0 ? [] : d.daily_trends, [['average_temperature', 'Average'], ['min_temperature', 'Minimum'], ['max_temperature', 'Maximum']], 'line', 'date')], tables: [] }));
    return report;
  }
  throw new Error('This older report has no compatible saved chart data. Create a new report for its period.');
}
