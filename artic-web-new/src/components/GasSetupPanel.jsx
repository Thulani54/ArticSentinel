// Cylinder setup: the scale only reports combined weight (cylinder + gas), so
// the empty-cylinder weight (tare) and gas capacity set here are what turn a
// scale reading into kilograms of gas and a level percentage.

import { useEffect, useState } from 'react';
import { CYLINDER_SIZES } from '../lib/gas/gasCore';
import { Panel } from './bits';
import { validCoefficient, previewWeight, coefficientFromKnownWeight } from '../lib/gas/scaleCalibration';

const PRESETS = Object.entries(CYLINDER_SIZES).map(([gas, t]) => ({
  gas: Number(gas),
  tare: t.tare,
}));

function toForm(config) {
  return {
    calibration_coefficient: String(config?.calibration_coefficient ?? 1),
    gas_capacity_kg: String(config?.gas_capacity_kg ?? 19),
    tare_kg: String(config?.tare_kg ?? 15.6),
    price_per_kg: String(config?.price_per_kg ?? 28.5),
    low_threshold_pct: String(config?.low_threshold_pct ?? 20),
    warning_threshold_pct: String(config?.warning_threshold_pct ?? 50),
  };
}

export default function GasSetupPanel({ config, latestGrossKg, rawGrossKg, readingIsFresh = false, onSave }) {
  const [form, setForm] = useState(() => toForm(config));
  const [knownWeight, setKnownWeight] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState(null);
  const [saved, setSaved] = useState(false);

  // Reset only when the saved setup changes — not on every data refresh,
  // which would wipe what the user is typing.
  useEffect(() => {
    setForm(toForm(config));
    setKnownWeight('');
  }, [config?.updated_at, config?.is_default]); // eslint-disable-line react-hooks/exhaustive-deps

  const set = (k) => (e) => {
    setSaved(false);
    setForm((f) => ({ ...f, [k]: e.target.value }));
  };

  const supported = config?.calibration_coefficient != null;
  const factor = Number(form.calibration_coefficient);
  const raw = rawGrossKg ?? (latestGrossKg == null ? null : latestGrossKg / (config?.calibration_coefficient ?? 1));
  const preview = previewWeight(raw, factor);
  const capacity = Number(form.gas_capacity_kg);
  const tare = Number(form.tare_kg);
  const preset = PRESETS.find((p) => p.gas === capacity && p.tare === tare);

  function applyPreset(e) {
    const p = PRESETS.find((x) => String(x.gas) === e.target.value);
    if (!p) return;
    setSaved(false);
    setForm((f) => ({ ...f, gas_capacity_kg: String(p.gas), tare_kg: String(p.tare) }));
  }

  // A freshly fitted full cylinder weighs tare + capacity, so the tare is
  // whatever the scale reads now minus the capacity.
  function tareFromFullCylinder() {
    if (preview == null || !(capacity > 0)) return;
    const t = Math.round((preview - capacity) * 10) / 10;
    if (t <= 0) {
      setError(`The adjusted scale weight is ${preview.toFixed(3)} kg — less than a full ${capacity} kg cylinder, so it can't be full.`);
      return;
    }
    setSaved(false);
    setError(null);
    setForm((f) => ({ ...f, tare_kg: String(t) }));
  }

  function calculateCoefficient() {
    const value = coefficientFromKnownWeight(Number(knownWeight), raw);
    if (!readingIsFresh || value == null) {
      setError('Use a fresh, positive scale reading and a known weight. The coefficient must be between 0.1 and 10.');
      return;
    }
    setError(null);
    setSaved(false);
    setForm((f) => ({ ...f, calibration_coefficient: value.toFixed(6) }));
  }

  async function onSubmit(e) {
    e.preventDefault();
    if (!validCoefficient(factor)) {
      setError('Calibration coefficient must be between 0.1 and 10.');
      return;
    }
    setBusy(true);
    setError(null);
    setSaved(false);
    try {
      const values = Object.fromEntries(Object.entries(form).map(([k, v]) => [k, Number(v)]));
      if (!supported) delete values.calibration_coefficient;
      await onSave(values);
      setSaved(true);
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }

  const full = capacity > 0 && tare > 0 ? capacity + tare : null;

  return (
    <Panel eyebrow="Setup" title="Cylinder setup">
      <form onSubmit={onSubmit}>
        <div className="form-grid">
          <div className="full">
            <label htmlFor="gassetuppanel-field-1">Cylinder size</label>
            <select id="gassetuppanel-field-1" value={preset ? String(preset.gas) : 'custom'} onChange={applyPreset}>
              {PRESETS.map((p) => (
                <option key={p.gas} value={String(p.gas)}>
                  {p.gas} kg cylinder (typical empty weight {p.tare} kg)
                </option>
              ))}
              <option value="custom">Custom — enter the weights below</option>
            </select>
          </div>
          <div>
            <label htmlFor="gassetuppanel-field-2">Empty cylinder weight (kg) *</label>
            <input id="gassetuppanel-field-2" type="number" step="0.1" min="0.1" value={form.tare_kg} onChange={set('tare_kg')} required />
            <div className="hint">The &ldquo;TW&rdquo; figure stamped on the cylinder collar.</div>
          </div>
          <div>
            <label htmlFor="gassetuppanel-field-3">Gas when full (kg) *</label>
            <input id="gassetuppanel-field-3" type="number" step="0.1" min="0.1" value={form.gas_capacity_kg} onChange={set('gas_capacity_kg')} required />
            <div className="hint">{full ? `A full cylinder weighs ${full.toFixed(1)} kg on the scale.` : ' '}</div>
          </div>
          <div>
            <label htmlFor="gassetuppanel-field-4">Gas price (R per kg)</label>
            <input id="gassetuppanel-field-4" type="number" step="0.01" min="0" value={form.price_per_kg} onChange={set('price_per_kg')} />
          </div>
          <div />
          <div>
            <label htmlFor="gassetuppanel-field-5">Low level alert (%)</label>
            <input id="gassetuppanel-field-5" type="number" step="1" min="1" max="98" value={form.low_threshold_pct} onChange={set('low_threshold_pct')} />
          </div>
          <div>
            <label htmlFor="gassetuppanel-field-6">Warning level (%)</label>
            <input id="gassetuppanel-field-6" type="number" step="1" min="2" max="99" value={form.warning_threshold_pct} onChange={set('warning_threshold_pct')} />
          </div>
        </div>

        <section aria-labelledby="scale-calibration-heading" style={{ marginTop: 24, borderTop: '1px solid var(--border, #dce6ec)', paddingTop: 20 }}>
          <h3 id="scale-calibration-heading">Scale calibration</h3>
          <p className="hint">Adjusted weight = scale weight × coefficient. 1.0 leaves the weight unchanged. Empty cylinder weight is subtracted afterwards.</p>
          {supported ? <>
            <div className="form-grid" style={{ marginTop: 16 }}>
              <div className="full">
                <label htmlFor="scale-coefficient">Calibration coefficient</label>
                <input id="scale-coefficient" type="number" min="0.1" max="10" step="any" required value={form.calibration_coefficient} onChange={set('calibration_coefficient')} />
                <div className="hint">Between 0.1 and 10. Example: 1.02 increases weight by 2%.</div>
              </div>
              <div className="full" aria-live="polite">
                {preview != null ? `${readingIsFresh ? 'Latest' : 'Last reported'} scale weight: ${raw.toFixed(3)} kg → ${preview.toFixed(3)} kg adjusted`
                  : 'Connect the scale to preview an adjusted weight.'}
              </div>
              <div className="full">
                <label htmlFor="scale-known-weight">Known total weight (kg)</label>
                <input id="scale-known-weight" type="number" min="0" step="any" value={knownWeight} onChange={(e) => setKnownWeight(e.target.value)} />
                <div className="hint">Place a verified weight on the scale and wait for a stable reading. Include the cylinder if it is on the scale.</div>
              </div>
            </div>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 12 }}>
              <button type="button" className="btn" disabled={busy || !readingIsFresh || !(raw > 0)} onClick={calculateCoefficient}>Calculate coefficient</button>
              <button type="button" className="btn" disabled={busy} onClick={() => { setForm((f) => ({ ...f, calibration_coefficient: '1' })); setSaved(false); setError(null); }}>Reset to 1.0</button>
            </div>
            <p className="hint">Saving updates this scale’s readings, history, reports and alerts. Original measurements are retained. This does not change firmware calibration or correct temperature drift.</p>
          </> : <p className="hint">Calibration is not yet available from the server. Refresh and try again.</p>}
        </section>

        {error && <div className="form-err" style={{ marginTop: 14 }}>{error}</div>}
        {saved && <div className="form-ok" style={{ marginTop: 14 }}>Setup saved — levels recalculated.</div>}

        <div style={{ display: 'flex', gap: 10, marginTop: 16, flexWrap: 'wrap', alignItems: 'center' }}>
          <button className="btn flame" disabled={busy}>{busy ? 'Saving…' : 'Save setup'}</button>
          {latestGrossKg != null && (
            <button type="button" className="btn" onClick={tareFromFullCylinder}>
              Set empty weight from a full cylinder
            </button>
          )}
        </div>
        {latestGrossKg != null && (
          <div className="hint" style={{ marginTop: 8 }}>
            Just fitted a full cylinder with no stamped weight? The scale reads {latestGrossKg} kg now — this works out the empty weight from that.
          </div>
        )}
      </form>
    </Panel>
  );
}
