import { useEffect, useMemo, useRef, useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  ScanLine,
  Upload,
  Camera,
  CheckCircle2,
  XCircle,
  AlertTriangle,
  Printer,
  Target,
  Sparkles,
} from 'lucide-react';
import { useApp } from '../lib/store';
import { OmrSheet } from '../components/OmrSheet';
import { loadImage, toGray, detectCorners, scanSheet, Corners, ScanResult } from '../omr/scan';
import { subjectMeta, bn } from '../lib/subjects';
import { omrQuestions } from '../lib/build';
import { uid } from '../lib/util';
import { SectionTitle, EmptyState } from '../components/Modal';

type Stage = 'pick' | 'align' | 'grading' | 'result';

export function OmrPage() {
  const [params] = useSearchParams();
  const nav = useNavigate();
  const papers = useApp((s) => s.papers);
  const addScan = useApp((s) => s.addScan);
  const scans = useApp((s) => s.scans);
  const settings = useApp((s) => s.settings);

  const omrPapers = useMemo(() => papers.filter((p) => p.omr && omrQuestions(p).length > 0), [papers]);
  const [paperId, setPaperId] = useState(params.get('paper') ?? omrPapers[0]?.id ?? '');
  const paper = papers.find((p) => p.id === paperId);
  const key = paper ? omrQuestions(paper) : [];
  const total = key.length ? Math.min(100, key.length) : 50;

  const [stage, setStage] = useState<Stage>('pick');
  const [imgUrl, setImgUrl] = useState('');
  const [imgEl, setImgEl] = useState<HTMLImageElement | null>(null);
  const [auto, setAuto] = useState(true);
  const [corners, setCorners] = useState<Corners | null>(null);
  const [result, setResult] = useState<ScanResult | null>(null);
  const [error, setError] = useState('');
  const [dragIdx, setDragIdx] = useState(-1);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const overlayRef = useRef<HTMLDivElement>(null);

  const score = result
    ? result.answers.reduce((n, a, i) => n + (key[i] && a === key[i].correctIndex ? 1 : 0), 0)
    : 0;

  const loadFile = async (file: File) => {
    setError('');
    setResult(null);
    try {
      const img = await loadImage(file);
      setImgEl(img);
      setImgUrl(URL.createObjectURL(file));
      const g = toGray(img);
      const c = detectCorners(g);
      if (c) {
        setCorners(c);
        setAuto(true);
        setStage('align');
      } else {
        setCorners({
          tl: [img.naturalWidth * 0.06, img.naturalHeight * 0.06],
          tr: [img.naturalWidth * 0.94, img.naturalHeight * 0.06],
          br: [img.naturalWidth * 0.94, img.naturalHeight * 0.94],
          bl: [img.naturalWidth * 0.06, img.naturalHeight * 0.94],
        });
        setAuto(false);
        setStage('align');
        setError('Auto-lock failed — drag the 4 markers onto the black corner squares.');
      }
    } catch {
      setError('Image load failed — try another photo.');
    }
  };

  const runScan = () => {
    if (!imgEl || !corners) return;
    setStage('grading');
    setTimeout(() => {
      try {
        const g = toGray(imgEl);
        const r = scanSheet(g, corners, total);
        setResult(r);
        setStage('result');
        addScan({
          id: uid(),
          at: Date.now(),
          paperId: paper?.id,
          title: paper?.title ?? 'Quick scan',
          total,
          correct: r.answers.reduce((n, a, i) => n + (key[i] && a === key[i].correctIndex ? 1 : 0), 0),
          answers: r.answers,
        });
      } catch (e) {
        setError(e instanceof Error ? e.message : 'Scan failed');
        setStage('align');
      }
    }, 300);
  };

  // Drag handles for manual alignment
  const onPointerDown = (i: number) => (e: React.PointerEvent) => {
    e.preventDefault();
    setDragIdx(i);
  };
  useEffect(() => {
    if (dragIdx < 0 || !imgEl) return;
    const move = (e: PointerEvent) => {
      const rect = overlayRef.current?.getBoundingClientRect();
      if (!rect) return;
      const x = ((e.clientX - rect.left) / rect.width) * imgEl.naturalWidth;
      const y = ((e.clientY - rect.top) / rect.height) * imgEl.naturalHeight;
      setCorners((c) => {
        if (!c) return c;
        const keys: (keyof Corners)[] = ['tl', 'tr', 'br', 'bl'];
        const n = { ...c };
        n[keys[dragIdx]] = [x, y];
        return n;
      });
    };
    const up = () => setDragIdx(-1);
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
    return () => {
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
    };
  }, [dragIdx, imgEl]);

  const reset = () => {
    setStage('pick');
    setImgEl(null);
    setImgUrl('');
    setResult(null);
    setCorners(null);
    setError('');
  };

  return (
    <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-6">
      <header className="no-print flex flex-wrap items-end justify-between gap-4">
        <div>
          <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-3">
            <ScanLine size={12} /> Camera-grade bubble detection
          </div>
          <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold tracking-tight">
            OMR <span className="text-grad">Lab</span>
          </h1>
          <p className="text-[var(--color-mute)] text-[14px] mt-1.5 max-w-lg">
            Print a scanner-locked answer sheet, fill it with a pen, then photograph it — Nova reads the bubbles and grades
            against your paper's key.
          </p>
        </div>
        <button className="btn btn-ghost" onClick={() => window.print()} disabled={stage !== 'pick'}>
          <Printer size={15} /> Print blank sheet
        </button>
      </header>

      {/* Paper picker */}
      <div className="no-print glass rounded-2xl p-4 grid sm:grid-cols-[1fr_auto] gap-3 items-center">
        <div>
          <div className="text-[11.5px] font-bold uppercase tracking-wider text-[var(--color-faint)] mb-1.5">Answer key</div>
          {omrPapers.length ? (
            <select className="field" value={paperId} onChange={(e) => setPaperId(e.target.value)}>
              {omrPapers.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.title} — {omrQuestions(p).length} MCQ
                </option>
              ))}
            </select>
          ) : (
            <div className="text-[13px] text-[var(--color-mute)]">
              No OMR paper yet —{' '}
              <button className="text-[var(--accent)] font-semibold underline" onClick={() => nav('/studio?mode=mcqomr')}>
                build a MCQ + OMR paper
              </button>{' '}
              first (or scan with the built-in 50-question demo sheet).
            </div>
          )}
        </div>
        <div className="text-right text-[12.5px] text-[var(--color-mute)]">
          <div>
            Sheet size: <b className="text-[var(--color-ink)]">{bn(total)}</b> প্রশ্ন
          </div>
          <div>{paper ? subjectMeta(paper.subjectId).bn : 'demo key'}</div>
        </div>
      </div>

      {/* ── Stage: pick source ─────────────────────────────────────────── */}
      {stage === 'pick' && (
        <div className="no-print grid sm:grid-cols-2 gap-4">
          <label className="glass rounded-2xl p-7 flex flex-col items-center text-center gap-3 cursor-pointer hover:border-[rgba(var(--accent-rgb),.4)] transition-all group">
            <input
              type="file"
              accept="image/*"
              capture="environment"
              className="hidden"
              onChange={(e) => e.target.files?.[0] && loadFile(e.target.files[0])}
            />
            <span className="w-14 h-14 rounded-2xl grid place-items-center bg-[rgba(var(--accent-rgb),.1)] text-[var(--accent)] group-hover:glow-accent transition-all">
              <Camera size={26} />
            </span>
            <span className="font-[family-name:var(--font-display)] font-semibold">Photograph the sheet</span>
            <span className="text-[12.5px] text-[var(--color-mute)]">Use your camera — fill the sheet first, shoot straight on, good light</span>
          </label>
          <label className="glass rounded-2xl p-7 flex flex-col items-center text-center gap-3 cursor-pointer hover:border-[rgba(var(--accent-rgb),.4)] transition-all group">
            <input type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && loadFile(e.target.files[0])} />
            <span className="w-14 h-14 rounded-2xl grid place-items-center bg-[rgba(91,140,255,.1)] text-[#93b4ff]">
              <Upload size={26} />
            </span>
            <span className="font-[family-name:var(--font-display)] font-semibold">Upload a photo</span>
            <span className="text-[12.5px] text-[var(--color-mute)]">JPG / PNG of a printed Nova OMR sheet</span>
          </label>
        </div>
      )}

      {/* ── Stage: align ───────────────────────────────────────────────── */}
      {(stage === 'align' || stage === 'grading') && (
        <div className="no-print grid lg:grid-cols-[1fr,320px] gap-5 items-start">
          <div className="glass rounded-2xl p-4">
            <div className="flex items-center justify-between mb-3 gap-3 flex-wrap">
              <span className="chip border border-[rgba(var(--accent-rgb),.35)] text-[var(--accent)]">
                <Target size={12} /> {auto ? 'Auto-locked sheet' : 'Manual alignment'}
              </span>
              <span className="text-[12px] text-[var(--color-faint)]">
                {stage === 'grading' ? 'Reading bubbles…' : 'Drag dots onto the 4 black squares'}
              </span>
            </div>
            <div ref={overlayRef} className="relative inline-block w-full select-none touch-none">
              <canvas ref={canvasRef} className="hidden" />
              <img src={imgUrl} alt="OMR sheet" className="w-full rounded-xl border border-[rgba(139,151,184,.2)]" draggable={false} />
              {corners &&
                (['tl', 'tr', 'br', 'bl'] as const).map((k, i) => (
                  <div
                    key={k}
                    onPointerDown={onPointerDown(i)}
                    className="absolute w-6 h-6 -ml-3 -mt-3 rounded-full border-2 border-white cursor-grab active:cursor-grabbing shadow-[0_0_0_3px_rgba(0,0,0,.4),0_0_18px_rgba(var(--accent-rgb),.9)]"
                    style={{
                      left: `${(corners[k][0] / (imgEl?.naturalWidth || 1)) * 100}%`,
                      top: `${(corners[k][1] / (imgEl?.naturalHeight || 1)) * 100}%`,
                      background: i === dragIdx ? 'var(--accent)' : 'rgba(127,231,220,.35)',
                    }}
                  />
                ))}
              {stage === 'grading' && (
                <div className="absolute inset-0 grid place-items-center bg-[rgba(3,5,10,.55)] rounded-xl">
                  <div className="text-center">
                    <Sparkles size={30} className="mx-auto text-[var(--accent)] animate-pulse" />
                    <div className="text-sm font-semibold mt-2">Reading bubbles…</div>
                  </div>
                </div>
              )}
            </div>
            {error && (
              <div className="mt-3 rounded-xl border border-[rgba(255,201,60,.35)] bg-[rgba(255,201,60,.07)] px-4 py-2.5 text-[13px] text-[var(--color-amber)] flex gap-2">
                <AlertTriangle size={15} className="shrink-0 mt-0.5" /> {error}
              </div>
            )}
          </div>

          <div className="glass rounded-2xl p-5 space-y-3 lg:sticky lg:top-6">
            <div className="text-[12px] font-bold uppercase tracking-wider text-[var(--color-faint)]">Sheet</div>
            <div className="text-sm bn text-[var(--color-mute)] leading-relaxed">
              {paper ? paper.title : 'Demo 50-question sheet'} · {bn(total)}টি প্রশ্ন
            </div>
            <ul className="text-[12.5px] text-[var(--color-faint)] space-y-1.5 list-disc pl-4">
              <li>4 corner squares detected automatically</li>
              <li>Bubbles graded against the answer key</li>
              <li>Ambiguous rows flagged for review</li>
            </ul>
            <button className="btn btn-primary w-full !py-3" onClick={runScan} disabled={stage === 'grading'}>
              <ScanLine size={16} /> {stage === 'grading' ? 'Scanning…' : 'Scan & grade'}
            </button>
            <button className="btn btn-ghost w-full" onClick={reset}>
              Choose another photo
            </button>
          </div>
        </div>
      )}

      {/* ── Stage: result ──────────────────────────────────────────────── */}
      {stage === 'result' && result && (
        <div className="no-print grid lg:grid-cols-[340px,1fr] gap-5 items-start">
          <motion.div initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} className="glass-hi rounded-2xl p-6 text-center space-y-4 lg:sticky lg:top-6">
            <div
              className="w-16 h-16 mx-auto rounded-2xl grid place-items-center glow-accent"
              style={{ background: 'linear-gradient(140deg,var(--accent),var(--accent-2))' }}
            >
              <Target size={28} className="text-[#06101a]" />
            </div>
            <div>
              <div className="text-5xl font-[family-name:var(--font-display)] font-bold text-grad">
                {key.length ? score : result.answers.filter((a) => a >= 0).length}
                <span className="text-2xl text-[var(--color-faint)]">/{key.length || total}</span>
              </div>
              <div className="text-[13px] text-[var(--color-mute)] mt-1">{key.length ? 'Answer key matched' : 'Filled bubbles (no key)'}</div>
            </div>
            <div className="grid grid-cols-3 gap-2 text-center">
              <div className="rounded-xl border border-[rgba(139,151,184,.16)] py-2.5">
                <div className="font-bold text-[var(--color-lime)] text-lg">{bn(result.answers.filter((a) => a >= 0).length)}</div>
                <div className="text-[10.5px] text-[var(--color-faint)]">ফিল</div>
              </div>
              <div className="rounded-xl border border-[rgba(139,151,184,.16)] py-2.5">
                <div className="font-bold text-[var(--color-faint)] text-lg">{bn(result.answers.filter((a) => a < 0).length)}</div>
                <div className="text-[10.5px] text-[var(--color-faint)]">খালি</div>
              </div>
              <div className="rounded-xl border border-[rgba(139,151,184,.16)] py-2.5">
                <div className="font-bold text-[var(--color-amber)] text-lg">{bn(result.ambiguous.length)}</div>
                <div className="text-[10.5px] text-[var(--color-faint)]">একাধিক</div>
              </div>
            </div>
            <div className="flex gap-2 pt-1">
              <button className="btn btn-ghost flex-1" onClick={reset}>
                New scan
              </button>
              <button className="btn btn-primary flex-1" onClick={() => window.print()}>
                <Printer size={15} /> Scorecard
              </button>
            </div>
          </motion.div>

          <div className="space-y-4">
            {/* Sheet preview with detected overlay */}
            <div className="glass rounded-2xl p-5 overflow-x-auto">
              <div className="text-[12px] font-bold uppercase tracking-wider text-[var(--color-faint)] mb-3">Detected marks</div>
              <div style={{ transform: 'scale(0.62)', transformOrigin: 'top left', width: '131%', height: '185%' }}>
                <OmrSheet total={total} title={paper?.title ?? 'Scan preview'} subjectCode={paper ? subjectMeta(paper.subjectId).code : undefined} detected={result.answers} />
              </div>
            </div>

            {/* Per-question review */}
            <div className="glass rounded-2xl p-5">
              <SectionTitle>Question review</SectionTitle>
              <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-2">
                {result.answers.map((a, i) => {
                  const correct = key[i] ? a === key[i].correctIndex : null;
                  const blank = a < 0;
                  return (
                    <div
                      key={i}
                      className={`flex items-center gap-2.5 rounded-lg border px-3 py-2 text-[13px] ${
                        blank
                          ? 'border-[rgba(139,151,184,.18)] text-[var(--color-faint)]'
                          : correct === false
                            ? 'border-[rgba(251,113,133,.4)] bg-[rgba(251,113,133,.06)]'
                            : correct === true
                              ? 'border-[rgba(74,222,128,.35)] bg-[rgba(74,222,128,.05)]'
                              : 'border-[rgba(139,151,184,.18)]'
                      }`}
                    >
                      <span className="font-bold w-6">{bn(i + 1)}</span>
                      <span className="flex-1">
                        {blank ? '—' : ['ক', 'খ', 'গ', 'ঘ'][a]}
                        {key[i] && !blank && (
                          <span className="text-[var(--color-faint)]"> · key {['ক', 'খ', 'গ', 'ঘ'][key[i].correctIndex ?? 0]}</span>
                        )}
                      </span>
                      {blank ? null : correct === false ? (
                        <XCircle size={14} className="text-[var(--color-rose)]" />
                      ) : correct === true ? (
                        <CheckCircle2 size={14} className="text-[var(--color-lime)]" />
                      ) : null}
                      {result.ambiguous.includes(i + 1) && <AlertTriangle size={13} className="text-[var(--color-amber)]" />}
                    </div>
                  );
                })}
              </div>
            </div>

            {/* History */}
            {scans.length > 1 && (
              <div className="glass rounded-2xl p-5">
                <SectionTitle>Scan history</SectionTitle>
                <div className="space-y-2">
                  {scans.slice(0, 6).map((s) => (
                    <div key={s.id} className="flex items-center gap-3 text-[13px]">
                      <span className="w-10 font-bold text-[var(--accent)]">
                        {s.total ? Math.round((s.correct / s.total) * 100) : 0}%
                      </span>
                      <span className="flex-1 truncate">{s.title}</span>
                      <span className="text-[var(--color-faint)] text-[11.5px]">{new Date(s.at).toLocaleString()}</span>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        </div>
      )}

      {/* Blank sheet preview (print only) */}
      <div className="hidden print:block">
        <OmrSheet
          total={total}
          title={paper?.title ?? 'OMR Answer Sheet'}
          subjectCode={paper ? subjectMeta(paper.subjectId).code : undefined}
          prefill={settings.omrPrefill ? { set: 'A', code: paper ? subjectMeta(paper.subjectId).code : '' } : undefined}
        />
      </div>
    </div>
  );
}
