export function rand(value) {
  const n = Number(value);
  if (value == null || value === '' || !Number.isFinite(n)) return '';
  const [whole, cents] = Math.abs(n).toFixed(2).split('.');
  return `${n < 0 ? '-' : ''}R ${whole.replace(/\B(?=(\d{3})+(?!\d))/g, ' ')}.${cents}`;
}
export const orderDate = iso => iso ? new Date(iso).toLocaleString('en-ZA', { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : '';
export const STATUS_TONE = { awaiting_payment: 'warn', new: 'type', confirmed: 'type', packed: 'type', dispatched: 'type', ready_for_collection: 'type', delivered: 'good', collected: 'good', cancelled: 'crit' };
