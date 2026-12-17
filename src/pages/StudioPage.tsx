import { useEffect, useMemo, useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { motion, AnimatePresence } from 'framer-motion';
import { Wand2, Play, Save, Printer, Check, Minus, Plus, AlertTriangle } from 'lucide-react';
import { SUBJECTS, subjectMeta, bn } from '../lib/subjects';
import { chaptersOf, loadSubject } from '../lib/bank';
import { buildChapterTest, buildFullModel, buildMcqOmr, buildCustom } from '../lib/build';
import type { ChapterSpec } from '../lib/build';
import type { PaperQuestion, SavedPaper, BuilderMode } from '../lib/types';
import { QuestionBody } from '../components/QuestionView';
import { patternFor } from '../lib/patterns';
import { useApp } from '../lib/store';
import { cn, uid } from '../lib/util';

const MODES: { id: BuilderMode; label: string; hint: string }[] = [
  { id: 'chapter', label: 'Chapter Model Test', hint: 'একটি অধ্যায় থেকে' },
  { id: 'full', label: 'Full Model Test', hint: 'বোর্ড প্যাটার্ন অনুযায়ী' },
  { id: 'mcqomr', label: 'MCQ + OMR', hint: 'চ্যাপ্টার-কোটা · OMRসহ' },
  { id: 'custom', label: 'Customised', hint: 'মিক্স চ্যাপ্টার' },
];

export function StudioPage() {
  const [params, setParams] = useSearchParams();
  const mode = (params.get('mode') as BuilderMode) || 'chapter';
  const nav = useNavigate();
  const settings = useApp((s) => s.settings);
  const savePaper = useApp((s) => s.savePaper);

  const [subject, setSubject] = useState('physics');
  const [chapters, setChapters] = useState<string[]>([]);
  const [avail, setAvail] = useState<Record<string, { mcq: number; saq: number; cq: number }>>({});
  const [loadingChapters, setLoadingChapters] = useState(true);

  // chapter mode
  const [chapter, setChapter] = useState('');
  const [mcqN, setMcqN] = useState(25);
  const [saqN, setSaqN] = useState(5);
  const [cqN, setCqN] = useState(2);

  // mcqomr mode
  const [specs, setSpecs] = useState<Record<string, number>>({});

  // custom mode
  const [selChapters, setSelChapters] = useState<string[]>([]);

  const [title, setTitle] = useState('');
  const [busy, setBusy] = useState(false);
  const [paper, setPaper] = useState<SavedPaper | null>(null);
  const [saved, setSaved] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => {
    setLoadingChapters(true);
    Promise.all([chaptersOf(subject), loadSubject(subject)]).then(([ch, bank]) => {
      const map: Record<string, { mcq: number; saq: number; cq: number }> = {};
      const bumpT = (c: string, t: 'mcq' | 'saq' | 'cq') => {
        (map[c] ??= { mcq: 0, saq: 0, cq: 0 })[t]++;
      };
      bank.mcqs.forEach((q) => bumpT(q.chapter, 'mcq'));
      bank.saqs.forEach((q) => bumpT(q.chapter, 'saq'));
      bank.cqs.forEach((q) => bumpT(q.chapter, 'cq'));
      setChapters(ch);
      setAvail(map);
      setChapter(ch[0] ?? '');
      setSelChapters([]);
      setSpecs({});
      setLoadingChapters(false);
    });
  }, [subject]);

  useEffect(() => {
    setPaper(null);
    setSaved(false);
    setError('');
    setTitle(defaultTitle(mode, subject));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [mode, subject]);

  const pat = patternFor(subject);
  const meta = subjectMeta(subject);

  const specList: ChapterSpec[] = useMemo(
    () => Object.entries(specs).filter(([, n]) => n > 0).map(([chapterName, n]) => ({ chapter: chapterName, mcq: n, saq: 0, cq: 0 })),
    [specs],
  );
  const omrTotal = specList.reduce((a, s) => a + s.mcq, 0);

  const generate = async () => {
    setBusy(true);
    setError('');
    setSaved(false);
    try {
      const base = {
        title: title.trim() || defaultTitle(mode, subject),
        subjectId: subject,
        mode,
        watermark: !settings.pro,
      };
      let p: SavedPaper;
      if (mode === 'chapter') {
        p = await buildChapterTest({ ...base, chapter, mcq: mcqN, saq: saqN, cq: cqN });
      } else if (mode === 'full') {
        p = await buildFullModel({ ...base });
      } else if (mode === 'mcqomr') {
        p = await buildMcqOmr({ ...base, specs: specList.map((s) => ({ chapter: s.chapter, count: s.mcq })), omr: true });
      } else {
        p = await buildCustom({ ...base, chapters: selChapters, mcq: mcqN, saq: saqN, cq: cqN });
      }
      if (!p.sections.length) throw new Error('এই নির্বাচনে কোনো প্রশ্ন পাওয়া যায়নি — অধ্যায়/সংখ্যা পরিবর্তন করুন।');
      setPaper(p);
      setSaved(false);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Generation failed');
    } finally {
      setBusy(false);
    }
  };

  const save = () => {
    if (!paper) return;
    savePaper(paper);
    setSaved(true);
  };

  const print = () => {
    if (!paper) return;
    savePaper(paper);
    nav(`/papers/${paper.id}/print`);
  };

  const bump = (key: string, next: number) => setSpecs((s) => ({ ...s, [key]: Math.max(0, Math.min(25, next)) }));

  return (
    <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-6">
      <header>
        <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-3">
          <Wand2 size={12} /> 4 builders · PDF & print · OMR ready
        </div>
        <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold tracking-tight">
          Paper <span className="text-grad">Studio</span>
        </h1>
      </header>

      {/* Mode tabs */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
        {MODES.map((m) => (
          <button
            key={m.id}
            onClick={() => setParams({ mode: m.id })}
            className={cn(
              'rounded-xl border px-3 py-3 text-left transition-all',
              mode === m.id
                ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.1)] shadow-[0_0_24px_-12px_rgba(var(--accent-rgb),.8)]'
                : 'border-[rgba(139,151,184,.16)] hover:border-[rgba(139,151,184,.35)]',
            )}
          >
            <span className="block text-[13px] font-semibold">{m.label}</span>
            <span className="block text-[11px] text-[var(--color-faint)] mt-0.5">{m.hint}</span>
          </button>
        ))}
      </div>

      <div className="grid lg:grid-cols-[380px,1fr] gap-6 items-start">
        {/* ── Config panel ─────────────────────────────────────────── */}
        <div className="glass rounded-2xl p-5 space-y-5 lg:sticky lg:top-6">
          <div>
            <Label>বিষয় / Subject</Label>
            <div className="grid grid-cols-2 gap-2 mt-2">
              {SUBJECTS.map((s) => (
                <button
                  key={s.id}
                  onClick={() => setSubject(s.id)}
                  className={cn(
                    'px-3 py-2 rounded-lg text-[12.5px] font-semibold border transition-all bn truncate',
                    subject === s.id ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)]' : 'border-[rgba(139,151,184,.16)] text-[var(--color-mute)] hover:text-[var(--color-ink)]',
                  )}
                >
                  {s.bn}
                </button>
              ))}
            </div>
          </div>

          {/* ── mode-specific controls ─────────────────────────────── */}
          {mode === 'chapter' && (
            <>
              <div>
                <Label>অধ্যায় / Chapter</Label>
                <select className="field mt-2" value={chapter} onChange={(e) => setChapter(e.target.value)} disabled={loadingChapters}>
                  {chapters.map((c) => {
                    const a = avail[c] ?? { mcq: 0, saq: 0, cq: 0 };
                    const bits = [a.mcq && `MCQ ${a.mcq}`, a.saq && `SAQ ${a.saq}`, a.cq && `CQ ${a.cq}`]
                      .filter(Boolean)
                      .join(' · ');
                    return (
                      <option key={c} value={c}>
                        {c} — {bits || 'no questions'}
                      </option>
                    );
                  })}
                </select>
              </div>
              <div className="grid grid-cols-3 gap-2.5">
                <Stepper label="MCQ" value={mcqN} onChange={setMcqN} max={100} />
                <Stepper label="SAQ" value={saqN} onChange={setSaqN} max={30} />
                <Stepper label="CQ" value={cqN} onChange={setCqN} max={15} />
              </div>
            </>
          )}

          {mode === 'full' && (
            <div className="rounded-xl border border-[rgba(91,140,255,.28)] bg-[rgba(91,140,255,.06)] p-4 space-y-2">
              <div className="text-[12px] font-bold uppercase tracking-wider text-[#93b4ff]">Board pattern · {meta.code}</div>
              <p className="text-[13.5px] bn text-[var(--color-ink)]/85 leading-relaxed">{pat.note}</p>
              <div className="flex flex-wrap gap-1.5 pt-1">
                {pat.mcqCount > 0 && <span className="chip border border-[rgba(139,151,184,.25)] text-[var(--color-mute)]">MCQ {bn(pat.mcqCount)}</span>}
                {pat.saqCount > 0 && <span className="chip border border-[rgba(139,151,184,.25)] text-[var(--color-mute)]">SAQ {bn(pat.saqCount)} → উত্তর {bn(pat.saqAnswerCount)}</span>}
                {pat.cqCount > 0 && <span className="chip border border-[rgba(139,151,184,.25)] text-[var(--color-mute)]">CQ {bn(pat.cqCount)} → উত্তর {bn(pat.cqAnswerCount)}</span>}
                {pat.practicalMarks > 0 && <span className="chip border border-[rgba(255,201,60,.3)] text-[var(--color-amber)]">ব্যবহারিক {bn(pat.practicalMarks)}</span>}
              </div>
            </div>
          )}

          {mode === 'mcqomr' && (
            <div className="space-y-2.5">
              <div className="flex items-center justify-between">
                <Label>প্রতি অধ্যায়ে MCQ</Label>
                <span className={cn('text-[12px] font-bold', omrTotal > 100 ? 'text-[var(--color-rose)]' : 'text-[var(--accent)]')}>
                  মোট {bn(omrTotal)} / ১০০
                </span>
              </div>
              <div className="max-h-[280px] overflow-y-auto space-y-1.5 pr-1">
                {chapters.map((c) => (
                  <div key={c} className="flex items-center gap-2 rounded-lg border border-[rgba(139,151,184,.14)] px-2.5 py-1.5 bg-[rgba(5,7,14,.35)]">
                    <span className="flex-1 text-[12.5px] bn truncate" title={c}>
                      {c}
                      <span className="text-[var(--color-faint)]"> · {bn(avail[c]?.mcq ?? 0)}</span>
                    </span>
                    <button className="w-6 h-6 rounded-md grid place-items-center bg-[rgba(139,151,184,.12)] hover:bg-[rgba(139,151,184,.22)]" onClick={() => bump(c, (specs[c] ?? 0) - 1)}>
                      <Minus size={12} />
                    </button>
                    <span className="w-6 text-center text-[13px] font-bold">{bn(specs[c] ?? 0)}</span>
                    <button className="w-6 h-6 rounded-md grid place-items-center bg-[rgba(var(--accent-rgb),.16)] hover:bg-[rgba(var(--accent-rgb),.28)]" onClick={() => bump(c, (specs[c] ?? 0) + 1)}>
                      <Plus size={12} />
                    </button>
                  </div>
                ))}
              </div>
              <p className="text-[11.5px] text-[var(--color-faint)]">OMR শিট স্বয়ংক্রিয়ভাবে যুক্ত হবে · সর্বোচ্চ ১০০টি</p>
            </div>
          )}

          {mode === 'custom' && (
            <>
              <div>
                <Label>অধ্যায় নির্বাচন (খালি = সব)</Label>
                <div className="flex flex-wrap gap-1.5 mt-2 max-h-[160px] overflow-y-auto">
                  {chapters.map((c) => {
                    const on = selChapters.includes(c);
                    return (
                      <button
                        key={c}
                        title={`MCQ ${avail[c]?.mcq ?? 0} · SAQ ${avail[c]?.saq ?? 0} · CQ ${avail[c]?.cq ?? 0}`}
                        onClick={() => setSelChapters((s) => (on ? s.filter((x) => x !== c) : [...s, c]))}
                        className={cn(
                          'px-2.5 py-1.5 rounded-lg text-[11.5px] border transition-all bn text-left max-w-full truncate',
                          on ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)] text-[var(--color-ink)]' : 'border-[rgba(139,151,184,.16)] text-[var(--color-mute)]',
                        )}
                      >
                        {c}
                      </button>
                    );
                  })}
                </div>
              </div>
              <div className="grid grid-cols-3 gap-2.5">
                <Stepper label="MCQ" value={mcqN} onChange={setMcqN} max={100} />
                <Stepper label="SAQ" value={saqN} onChange={setSaqN} max={30} />
                <Stepper label="CQ" value={cqN} onChange={setCqN} max={15} />
              </div>
            </>
          )}

          <div>
            <Label>প্রশ্নপত্রের নাম</Label>
            <input className="field mt-2" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="e.g. মডেল টেস্ট ০১" />
          </div>

          {error && (
            <div className="rounded-xl border border-[rgba(251,113,133,.35)] bg-[rgba(251,113,133,.08)] px-4 py-3 text-[13px] text-[#fda4af] flex gap-2">
              <AlertTriangle size={15} className="shrink-0 mt-0.5" /> {error}
            </div>
          )}

          {mode === 'chapter' && avail[chapter] && (
            (() => {
              const a = avail[chapter];
              const short = (mcqN > a.mcq ? `MCQ ${a.mcq}/${mcqN} ` : '') + (saqN > a.saq ? `SAQ ${a.saq}/${saqN} ` : '') + (cqN > a.cq ? `CQ ${a.cq}/${cqN}` : '');
              const shortTrim = short.trim();
              return shortTrim ? (
                <div className="rounded-xl border border-[rgba(255,201,60,.3)] bg-[rgba(255,201,60,.06)] px-3.5 py-2.5 text-[12.5px] text-[var(--color-amber)] bn">
                  সীমিত সংখ্যা: এই অধ্যায়ে {shortTrim} — বাকিটা ঐ অনুযায়ী আসবে।
                </div>
              ) : null;
            })()
          )}

          <button className="btn btn-primary w-full !py-3" onClick={generate} disabled={busy}>
            {busy ? 'Generating…' : 'প্রশ্নপত্র তৈরি করুন'} {!busy && <Play size={16} />}
          </button>
        </div>

        {/* ── Preview ──────────────────────────────────────────────── */}
        <div>
          <AnimatePresence mode="wait">
            {!paper ? (
              <motion.div key="ph" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} className="glass rounded-2xl py-20 px-6 text-center">
                <div className="w-16 h-16 mx-auto rounded-2xl grid place-items-center bg-[rgba(var(--accent-rgb),.09)] text-[var(--accent)] mb-4">
                  <Wand2 size={28} />
                </div>
                <div className="font-[family-name:var(--font-display)] font-semibold text-lg">Live preview</div>
                <p className="text-[13.5px] text-[var(--color-mute)] mt-1.5 max-w-sm mx-auto">
                  Configure the left panel and hit generate — your board-ready paper appears here, printable to PDF.
                </p>
              </motion.div>
            ) : (
              <motion.div key="paper" initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} className="space-y-4">
                <div className="glass rounded-2xl px-5 py-4 flex flex-wrap items-center gap-3">
                  <div className="min-w-0 flex-1">
                    <div className="font-[family-name:var(--font-display)] font-semibold truncate">{paper.title}</div>
                    <div className="text-[12px] text-[var(--color-faint)]">
                      {meta.bn} · {paper.sections.reduce((n, s) => n + s.questions.length, 0)}টি প্রশ্ন
                      {paper.omr ? ` · OMR ${bn(paper.omrTotal ?? 0)}` : ''}
                    </div>
                  </div>
                  <button className="btn btn-ghost" onClick={save} disabled={saved}>
                    {saved ? <Check size={15} /> : <Save size={15} />} {saved ? 'Saved' : 'Save'}
                  </button>
                  <button className="btn btn-primary" onClick={print}>
                    <Printer size={15} /> PDF / Print
                  </button>
                </div>

                <article className="paper-page glass rounded-2xl p-6 sm:p-8 space-y-7">
                  <div className="text-center space-y-1 border-b border-[rgba(139,151,184,.18)] pb-5">
                    <div className="text-[12px] uppercase tracking-[0.25em] text-[var(--color-faint)]">Tutor's Desk · SSC 2027</div>
                    <div className="font-[family-name:var(--font-display)] text-xl font-bold">{paper.title}</div>
                    <div className="text-[13.5px] bn text-[var(--color-mute)]">
                      {meta.bn} {paper.patternNote ? `· ${paper.patternNote}` : ''}
                    </div>
                  </div>

                  {paper.sections.map((sec, si) => (
                    <section key={si} className="space-y-4">
                      <div className="flex items-baseline justify-between gap-3 border-b border-[rgba(139,151,184,.14)] pb-2">
                        <h3 className="font-[family-name:var(--font-display)] font-semibold text-[15px] bn">{sec.label}</h3>
                        {sec.note && <span className="text-[12px] text-[var(--color-faint)] bn text-right">{sec.note}</span>}
                      </div>
                      <div className="space-y-5">
                        {sec.questions.map((pq, i) => (
                          <PreviewQ key={pq.qid + i} q={pq} showAnswer={sec.kind !== 'mcq' || settings.pro} />
                        ))}
                      </div>
                    </section>
                  ))}

                  {!settings.pro && (
                    <div className="text-center text-[12px] text-[var(--color-faint)] border-t border-[rgba(139,151,184,.14)] pt-4">
                      Generated with Tutor's Desk Nova
                    </div>
                  )}
                </article>
              </motion.div>
            )}
          </AnimatePresence>
        </div>
      </div>
    </div>
  );
}

