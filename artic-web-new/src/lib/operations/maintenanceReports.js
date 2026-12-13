import { jsPDF } from 'jspdf';
import autoTableModule from 'jspdf-autotable';
const autoTable = typeof autoTableModule === 'function' ? autoTableModule : autoTableModule.default;

const navy = [34, 43, 69], teal = [19, 133, 117], muted = [98, 117, 131], amber = [176, 91, 27];
export const reportNumber = (v) => v == null || typeof v === 'boolean' || String(v).trim() === '' || !Number.isFinite(Number(v)) ? null : Number(v);
const text = (v) => v == null || String(v).trim() === '' ? 'Not recorded' : Array.isArray(v) ? v.map(text).join('\n') : String(v);
const money = (v) => reportNumber(v) == null ? 'Not recorded' : `R ${reportNumber(v).toFixed(2)}`;
const nested = (r, k, child) => text(typeof r[k] === 'object' && r[k] ? (r[k][child] || (child === 'full_name' ? r[k].username : null)) : r[k]);
const dateValue = (v) => { if (!v) return null; const d = new Date(/^\d{4}-\d{2}-\d{2}$/.test(String(v)) ? `${v}T00:00:00` : v); return Number.isNaN(d.getTime()) ? null : d; };
const date = (v) => dateValue(v)?.toLocaleString('en-GB') ?? 'Not recorded';
const status = (r) => String(r.status ?? '').toLowerCase().trim();
const isOpen = (r) => ['scheduled', 'in_progress', 'overdue', 'pending'].includes(status(r));
const knownStatus = (r) => isOpen(r) || ['completed', 'cancelled'].includes(status(r));
const assigned = (r) => typeof r.assigned_to === 'object' && r.assigned_to ? Boolean(r.assigned_to.id || r.assigned_to.full_name || r.assigned_to.username) : Boolean(r.assigned_to);
const itemsOf = (r) => Array.isArray(r.checklist_items) ? r.checklist_items.filter(i => i && typeof i === 'object') : [];
export const maintenanceFinding = (o) => text(o.text ?? o.description);
export const maintenanceSeverity = (o) => o.is_critical === true ? 'Critical' : o.severity ? text(o.severity) : o.is_critical === false ? 'Not flagged critical' : 'Not recorded';
export function countMaintenance(rows, field) {
  const result = new Map();
  for (const row of rows) { const key = text(row[field]).replaceAll('_', ' '); result.set(key, (result.get(key) ?? 0) + 1); }
  return [...result.entries()];
}
export function maintenanceSummary(rows) {
  const costs = rows.map(r => reportNumber(r.actual_cost)).filter(v => v !== null);
  return { count: rows.length, completed: rows.filter(r => status(r) === 'completed').length,
    cost: costs.length ? costs.reduce((a, b) => a + b, 0) : null, costCount: costs.length };
}
export function maintenanceInsights(rows, generatedAt = new Date()) {
  const open = rows.filter(isOpen), overdue = open.filter(r => dateValue(r.scheduled_date) && dateValue(r.scheduled_date) < generatedAt);
  const paired = rows.filter(r => reportNumber(r.actual_cost) !== null && reportNumber(r.estimated_cost) !== null);
  const supplied = rows.filter(r => Array.isArray(r.checklist_items)), items = supplied.flatMap(itemsOf);
  const ages = [['Under 1 day', 0], ['1-7 days', 0], ['8-30 days', 0], ['31+ days', 0]];
  for (const r of overdue) { const days = Math.floor((generatedAt - dateValue(r.scheduled_date)) / 86400000); ages[days < 1 ? 0 : days <= 7 ? 1 : days <= 30 ? 2 : 3][1]++; }
  const equipment = new Map();
  for (const r of rows) {
    const label = nested(r, 'device', 'name'), identity = typeof r.device === 'object' && r.device ? (r.device.id ?? r.device.device_id ?? label) : (r.device ?? label);
    const key = String(identity), current = equipment.get(key) ?? { label: r.device?.device_id ? `${label} (${r.device.device_id})` : r.device?.id ? `${label} (#${r.device.id})` : label, count: 0 };
    current.count++; equipment.set(key, current);
  }
  const workload = [...equipment.values()].sort((a, b) => b.count - a.count).map(e => [e.label, e.count]);
  const equipmentChart = workload.slice(0, 8); if (workload.length > 8) equipmentChart.push(['Other equipment', workload.slice(8).reduce((sum, e) => sum + e[1], 0)]);
  const priority = { emergency: 0, critical: 1, high: 2, normal: 3, low: 4 };
  const attention = rows.filter(r => isOpen(r) || !knownStatus(r) || r.outcome === 'needs_follow_up' || itemsOf(r).some(i => i.is_critical === true && i.is_completed !== true)).sort((a, b) => {
    const da = dateValue(a.scheduled_date), db = dateValue(b.scheduled_date);
    return Number(Boolean(db && db < generatedAt)) - Number(Boolean(da && da < generatedAt)) || (priority[a.priority] ?? 5) - (priority[b.priority] ?? 5) || (da?.getTime() ?? Infinity) - (db?.getTime() ?? Infinity);
  });
  return { ...maintenanceSummary(rows), open: open.length, cancelled: rows.filter(r => status(r) === 'cancelled').length,
    unknownStatus: rows.filter(r => !knownStatus(r)).length, overdue: overdue.length,
    unscheduledOpen: open.filter(r => !dateValue(r.scheduled_date)).length, unassigned: open.filter(r => !assigned(r)).length,
    urgentOpen: open.filter(r => ['high', 'critical', 'emergency'].includes(r.priority)).length,
    pairedCount: paired.length, pairedEstimated: paired.reduce((s, r) => s + reportNumber(r.estimated_cost), 0), pairedActual: paired.reduce((s, r) => s + reportNumber(r.actual_cost), 0),
    estimatedCount: rows.filter(r => reportNumber(r.estimated_cost) !== null).length,
    checklistRecordCount: supplied.length, checklistCount: items.length, checklistComplete: items.filter(i => i.is_completed === true).length,
    criticalPending: items.filter(i => i.is_critical === true && i.is_completed !== true).length, ages, equipmentChart, attention };
}
export function maintenanceAttentionReason(r, at) {
  const notes = [];
  if (!knownStatus(r)) notes.push('Confirm status');
  if (isOpen(r) && dateValue(r.scheduled_date) && dateValue(r.scheduled_date) < at) notes.push('Past scheduled time');
  if (isOpen(r) && !dateValue(r.scheduled_date)) notes.push('Schedule missing');
  if (isOpen(r) && !assigned(r)) notes.push('Assign owner');
  const critical = itemsOf(r).filter(i => i.is_critical === true && i.is_completed !== true).length;
  if (critical) notes.push(`${critical} critical checklist item(s) pending`);
  if (r.outcome === 'needs_follow_up') notes.push('Follow-up recorded');
  return notes.length ? notes.join('; ') : 'Track scheduled work';
}

