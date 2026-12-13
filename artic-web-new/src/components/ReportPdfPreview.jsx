import { useEffect, useState } from 'react';
import Modal from './Modal';
import './ReportPdfPreview.css';

export default function ReportPdfPreview({ blob, filename, title, onClose }) {
  const [url, setUrl] = useState('');
  useEffect(() => {
    const next = URL.createObjectURL(blob);
    setUrl(next);
    return () => URL.revokeObjectURL(next);
  }, [blob]);
  return <Modal label={title} onClose={onClose}>
    <section className="report-pdf-preview">
      <header><div><h2>{title}</h2><p>Review every page before sharing. This PDF is a snapshot of the selected period.</p></div><button className="btn" onClick={onClose} aria-label="Close report preview">Close</button></header>
      <div className="report-pdf-actions"><a className="btn primary" href={url} download={filename}>Download PDF</a><a className="btn" href={url} target="_blank" rel="noreferrer">Open PDF in a new tab</a></div>
      {url && <object data={`${url}#view=FitH&navpanes=0`} type="application/pdf" aria-label={`${title} document`}><p>Your browser cannot display this PDF here. Use “Open PDF in a new tab” or download it above.</p></object>}
    </section>
  </Modal>;
}
