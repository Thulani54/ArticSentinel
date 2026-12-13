import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api';
import { useAuth } from '../auth';
import { useDevices } from '../useDevices';
import { Empty, Panel, Spinner } from '../components/bits';
import { TrendChart } from '../components/PerformanceCharts';
import { dateWindow } from '../lib/telemetry/details';
import { chartStatistics, chartCoverage, fmt, groupSavedReports, makeReport, reportGroups, reportTypes, reportTypeOf, scopeToDevices, storedReport } from '../lib/reports/reportModel';
import { gasHistoryDays, gasPayload } from '../lib/reports/gasReport';
import { liveData } from '../lib/gas/gasLiveData';
import './Reports.css';

async function pool(items, run, concurrency = 3) {
  const result = new Array(items.length); let cursor = 0;
  await Promise.all(Array.from({ length: Math.min(concurrency, items.length) }, async () => {
    while (cursor < items.length) { const i = cursor++; try { result[i] = { value: await run(items[i]) }; } catch (error) { result[i] = { error }; } }
  })); return result;
}
const HISTORY_PREVIEW = 5;
const datesValid = ({ start, end }) => /^\d{4}-\d{2}-\d{2}$/.test(start) && /^\d{4}-\d{2}-\d{2}$/.test(end) && start <= end && (new Date(end) - new Date(start)) / 86400000 < 366;