// Snapshot analytics describe returned records; they are not asset uptime or an SLA assessment.
export function buildMaintenancePdf({ record, observations = [], records = [], year, month, generatedAt = new Date() }) {
  const doc = new jsPDF({ unit: 'pt', format: 'a4' });
  const W = doc.internal.pageSize.getWidth(), H = doc.internal.pageSize.getHeight(), width = W - 76;
  let y = 85;
  const room = (h) => { if (y + h > H - 48) { doc.addPage(); y = 78; } };
  const newPage = () => { doc.addPage(); y = 78; };
  const write = (value, size = 10, color = navy) => {
    doc.setFont('helvetica', 'normal'); doc.setFontSize(size); doc.setTextColor(...color);
    const lines = doc.splitTextToSize(String(value), width);
    for (const line of lines) { room(size + 7); doc.text(line, 38, y); y += size + 5; }
  };
  const heading = (title) => { room(95); y += 15; doc.setFont('helvetica', 'bold'); doc.setFontSize(15); doc.setTextColor(...navy); doc.text(title, 38, y); y += 22; };
  const table = (head, body) => {
    if (!body.length) { write('No records in this section.', 9, muted); return; }
    autoTable(doc, { startY: y, head: [head], body, margin: { top: 78, bottom: 48, left: 38, right: 38 },
      styles: { font: 'helvetica', fontSize: 9, cellPadding: 7, overflow: 'linebreak' },
      headStyles: { fillColor: navy, textColor: [255, 255, 255] }, alternateRowStyles: { fillColor: [243, 246, 248] }, rowPageBreak: 'avoid' });
    y = doc.lastAutoTable.finalY + 12;
  };
  const bars = (entries, monetary = false, color = teal) => {
    if (!entries.length) { write('No recorded values available for this chart.', 9, muted); return; }
    const max = Math.max(0, ...entries.map(e => e[1]));
    for (const [label, value] of entries) {
      doc.setFont('helvetica', 'normal'); doc.setFontSize(9);
      const labelLines = doc.splitTextToSize(label, 150), rowHeight = Math.max(29, labelLines.length * 12 + 8);
      room(rowHeight); doc.setFont('helvetica', 'normal'); doc.setFontSize(9); doc.setTextColor(...navy); doc.text(labelLines, 38, y + 10);
      doc.setFillColor(243, 246, 248); doc.rect(200, y, 220, 13, 'F');
      if (max > 0 && value > 0) { doc.setFillColor(...color); doc.rect(200, y, 220 * value / max, 13, 'F'); }
      doc.text(monetary ? money(value) : String(value), 430, y + 10); y += rowHeight;
    }
  };
  const activityChart = (entries) => {
    if (!entries.length) { write('No scheduled dates recorded.',9,muted); return; }
    room(185); const left=66, top=y+6, height=120, chartW=width-35;
    const max=Math.max(1,...entries.map(e=>e[1])), step=chartW/entries.length, ticks=Math.min(3,max), axisMax=Math.ceil(max/ticks)*ticks;
    doc.setFont('helvetica','normal'); doc.setFontSize(8);
    for (let i=0;i<=ticks;i++) { const py=top+height-height*i/ticks; doc.setDrawColor(220,228,233); doc.setLineWidth(.5); doc.line(left,py,left+chartW,py); doc.setTextColor(...muted); doc.text((axisMax*i/ticks).toString(),left-8,py+3,{align:'right'}); }
    entries.forEach(([label,value],i)=>{ const bh=height*value/axisMax; doc.setFillColor(...teal); if (bh>0) doc.rect(left+i*step+step*.18,top+height-bh,step*.64,bh,'F'); if(i%Math.max(1,Math.ceil(entries.length/6))===0 || i===entries.length-1) { doc.setTextColor(...muted); doc.text(label.slice(5),left+(i+.5)*step,top+height+15,{align:'center'}); } });
    y=top+height+35; write('Scheduled date (month-day) | Activity count',8,muted);
  };
  const metrics = (entries) => {
    room(77); const col = width / entries.length;
    entries.forEach(([label, value], i) => {
      const x = 38 + col * i; doc.setFillColor(243, 246, 248); doc.rect(x, y, col - 7, 63, 'F');
      doc.setFontSize(22); doc.setFont('helvetica', 'bold'); doc.setTextColor(...navy); doc.text(String(value), x + 10, y + 26);
      doc.setFontSize(9); doc.setFont('helvetica', 'normal'); doc.setTextColor(...muted); doc.text(label, x + 10, y + 47);
    }); y += 77;
  };
  doc.setFont('helvetica', 'bold'); doc.setFontSize(25); doc.setTextColor(...navy);
  doc.text(record ? 'Maintenance activity' : 'Monthly maintenance review', 38, y); y += 25;
  write(record ? `${nested(record, 'device', 'name')} | Record ${text(record.id)}` : new Date(year, month - 1).toLocaleString('en-GB', { month: 'long', year: 'numeric' }), 10, muted);
  write(`Status snapshot: ${date(generatedAt)}. Times are local.`, 9, muted);
  if (record) {
    const items = itemsOf(record), completed = items.filter(i => i.is_completed === true).length;
    const critical = observations.filter(o => maintenanceSeverity(o).toLowerCase() === 'critical').length;
    heading('Service summary');
    metrics([['Checklist complete', items.length ? `${completed}/${items.length}` : 'N/A'], ['Observations', observations.length], ['Critical findings', critical]]);
    write(`Status: ${text(record.status_display ?? record.status)}. Priority: ${text(record.priority)}.`, 10);
    if (isOpen(record) || !knownStatus(record) || record.outcome === 'needs_follow_up' || items.some(i => i.is_critical === true && i.is_completed !== true)) write(maintenanceAttentionReason(record, generatedAt), 10, amber);
    heading('Work order');
    table(['Field', 'Recorded value'], [
      ['Equipment ID', nested(record, 'device', 'device_id')], ['Location', nested(record, 'device', 'location')], ['Type', nested(record, 'maintenance_type', 'name')],
      ['Assigned to', nested(record, 'assigned_to', 'full_name')], ['Performed by', nested(record, 'performed_by', 'full_name')],
      ['Scheduled', date(record.scheduled_date)], ['Started', date(record.actual_start_date)], ['Completed', date(record.actual_end_date)],
      ['Duration (hours)', text(record.actual_duration_hours)], ['Next maintenance', date(record.next_maintenance_date ?? record.next_scheduled_date)],
    ]);
    newPage(); heading('Cost comparison (ZAR)');
    const estimated = reportNumber(record.estimated_cost), actual = reportNumber(record.actual_cost);
    bars([['Estimated', estimated], ['Actual', actual]].filter(e => e[1] !== null), true);
    write(estimated === null || actual === null ? 'Variance unavailable until estimated and actual costs are recorded.' : `Variance: ${money(actual - estimated)}${estimated === 0 ? ' (percentage unavailable for a zero estimate)' : ` (${((actual - estimated) / Math.abs(estimated) * 100).toFixed(1)}%)`}.`, 9, muted);
    heading('Checklist completion');
    bars(items.length ? [['Completed', completed], ['Pending', items.length - completed]] : []);
    table(['Checklist item', 'Status / importance', 'Notes'], items.map(i => [text(i.description ?? i.item_description ?? i.item), `${i.is_completed === true ? 'Completed' : 'Pending'}${i.is_critical === true ? ' / Critical' : ''}`, text(i.notes)]));
    heading('Findings'); bars(countMaintenance(observations.map(o => ({level: maintenanceSeverity(o)})), 'level'), false, amber);
    table(['Category / recorded', 'Classification', 'Observation'], observations.map(o => [`${text(o.category)}\n${date(o.created_at)}`, maintenanceSeverity(o), maintenanceFinding(o)]));
    const before = Array.isArray(record.before_photos) ? record.before_photos.length : 'Not supplied', after = Array.isArray(record.after_photos) ? record.after_photos.length : 'Not supplied';
    const evidenceRows = observations.filter(o => Array.isArray(o.images));
    heading('Evidence inventory');
    table(['Evidence', 'Available in record'], [['Before photos', before], ['After photos', after], ['Observation attachments', `${evidenceRows.reduce((n, o) => n + o.images.length, 0)} attachments; lists supplied for ${evidenceRows.length}/${observations.length} observations`]]);
    write('Attachment counts describe the returned record. Images remain in the maintenance record; their presence does not verify the work.', 9, muted);
    const sections = { 'Work description': record.work_description ?? record.description, 'Work performed': record.work_performed, 'Issues found': record.issues_found, 'Resolution': record.resolution_notes, 'Outcome': record.outcome, 'Recommendations': record.recommendations, 'Notes': record.notes, 'Parts used': record.parts_used, 'Materials used': record.materials_used, 'Safety precautions': record.safety_precautions, 'Compliance notes': record.compliance_notes, 'External contractor': record.external_contractor, 'Contractor contact': record.contractor_contact };
    for (const [title, value] of Object.entries(sections)) if (value != null && String(value).trim()) { heading(title); write(text(value)); }
    write('Recorded maintenance information only. This report does not certify equipment safety or compliance.', 9, muted);
  } else {
    const s = maintenanceInsights(records, generatedAt);
    heading('Service overview');
    metrics([['Activities', s.count], ['Completed', s.completed], ['Open', s.open], ['Past scheduled', s.overdue]]);
    write(records.length ? `${s.urgentOpen} open high/critical/emergency jobs; ${s.unassigned} open jobs without an assigned owner. ${s.cancelled} cancelled; ${s.unknownStatus} with unknown status.` : 'No maintenance activities were returned for this month. Choose another month or schedule maintenance to start a service history.', 10);
    write(`Open and past-scheduled counts use the export snapshot above, not month-end status. Only known open statuses are included. ${s.unscheduledOpen} open jobs have no valid scheduled date.`, 9, muted);
    if (records.length) {
      heading('Work by status'); bars(countMaintenance(records, 'status'));
      heading('Open work past its scheduled time'); bars(s.ages, false, amber);
      write('Age measures elapsed time since the scheduled timestamp. It is not downtime, a missed SLA or proof that work was not performed.', 9, muted);
      newPage(); heading('Cost and documentation');
      table(['Recorded actual cost', 'Cost coverage', 'Checklist items complete'], [[money(s.cost), `${s.costCount} / ${s.count} activities`, s.checklistCount ? `${s.checklistComplete} / ${s.checklistCount}` : 'No items supplied']]);
      write(`Estimated cost supplied on ${s.estimatedCount} activities. Checklist data supplied on ${s.checklistRecordCount} of ${s.count}; ${s.criticalPending} critical items remain unchecked in supplied lists. Missing data is not treated as zero.`, 9, muted);
      heading('Comparable cost variance');
      bars(s.pairedCount ? [['Matched estimates', s.pairedEstimated], ['Matched actuals', s.pairedActual]] : [], true);
      write(s.pairedCount ? `${s.pairedCount} activities have both costs recorded. Variance: ${money(s.pairedActual - s.pairedEstimated)}${s.pairedEstimated === 0 ? '; percentage unavailable for zero estimate.' : ` (${((s.pairedActual - s.pairedEstimated) / Math.abs(s.pairedEstimated) * 100).toFixed(1)}%).`}` : 'No activities have both estimated and actual cost. A comparable variance cannot yet be calculated.', 9, muted);
      heading('Work by priority'); bars(countMaintenance(records, 'priority'));
      newPage(); heading('Equipment workload'); bars(s.equipmentChart);
      write('Activities per equipment item; top eight shown individually. Workload counts do not measure reliability or failure rates.', 9, muted);
      heading('Scheduled activity');
      const dates = new Map(); for (const r of records) { const d = dateValue(r.scheduled_date); if (!d) continue; const key = `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`; dates.set(key, (dates.get(key) ?? 0) + 1); }
      activityChart([...dates.entries()].sort(([a], [b]) => a.localeCompare(b)));
      write('Counts by scheduled date; missing dates excluded. This is not a completion timeline.', 9, muted);
      newPage(); heading('Attention register');
      write('Open work, unknown statuses, recorded follow-ups and unchecked critical checklist items. Past-scheduled work is listed first, then priority; these are review prompts, not automatic equipment actions.', 9, muted);
      table(['Record / equipment', 'Scheduled / priority', 'Owner', 'Attention'], s.attention.map(r => [`#${text(r.id)}\n${nested(r,'device','name')}`, `${date(r.scheduled_date)}\n${text(r.priority)}`, nested(r,'assigned_to','full_name'), maintenanceAttentionReason(r, generatedAt)]));
      newPage(); heading('Complete activity register');
      table(['Scheduled', 'Equipment / record', 'Work type', 'Owner', 'Status', 'Actual cost (ZAR)'], records.map(r => [date(r.scheduled_date), `${nested(r, 'device', 'name')}\n#${text(r.id)}`, nested(r, 'maintenance_type', 'name'), nested(r, r.performed_by ? 'performed_by' : 'assigned_to', 'full_name'), text(r.status_display ?? r.status), money(r.actual_cost)]));
    }
    write(`Coverage: ${records.length} returned activities. The report describes this dataset; it does not establish complete company-wide history, asset uptime or certification.`, 9, muted);
  }
  const pages = doc.getNumberOfPages();
  for (let page = 1; page <= pages; page++) {
    doc.setPage(page); doc.setTextColor(...navy); doc.setFontSize(15); doc.setFont('helvetica', 'bold'); doc.text('Artic Sentinel', 38, 35);
    doc.setFont('helvetica', 'normal'); doc.setFontSize(9); doc.setTextColor(...muted); doc.text('Maintenance intelligence', W - 38, 35, { align: 'right' });
    doc.setDrawColor(...teal); doc.setLineWidth(2); doc.line(38, 49, W - 38, 49);
    doc.setFontSize(8); doc.text(`Generated ${generatedAt.toLocaleString('en-GB')} | Times local`, 38, H - 25); doc.text(`${page} / ${pages}`, W - 38, H - 25, { align: 'right' });
  }
  return doc;
}
export function downloadMaintenancePdf(input) {
  const doc = buildMaintenancePdf(input);
  doc.save(input.record ? `maintenance-${input.record.id}.pdf` : `maintenance-${input.year}-${input.month}.pdf`);
}
