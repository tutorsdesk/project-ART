import { useEffect, useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { Printer, ArrowLeft, Check } from 'lucide-react';
import { useApp } from '../lib/store';
import { subjectMeta, bn } from '../lib/subjects';
import { OmrSheet } from '../components/OmrSheet';

// Print typography lives here so the app shell never touches the paper.
const PRINT_CSS = `
  .print-page { width: 210mm; min-height: 296mm; box-sizing: border-box;
    padding: 15mm 16mm; background:#fff; color:#111;
    font-family:'Hind Siliguri', sans-serif; font-size:11.5pt; line-height:1.65; }
  .print-page h1 { font-size:17pt; text-align:center; margin:0 0 1mm; font-weight:700; }
  .print-page .sub { text-align:center; font-size:10.5pt; color:#333; margin-bottom:2mm; }
  .print-page .rule { border-bottom:1.2pt solid #111; margin:2mm 0 5mm; }
  .print-page .meta { display:flex; justify-content:space-between; font-size:9.5pt; color:#333; margin-bottom:6mm; }
  .print-page section { margin-bottom:7mm; }
  .print-page .sec-head { display:flex; justify-content:space-between; align-items:baseline;
    border-bottom:0.8pt solid #111; padding-bottom:1mm; margin-bottom:3.5mm; }
  .print-page .sec-head b { font-size:12.5pt; }
  .print-page .sec-head span { font-size:9.5pt; color:#333; }
  .print-page ol.q { list-style:none; margin:0; padding:0; }
  .print-page ol.q.mcq { columns:2; column-gap:8mm; }
  .print-page li.q-item { break-inside:avoid; display:flex; gap:2.5mm; margin-bottom:4mm; }
  .print-page .sn { flex:0 0 6mm; height:6mm; border:0.5pt solid #111; border-radius:1mm;
    display:flex; align-items:center; justify-content:center; font-size:9pt; font-weight:700; }
  .print-page .qbody { flex:1; min-width:0; }
  .print-page .stem { background:#f2f2f2; padding:1.5mm 2.5mm; border-radius:1.5mm; margin-bottom:2mm; font-size:10.5pt; }
  .print-page .opts { display:flex; flex-direction:column; gap:1mm; margin-top:1.5mm; font-size:10pt; }
  .print-page .subq { display:flex; gap:2mm; margin-bottom:1.5mm; font-size:10.5pt; }
  .print-page .subq b { flex:0 0 5mm; }
  .print-page .ans { margin-top:1.5mm; font-size:9.5pt; color:#0a5c2e; font-weight:700; }
  .print-page .ans-body { margin-top:1mm; font-size:10pt; color:#222; font-weight:400; }
  .print-page .wm { text-align:center; font-size:9pt; color:#777; margin-top:8mm;
    border-top:0.4pt dashed #999; padding-top:2mm; }
  .print-page .foot { display:flex; justify-content:space-between; font-size:8.5pt; color:#555;
    margin-top:12mm; border-top:0.4pt dashed #999; padding-top:2mm; }
  @media screen {
    .print-page { margin:0 auto 18px; box-shadow:0 24px 60px -30px rgba(0,0,0,.9); border-radius:6px; }
    .omr-wrap { margin:0 auto 18px; box-shadow:0 24px 60px -30px rgba(0,0,0,.9); border-radius:6px; overflow:hidden; }
  }
`;

export function PrintPage() {
  const { id } = useParams();
  const nav = useNavigate();
  const paper = useApp((s) => s.papers.find((p) => p.id === id));
  const settings = useApp((s) => s.settings);
  const [printing, setPrinting] = useState(false);

  useEffect(() => {
    // Give fonts + layout a beat, then offer the print dialog.
    document.title = paper ? `${paper.title} — Tutor's Desk` : 'Print';
  }, [paper]);

  if (!paper) {
    return (
      <div className="min-h-screen grid place-items-center text-center px-6">
        <div>
          <div className="text-lg font-semibold mb-3">Paper not found</div>
          <button className="btn btn-ghost" onClick={() => nav('/')}>
            <ArrowLeft size={15} /> Home
          </button>
        </div>
      </div>
    );
  }

  const meta = subjectMeta(paper.subjectId);
  const doPrint = () => {
    setPrinting(true);
    setTimeout(() => {
      window.print();
      setPrinting(false);
    }, 60);
  };

  const omrQuestions = paper.sections.filter((s) => s.kind === 'mcq').flatMap((s) => s.questions);

  return (
    <div className="min-h-screen">
      <style>{PRINT_CSS}</style>

      {/* Toolbar (screen only) */}
      <div className="no-print sticky top-0 z-50 flex items-center gap-3 px-4 sm:px-6 py-3 border-b border-[rgba(139,151,184,.14)] bg-[rgba(7,10,20,.85)] backdrop-blur-xl">
        <button className="btn btn-ghost !py-2" onClick={() => nav(`/papers/${paper.id}`)}>
          <ArrowLeft size={15} /> Back
        </button>
        <div className="min-w-0 hidden sm:block">
          <div className="text-[13.5px] font-semibold truncate">{paper.title}</div>
          <div className="text-[11px] text-[var(--color-faint)]">
            {meta.bn} · A4 · {paper.omr ? 'paper + OMR sheet' : 'paper'}
          </div>
        </div>
        <div className="flex-1" />
        <span className="hidden sm:flex items-center gap-1.5 text-[12px] text-[var(--color-mute)]">
          <Check size={13} className="text-[var(--color-lime)]" /> Fonts ready
        </span>
        <button className="btn btn-primary" onClick={doPrint} disabled={printing}>
          <Printer size={16} /> {printing ? 'Opening…' : 'Print / Save as PDF'}
        </button>
      </div>

      {/* The paper */}
      <div className="print-root py-6">
        <div className="print-page">
          <div style={{ fontSize: '8pt', letterSpacing: '0.28em', textTransform: 'uppercase', textAlign: 'center', color: '#555' }}>
            Tutor's Desk · SSC 2027 · {meta.code}
          </div>
          <h1>{paper.title}</h1>
          <div className="sub">
            {meta.bn}
            {paper.patternNote ? ` — ${paper.patternNote}` : ''}
          </div>
          <div className="rule" />
          <div className="meta">
            <span>পূর্ণমান: {paper.fullMarks ? bn(paper.fullMarks) : '—'}</span>
            <span>সময়: {paper.timeMinutes ? `${bn(paper.timeMinutes)} মিনিট` : '—'}</span>
            <span>তারিখ: ……… / ……… / ২০২……</span>
          </div>

          {paper.sections.map((sec, si) => (
            <section key={si}>
              <div className="sec-head">
                <b>{sec.label}</b>
                {sec.note && <span>{sec.note}</span>}
              </div>
              <ol className={`q ${sec.kind === 'mcq' ? 'mcq' : ''}`}>
                {sec.questions.map((q, i) => (
                  <li key={q.qid + i} className="q-item">
                    <span className="sn">{bn(q.serial ?? i + 1)}</span>
                    <div className="qbody">
                      {sec.kind === 'cq' && q.stem && <div className="stem">{q.stem}</div>}
                      {sec.kind === 'mcq' && <div>{q.text}</div>}
                      {sec.kind === 'saq' && <div>{q.text}</div>}
                      {sec.kind === 'cq' && (
                        <div>
                          {[
                            ['ক', q.qk],
                            ['খ', q.qkh],
                            ['গ', q.qg],
                            ['ঘ', q.qgh],
                          ]
                            .filter(([, t]) => t)
                            .map(([l, t]) => (
                              <div className="subq" key={l as string}>
                                <b>{l}</b>
                                <span>{t}</span>
                              </div>
                            ))}
                          {q.marks && (
                            <div style={{ fontSize: '8.5pt', color: '#444', marginTop: '1mm' }}>
                              মূল্যমান: {q.marks.map((m) => bn(m)).join(', ')}
                            </div>
                          )}
                        </div>
                      )}
                      {sec.kind === 'mcq' && q.options && (
                        <div className="opts">
                          {q.options.map((o, oi) => (
                            <div key={oi}>
                              {['ক', 'খ', 'গ', 'ঘ'][oi]}. {o}
                            </div>
                          ))}
                        </div>
                      )}
                      {sec.kind === 'mcq' && q.correctIndex !== undefined && (
                        <div className="ans">
                          উত্তর: {['ক', 'খ', 'গ', 'ঘ'][q.correctIndex]}
                          {q.explanation && <div className="ans-body">{q.explanation}</div>}
                        </div>
                      )}
                      {sec.kind === 'saq' && q.answer && (
                        <div className="ans">
                          উত্তর:
                          <div className="ans-body">{q.answer}</div>
                        </div>
                      )}
                    </div>
                  </li>
                ))}
              </ol>
            </section>
          ))}

          {!settings.pro && <div className="wm">Generated with Tutor's Desk Nova</div>}
          <div className="foot">
            <span>{meta.bn}</span>
            <span>{new Date(paper.createdAt).toLocaleDateString()}</span>
            <span>tutors desk · nova</span>
          </div>
        </div>

        {/* OMR sheet page */}
        {paper.omr && omrQuestions.length > 0 && (
          <div className="omr-wrap" style={{ width: '210mm', margin: '0 auto 18px' }}>
            <OmrSheet
              total={Math.min(100, omrQuestions.length)}
              title={paper.title}
              subjectCode={meta.code}
              prefill={settings.omrPrefill ? { set: 'A', code: meta.code } : undefined}
            />
          </div>
        )}
      </div>
    </div>
  );
}
