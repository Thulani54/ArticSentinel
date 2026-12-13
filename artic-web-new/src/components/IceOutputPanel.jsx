import { useEffect, useState } from 'react';
import { api } from '../api';
import { useAuth } from '../auth';
import { Panel } from './bits';
import { parseIceFactor, estimatedIceKg, iceKg } from '../lib/iceOutput';

export default function IceOutputPanel({ device, latest, onSaved }) {
  const { business, token } = useAuth();
  const serverFactor = latest?.ice_kg_per_harvest !== undefined ? latest.ice_kg_per_harvest : device.ice_kg_per_harvest;
  const [saved, setSaved] = useState(serverFactor ?? null);
  const [draft, setDraft] = useState(serverFactor ?? '');
  useEffect(() => { setSaved(serverFactor ?? null); setDraft(serverFactor ?? ''); }, [serverFactor]);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const count = latest?.harvest_count ?? latest?.harvestCount ?? null;
  async function save(event) {
    event.preventDefault(); setError(''); setNotice('');
    try {
      const factor = parseIceFactor(draft);
      setBusy(true);
      const result = await api.updateDevice(business.business_uid, { id: device.id, ice_kg_per_harvest: factor }, token);
      setSaved(result.ice_kg_per_harvest ?? null);
      setNotice(factor == null ? 'Ice output estimate cleared.' : 'Ice output setting saved.');
      onSaved?.();
    } catch (err) { setError(err.message); }
    finally { setBusy(false); }
  }
  return <Panel eyebrow="Production" title="Estimated ice output">
    <div className="page-head"><div><strong style={{ fontSize: '2rem' }}>{iceKg(estimatedIceKg(count, saved))}</strong><p>{count == null ? 'Waiting for harvest readings.' : `${count} harvests today${saved == null ? '' : ` × ${iceKg(saved)} per harvest`}`}</p></div></div>
    <p>Weigh the ice from a complete harvest and enter its weight below. Output is an estimate, not a scale reading.</p>
    <form onSubmit={save}>
      <label htmlFor={`ice-factor-${device.id}`}>Kilograms per harvest</label>
      <input id={`ice-factor-${device.id}`} type="number" inputMode="decimal" min="0.001" max="10000" step="0.001" placeholder="Enter measured weight" value={draft} disabled={busy} onChange={e => { setDraft(e.target.value); setNotice(''); }} />
      <p className="muted">Leave blank to disable the estimate. Reports use the current setting for the selected period.</p>
      {error && <div className="form-err" role="alert">{error}</div>}
      {notice && <p role="status">{notice}</p>}
      <button className="btn primary" disabled={busy}>{busy ? 'Saving…' : 'Save ice output setting'}</button>
    </form>
  </Panel>;
}