function PreviewQ({ q, showAnswer }: { q: PaperQuestion; showAnswer: boolean }) {
  // Rehydrate into RawQuestion-ish shape for the shared renderer.
  const raw =
    q.type === 'mcq'
      ? { id: q.qid, type: 'mcq', bank: '', subjectId: '', chapter: q.chapter, source: '', sourceLabel: q.sourceLabel, payload: { questionText: q.text ?? '', options: q.options ?? [], correctIndex: q.correctIndex ?? 0, explanation: q.explanation } }
      : q.type === 'saq'
        ? { id: q.qid, type: 'saq', bank: '', subjectId: '', chapter: q.chapter, source: '', sourceLabel: q.sourceLabel, payload: { questionText: q.text ?? '', answer: q.answer ?? '', explanation: q.explanation } }
        : {
            id: q.qid,
            type: 'cq',
            bank: '',
            subjectId: '',
            chapter: q.chapter,
            source: '',
            sourceLabel: q.sourceLabel,
            payload: { stem: q.stem, questionK: q.qk ?? '', questionKh: q.qkh ?? '', questionG: q.qg, questionGh: q.qgh, marks: q.marks ?? [1, 2, 3, 4] },
          };
  return (
    <div className="flex gap-3">
      <span className="shrink-0 w-7 h-7 rounded-lg grid place-items-center text-[12.5px] font-bold bg-[rgba(139,151,184,.1)] border border-[rgba(139,151,184,.2)]">
        {bn(q.serial ?? 0)}
      </span>
      <div className="flex-1 min-w-0">
        <QuestionBody q={raw as never} />
        {q.type === 'mcq' && showAnswer && q.correctIndex !== undefined && (
          <div className="mt-1.5 text-[12px] font-bold text-[var(--color-lime)]">উত্তর: {['ক', 'খ', 'গ', 'ঘ'][q.correctIndex]}</div>
        )}
        {q.type === 'saq' && showAnswer && q.answer && (
          <details className="mt-1.5 text-[12.5px] text-[var(--color-mute)]">
            <summary className="cursor-pointer text-[var(--accent)] font-semibold">উত্তর</summary>
            <div className="bn mt-1">{q.answer}</div>
          </details>
        )}
      </div>
    </div>
  );
}