export default function Reports() {
  const { token, business, user } = useAuth();
  const { devices, error: devicesError, refresh: refreshDevices } = useDevices();
  const [kind, setKind] = useState('comprehensive_analytics');
  const [dates, setDates] = useState(() => dateWindow(30));
  const [picked, setPicked] = useState(null); // null = all equipment for the report type
  const [format, setFormat] = useState('pdf');
  const [report, setReport] = useState(null);
  const [reportScope, setReportScope] = useState('');
  const [busy, setBusy] = useState(false), [exporting, setExporting] = useState(false);
  const [error, setError] = useState(''), [notice, setNotice] = useState('');
  const [history, setHistory] = useState(null), [historyError, setHistoryError] = useState('');
  const [historyScope, setHistoryScope] = useState('');
  const [historyDownload, setHistoryDownload] = useState('');
  const [query, setQuery] = useState(''), [includeData, setIncludeData] = useState(false);
  const [expanded, setExpanded] = useState([]); // history groups showing every report
  const generation = useRef(0);
  const bid = business.business_uid;
  const scope = useRef(''); scope.current = `${bid}:${token}`;
  const visibleHistory = historyScope === scope.current ? history : null;
  const configKey = JSON.stringify([bid, kind, dates, picked ? [...picked].sort() : 'all']);
  const [builtKey, setBuiltKey] = useState('');
  const scopedReport = reportScope === scope.current ? report : null;
  const stale = scopedReport && configKey !== builtKey;
  const equipment = (devices || []).filter(d => kind === 'ice_production' ? d.device_type === 'device3' : kind === 'gas_consumption' ? d.device_type === 'gas_cylinder' : kind === 'device_performance' ? d.device_type !== 'gas_cylinder' : true);
  const perEquipment = ['device_performance', 'ice_production', 'gas_consumption'].includes(kind);
  const chosen = equipment.filter(d => !picked || picked.includes(String(d.id)));
  const togglePick = id => setPicked(p => { const cur = p || equipment.map(d => String(d.id)); const next = cur.includes(id) ? cur.filter(x => x !== id) : [...cur, id]; return next.length === equipment.length ? null : next; });
  const [source, setSource] = useState(null); // platform-neutral data saved with the report (gas)
  async function loadHistory() {
    setHistoryError('');
    const requestScope = scope.current;
    setHistory(null);
    try { const h = await api.get(`/reports/history/${encodeURIComponent(bid)}/?limit=200`, token); if (requestScope === scope.current) { setHistory(h.reports || []); setHistoryScope(requestScope); } }
    catch (e) { if (requestScope === scope.current) { setHistoryError(e.message); setHistory([]); setHistoryScope(requestScope); } }
  }
  useEffect(() => {
    generation.current++;
    setBusy(false);
    setReport(null);
    setSource(null);
    setReportScope('');
    setBuiltKey('');
    setHistory(null);
    setHistoryScope('');
    setHistoryError('');
    setPicked(null);
    loadHistory();
    return () => { generation.current++; };
  }, [token, bid]);
  async function preview() {
    if (!datesValid(dates)) { setError('Choose a valid date range of up to 366 days.'); return; }
    const current = ++generation.current;
    setBusy(true); setError(''); setNotice('');
    const snapshotKey = configKey;
    const requestScope = scope.current;
    const selected = chosen;
    const subset = picked ? selected.map(d => d.device_id) : null;
    try {
      const params = new URLSearchParams({ business_id: bid, start_date: dates.start, end_date: dates.end });
      const wantsAlerts = ['comprehensive_analytics', 'alerts_summary'].includes(kind);
      const wantsMaintenance = ['comprehensive_analytics', 'maintenance_report'].includes(kind);
      const sources = await Promise.allSettled([
        wantsAlerts ? api.get(`/alerts/summary/?${params}`, token).then(a => scopeToDevices(a, subset)) : null,
        wantsMaintenance ? api.get(`/maintenance/report/?${params}`, token).then(m => scopeToDevices(m, subset)) : null,
      ]);
      const errors = [];
      sources.forEach((s, i) => { if (s.status === 'rejected') errors.push(`${i === 0 ? 'Alert' : 'Maintenance'} data could not be loaded: ${s.reason.message}`); });
      const telemetry = [], gas = [];
      if (kind === 'gas_consumption') {
        const days = gasHistoryDays(dates.start);
        if (days > 400) throw new Error('Gas readings are kept for 400 days. Choose a start date within that time.');
        const rows = await pool(selected, device => api.post('/gas/readings/', { business_id: bid, device_id: device.id, days }, token));
        rows.forEach((r, i) => r.error ? errors.push(`${selected[i].name}: gas readings could not be loaded (${r.error.message}).`) : gas.push(gasPayload(selected[i], liveData(r.value))));
      }
      if (['device_performance', 'ice_production'].includes(kind)) {
        const rows = await pool(selected, device => api.get(`/device-metrics/?${new URLSearchParams({ device_id: device.device_id, company_id: bid, start_date: new Date(`${dates.start}T00:00:00`).toISOString(), end_date: new Date(`${dates.end}T23:59:59.999`).toISOString() })}`, token));
        rows.forEach((r, i) => r.error ? errors.push(`${selected[i].name}: telemetry could not be loaded (${r.error.message}).`) : telemetry.push({ device: selected[i], data: r.value }));
      }
      const next = makeReport({ kind, ...dates, devices: selected, alerts: sources[0].value, maintenance: sources[1].value, telemetry, gas, errors, company: business.business_name || business.name || 'Your operation', generatedBy: user?.email || user?.username || 'Artic Sentinel' });
      if (subset) next.sections.forEach(s => { if (/^Company-wide/.test(s.note || '')) s.note += ' Totals and trends cover the whole company; equipment tables list only the selected equipment.'; });
      if (current === generation.current && requestScope === scope.current) {
        setReport(next); setReportScope(requestScope); setBuiltKey(snapshotKey);
        setSource(kind === 'gas_consumption' ? { gas_report: { version: 1, start: dates.start, end: dates.end, cylinders: gas } } : null);
      }
    } catch (e) { if (current === generation.current) setError(e.message); }
    finally { if (current === generation.current) setBusy(false); }
  }
  async function saveHistory(extra) {
    await api.post('/reports/generate/', { report_type: report.kind, report_name: `${report.title} · ${report.start} to ${report.end}${format === 'xlsx' ? ' (Excel)' : ''}`, business_id: bid, device_ids: report.devices, start_date: new Date(`${report.start}T00:00:00`).toISOString(), end_date: new Date(`${report.end}T23:59:59.999`).toISOString(), period: `${report.start} to ${report.end}`, report_data: { report_snapshot: report, ...(source && report.kind === 'gas_consumption' ? source : {}) }, generated_by: report.generatedBy, ...extra }, token);
    await loadHistory();
  }
  async function download() {
    if (!report || stale || exporting) return;
    setExporting(true); setError(''); setNotice('');
    const what = format === 'xlsx' ? 'Excel file' : 'PDF';
    try {
      let saved, info;
      if (format === 'xlsx') {
        const { downloadReportXlsx, reportSheets } = await import('../lib/reports/reportXlsx');
        const bytes = downloadReportXlsx(report, `artic-sentinel-${report.kind}-${report.start}-${report.end}.xlsx`);
        const sheets = reportSheets(report).length;
        info = `${sheets} sheets · ${(bytes / 1024).toFixed(1)} KB`;
        saved = { include_charts: false, include_raw_data: true, page_count: sheets, file_size: `${(bytes / 1024).toFixed(1)}KB` };
      } else {
        const { buildReportPdf } = await import('../lib/reports/reportPdf');
        const doc = buildReportPdf(report, { includeData });
        const bytes = doc.output('arraybuffer').byteLength;
        doc.save(`artic-sentinel-${report.kind}-${report.start}-${report.end}.pdf`);
        info = `${doc.getNumberOfPages()} pages · ${(bytes / 1024).toFixed(1)} KB`;
        saved = { include_charts: true, include_raw_data: includeData, page_count: doc.getNumberOfPages(), file_size: `${(bytes / 1024).toFixed(1)}KB` };
      }
      try { await saveHistory(saved); setNotice(`${what} downloaded · ${info}`); }
      catch (e) { setNotice(`Your ${what} was downloaded, but could not be added to report history: ${e.message}`); }
    } catch (e) { setError(`Could not create the ${what}: ${e.message}`); }
    finally { setExporting(false); }
  }
  async function downloadSaved(row, as = 'pdf') {
    const id = row.report_id || row.id;
    setHistoryDownload(`${id}:${as}`); setHistoryError('');
    try {
      const record = await api.get(`/reports/${encodeURIComponent(id)}/`, token);
      const snapshot = storedReport(record, devices || []);
      const name = `artic-sentinel-saved-${String(id).replace(/[^a-zA-Z0-9_-]/g, '_')}`;
      if (as === 'xlsx') { const { downloadReportXlsx } = await import('../lib/reports/reportXlsx'); downloadReportXlsx(snapshot, `${name}.xlsx`); }
      else { const { buildReportPdf } = await import('../lib/reports/reportPdf'); buildReportPdf(snapshot, { includeData: !!record.include_raw_data }).save(`${name}.pdf`); }
    } catch (e) { setHistoryError(e.message); }
    finally { setHistoryDownload(''); }
  }
  const filteredHistory = (visibleHistory || []).filter(r => `${r.report_name} ${r.report_type} ${reportTypeOf(r.report_type).title} ${r.period}`.toLowerCase().includes(query.toLowerCase()));
  const groupedHistory = groupSavedReports(filteredHistory);
  return <div className="reports-workspace">
    <header className="reports-heading"><div><h1 className="page-title">Reports</h1><p className="page-sub">Turn equipment readings into a clear record of your operation.</p></div><span className="reports-export-note">PDF reports &amp; Excel data</span></header>
    {devicesError && <div className="form-err" role="alert">Equipment could not be loaded: {devicesError} <button className="btn sm" onClick={refreshDevices}>Retry</button></div>}
    <div className="reports-builder">
      <aside className="reports-controls" aria-label="Report configuration">
        <h2>Build a report</h2>
        {reportGroups.map(g => <section key={g.id} className="reports-type-group" aria-label={`${g.title} reports`}><h3>{g.title}<span>{g.detail}</span></h3><div className="reports-type-list">{reportTypes.filter(t => t.group === g.id).map(t => <button key={t.id} type="button" className={`reports-type ${kind === t.id ? 'selected' : ''}`} aria-pressed={kind === t.id} onClick={() => { setKind(t.id); setPicked(null); }}><strong>{t.title}</strong><span>{t.detail}</span></button>)}</div></section>)}
        <fieldset className="reports-period"><legend>Reporting period</legend><div className="seg">{[7, 30, 90].map(n => <button key={n} onClick={() => setDates(dateWindow(n))} type="button">{n} days</button>)}</div><label>From<input type="date" value={dates.start} onChange={e => setDates(d => ({ ...d, start: e.target.value }))} /></label><label>To<input type="date" value={dates.end} min={dates.start} onChange={e => setDates(d => ({ ...d, end: e.target.value }))} /></label></fieldset>
        {devices && equipment.length > 0 && <fieldset className="reports-equipment"><legend>Equipment <span>{chosen.length} of {equipment.length} selected</span></legend>
          <label className="reports-checkbox"><input type="checkbox" checked={!picked} ref={el => { if (el) el.indeterminate = !!picked && picked.length > 0; }} onChange={() => setPicked(picked ? null : [])} /><strong>{kind === 'ice_production' ? 'All ice machines' : 'All equipment'}</strong></label>
          <div className="reports-equipment-list">{equipment.map(d => <label key={d.id} className="reports-checkbox"><input type="checkbox" checked={!picked || picked.includes(String(d.id))} onChange={() => togglePick(String(d.id))} /><span>{d.name}<small>{d.device_id}</small></span></label>)}</div>
        </fieldset>}
        <fieldset className="reports-format"><legend>Download as</legend>
          <label className={format === 'pdf' ? 'selected' : ''}><input type="radio" name="report-format" value="pdf" checked={format === 'pdf'} onChange={() => setFormat('pdf')} /><span><strong>PDF report</strong><small>Charts, findings and summaries</small></span></label>
          <label className={format === 'xlsx' ? 'selected' : ''}><input type="radio" name="report-format" value="xlsx" checked={format === 'xlsx'} onChange={() => setFormat('xlsx')} /><span><strong>Excel data</strong><small>The readings and tables, one sheet per section</small></span></label>
        </fieldset>
        <button className="btn flame reports-preview-button" disabled={busy || !devices || !!devicesError || !datesValid(dates) || (equipment.length > 0 && !chosen.length) || (perEquipment && !equipment.length)} onClick={preview}>{busy ? 'Preparing report…' : 'Preview report'}</button>
        {kind === 'ice_production' && devices && !equipment.length && <p className="reports-notice">No ice machines are linked to this account. <Link to="/devices">Add an ice machine</Link> to start collecting production data.</p>}
        {kind === 'gas_consumption' && devices && !equipment.length && <p className="reports-notice">No gas cylinders are linked to this account. <Link to="/devices">Add a gas scale</Link> to start recording gas use.</p>}
        <p className="reports-footnote">Use up to 366 days. Only recorded data is included.</p>
      </aside>
      <section className="reports-preview" aria-label="Report preview" aria-busy={busy}>
        {error && <div className="form-err" role="alert">{error}</div>}{notice && <div className="reports-notice" role="status">{notice}</div>}
        {busy ? <div className="reports-blank"><Spinner /><h2>Preparing your report</h2><p>Loading the selected period and checking data availability.</p></div> : !scopedReport ? <div className="reports-blank"><svg viewBox="0 0 140 120" width="140" height="120" fill="none" aria-hidden="true"><rect x="26" y="8" width="88" height="104" rx="10" fill="var(--panel, white)" stroke="#c3d2db" strokeWidth="2"/><path d="M42 27h43M42 37h28M42 91h58" stroke="#607686" strokeWidth="3" strokeLinecap="round"/><path d="M46 81V66M65 81V55M84 81V46" stroke="#2a78d6" strokeWidth="9" strokeLinecap="round"/><path d="m40 61 20-17 20 4 21-22" stroke="#eb6834" strokeWidth="3" strokeLinecap="round"/></svg><h2>{devices?.length === 0 ? 'Your reports start with equipment' : 'A clearer view of your operation'}</h2><p>{devices?.length === 0 ? 'Add a device to start collecting readings. You can still review company alerts and maintenance.' : 'Choose a report, equipment and period to preview trends, then download a PDF report or the data in Excel.'}</p>{devices?.length === 0 && <Link className="btn" to="/devices">Add equipment</Link>}</div> : <>
          <div className="reports-preview-toolbar"><div><h2>{report.title}</h2><p>{report.start} to {report.end} · {report.company}</p></div><button className="btn flame" disabled={exporting || stale || !report.sections.length} onClick={download}>{exporting ? 'Exporting…' : format === 'xlsx' ? 'Download Excel' : 'Download PDF'}</button></div>
          {format === 'pdf' ? <label className="reports-checkbox"><input type="checkbox" checked={includeData} onChange={e => setIncludeData(e.target.checked)} />Include source data tables in PDF</label> : <p className="reports-footnote">The Excel file holds the data behind this preview: a summary sheet, then one sheet per section with every chart series and table.</p>}
          {stale && <p className="reports-notice" role="status">Your selections changed. Preview the report again before downloading.</p>}
          {report.errors.length > 0 && <div className="reports-warning"><strong>Some data is unavailable</strong>{report.errors.map((e, i) => <p key={i}>{e}</p>)}<button className="btn sm" onClick={preview}>Retry loading report</button><p>These gaps will be disclosed in the PDF.</p></div>}
          {report.sections.length > 1 && <nav className="reports-outline" aria-label="Report sections"><span>In this report</span>{report.sections.map((s,i)=><a key={i} href={`#report-section-${i}`}>{s.title}</a>)}</nav>}
          {report.sections.map((s, i) => <section className="reports-section" id={`report-section-${i}`} key={`${builtKey}-${i}`}><h2>{s.title}</h2><p className="reports-section-note">{s.note}</p>{s.insights?.length > 0 && <div className="reports-findings"><h3>What needs attention</h3><ul>{s.insights.map((insight,j)=><li key={j}>{insight}</li>)}</ul></div>}<dl className="reports-metrics">{s.metrics.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{fmt(value)}</dd></div>)}</dl>{s.charts.map((c, j) => <div className="reports-chart" key={j}><TrendChart title={c.title} rows={c.rows} fields={c.fields} type={c.type} unit={c.unit} height={240} tickFormatter={v => String(v ?? '')} /><details><summary>View chart statistics</summary><div className="table-wrap"><table><thead><tr><th>Series</th><th>Available buckets</th><th>Minimum</th><th>Mean</th><th>Maximum</th><th>Last bucket</th></tr></thead><tbody>{chartStatistics(c).map((x,n) => <tr key={x.name}><td>{x.name}</td><td>{x.count} / {c.rows.length}</td><td>{fmt(x.min)}</td><td>{fmt(x.mean)}</td><td>{fmt(x.max)}</td><td>{fmt(chartCoverage(c)[n].latest)}</td></tr>)}</tbody></table></div></details></div>)}{s.tables.map((t, j) => <details className="reports-data-table" key={j}><summary>{t.title} ({t.rows.length})</summary>{t.rows.length ? <div className="table-wrap"><table><thead><tr>{t.heads.map(h => <th key={h}>{h}</th>)}</tr></thead><tbody>{t.rows.map((r, k) => <tr key={k}>{r.map((v, n) => <td key={n}>{v ?? 'Not available'}</td>)}</tr>)}</tbody></table></div> : <Empty>No recorded entries in this period.</Empty>}</details>)}</section>)}
          {!report.sections.length && <Empty>No data could be loaded. Retry or choose another report.</Empty>}
        </>}
      </section>
    </div>
    <Panel title="Report history" className="reports-history" actions={<button className="btn sm" onClick={loadHistory}>Refresh</button>}><label className="reports-search">Find a report<input type="search" placeholder="Search name, type or period" value={query} onChange={e => setQuery(e.target.value)} /></label>{historyError && <p className="form-err" role="alert">{historyError}</p>}{visibleHistory === null ? <Spinner /> : !filteredHistory.length ? <Empty>{query ? 'No reports match your search.' : 'Your generated reports will appear here.'}</Empty> : <>
      <nav className="reports-history-index" aria-label="Report types">{groupedHistory.map(g => <a key={g.id} href={`#history-${g.id}`}>{g.title}<span>{g.reports.length}</span></a>)}</nav>
      {groupedHistory.map(g => { const all = !!query || expanded.includes(g.id); const rows = all ? g.reports : g.reports.slice(0, HISTORY_PREVIEW); return <section key={g.id} id={`history-${g.id}`} className="reports-history-group"><h3>{g.title}<span>{g.reports.length} {g.reports.length === 1 ? 'report' : 'reports'}</span></h3><div className="table-wrap"><table><thead><tr><th>Report</th><th>Period</th><th>Equipment</th><th>Generated</th><th>Status</th><th>Export</th></tr></thead><tbody>{rows.map(r => <tr key={r.id || r.report_id}><td><strong>{r.report_name}</strong></td><td>{r.period}</td><td>{(r.device_ids || []).length}</td><td>{r.generated_at || r.created_at ? new Date(r.generated_at || r.created_at).toLocaleString() : 'Not available'}</td><td><span className={`chip ${r.status === 'completed' ? 'good' : 'warn'}`}>{r.status || 'Unknown'}</span></td><td><div className="reports-history-actions"><button className="btn sm" disabled={!!historyDownload} onClick={() => downloadSaved(r)}>{historyDownload === `${r.report_id || r.id}:pdf` ? 'Exporting…' : 'PDF'}</button><button className="btn sm" disabled={!!historyDownload} onClick={() => downloadSaved(r, 'xlsx')}>{historyDownload === `${r.report_id || r.id}:xlsx` ? 'Exporting…' : 'Excel'}</button></div></td></tr>)}</tbody></table></div>{!query && g.reports.length > HISTORY_PREVIEW && <button type="button" className="btn sm reports-history-more" onClick={() => setExpanded(x => all ? x.filter(id => id !== g.id) : [...x, g.id])}>{all ? 'Show fewer' : `Show all ${g.reports.length}`}</button>}</section>; })}
    </>}</Panel>
  </div>;
}