function Label({ children }: { children: React.ReactNode }) {
  return <div className="text-[12px] font-semibold uppercase tracking-wider text-[var(--color-faint)]">{children}</div>;
}

function Stepper({ label, value, onChange, max }: { label: string; value: number; onChange: (n: number) => void; max: number }) {
  return (
    <div className="rounded-xl border border-[rgba(139,151,184,.16)] bg-[rgba(5,7,14,.4)] p-2.5 text-center">
      <div className="text-[10.5px] font-bold uppercase tracking-wider text-[var(--color-faint)]">{label}</div>
      <div className="flex items-center justify-center gap-1.5 mt-1.5">
        <button className="w-6 h-6 rounded-md grid place-items-center bg-[rgba(139,151,184,.12)] hover:bg-[rgba(139,151,184,.24)]" onClick={() => onChange(Math.max(0, value - 1))}>
          <Minus size={12} />
        </button>
        <span className="w-7 font-[family-name:var(--font-display)] font-bold">{bn(value)}</span>
        <button className="w-6 h-6 rounded-md grid place-items-center bg-[rgba(var(--accent-rgb),.16)] hover:bg-[rgba(var(--accent-rgb),.3)]" onClick={() => onChange(Math.min(max, value + 1))}>
          <Plus size={12} />
        </button>
      </div>
    </div>
  );
}

function defaultTitle(mode: BuilderMode, subject: string): string {
  const s = subjectMeta(subject).bn;
  const n = bn(Math.floor(Math.random() * 90) + 10);
  switch (mode) {
    case 'chapter':
      return `${s} — অধ্যায় মডেল টেস্ট ${n}`;
    case 'full':
      return `${s} — ফুল মডেল টেস্ট ${n}`;
    case 'mcqomr':
      return `${s} — কাস্টম MCQ টেস্ট ${n}`;
    default:
      return `${s} — কাস্টমাইজড পেপার ${n}`;
  }
}
