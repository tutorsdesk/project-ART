import { useEffect, useMemo, useRef, useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { motion, AnimatePresence } from 'framer-motion';
import { Dumbbell, Play, CheckCircle2, XCircle, SkipForward, RotateCcw, Trophy, ArrowRight } from 'lucide-react';
import { loadSubject, chaptersOf } from '../lib/bank';
import { RawQuestion, isMcq, PracticeResult } from '../lib/types';
import { SUBJECTS, subjectMeta, bn, TYPE_LABEL } from '../lib/subjects';
import { QuestionBody, OptionList, Explain } from '../components/QuestionView';
import { SectionTitle } from '../components/Modal';
import { shuffle, uid, cn } from '../lib/util';
import { useApp } from '../lib/store';

type Stage = 'setup' | 'run' | 'done';

export function PracticePage() {
  const [params] = useSearchParams();
  const nav = useNavigate();

  const [subject, setSubject] = useState(params.get('subject') || 'physics');
  const [type, setType] = useState<'mcq' | 'saq'>('mcq');
  const [chapter, setChapter] = useState('all');
  const [count, setCount] = useState(15);
  const [chapters, setChapters] = useState<string[]>([]);
  const [pool, setPool] = useState<RawQuestion[]>([]);

  const [stage, setStage] = useState<Stage>('setup');
  const [queue, setQueue] = useState<RawQuestion[]>([]);
  const [idx, setIdx] = useState(0);
  const [picked, setPicked] = useState<number | null>(null);
  const [revealed, setRevealed] = useState(false);
  const [correctN, setCorrectN] = useState(0);
  const [wrongN, setWrongN] = useState(0);
  const [skippedN, setSkippedN] = useState(0);
  const [result, setResult] = useState<PracticeResult | null>(null);
  const addResult = useApp((s) => s.addResult);
  const topRef = useRef<HTMLDivElement>(null);

  // Load bank for subject
  useEffect(() => {
    let alive = true;
    Promise.all([loadSubject(subject), chaptersOf(subject, ['mcq', 'saq'])]).then(([b, ch]) => {
      if (!alive) return;
      setChapters(ch);
      setPool(type === 'mcq' ? b.mcqs : b.saqs);
      setChapter('all');
    });
    return () => {
      alive = false;
    };
  }, [subject, type]);

  const eligible = useMemo(() => (chapter === 'all' ? pool : pool.filter((q) => q.chapter === chapter)), [pool, chapter]);

  const start = () => {
    const pickedQs = shuffle([...eligible]).slice(0, Math.min(count, eligible.length));
    if (!pickedQs.length) return;
    setQueue(pickedQs);
    setIdx(0);
    setPicked(null);
    setRevealed(false);
    setCorrectN(0);
    setWrongN(0);
    setSkippedN(0);
    setResult(null);
    setStage('run');
    window.scrollTo({ top: 0 });
  };

  const q = queue[idx];

  const answer = (opt: number | null) => {
    if (!q || revealed) return;
    if (opt === null) {
      setSkippedN((n) => n + 1);
      setPicked(null);
    } else {
      setPicked(opt);
      if (isMcq(q)) {
        if (opt === q.payload.correctIndex) setCorrectN((n) => n + 1);
        else setWrongN((n) => n + 1);
      } else {
        // SAQ self-assessment: 0 = "I could answer", -1 = "I couldn't"
        if (opt === 0) setCorrectN((n) => n + 1);
        else setWrongN((n) => n + 1);
      }
    }
    setRevealed(true);
  };

  const next = () => {
    if (idx + 1 >= queue.length) {
      // finish
      const r: PracticeResult = {
        id: uid(),
        at: Date.now(),
        subjectId: subject,
        chapter: chapter === 'all' ? undefined : chapter,
        type: 'mcq',
        total: queue.length,
        correct: correctN,
        wrong: wrongN,
        skipped: skippedN,
      };
      addResult(r);
      setResult(r);
      setStage('done');
      return;
    }
    setIdx((i) => i + 1);
    setPicked(null);
    setRevealed(false);
    topRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  // ── Setup ──────────────────────────────────────────────────────────────
  if (stage === 'setup') {
    return (
      <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-7">
        <header>
          <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-3">
            <Dumbbell size={12} /> Instant feedback · explanations
          </div>
          <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold tracking-tight">
            Practice <span className="text-grad">Arena</span>
          </h1>
          <p className="text-[var(--color-mute)] text-[14.5px] mt-2">
            Drill any chapter with exam-style MCQs — every answer explains itself.
          </p>
        </header>

        <div className="glass rounded-2xl p-5 space-y-5">
          <div>
            <Label>বিষয় / Subject</Label>
            <div className="flex flex-wrap gap-2 mt-2">
              {SUBJECTS.map((s) => (
                <button
                  key={s.id}
                  onClick={() => setSubject(s.id)}
                  className={cn(
                    'px-4 py-2 rounded-xl text-[13px] font-semibold border transition-all bn',
                    subject === s.id
                      ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)]'
                      : 'border-[rgba(139,151,184,.18)] text-[var(--color-mute)] hover:text-[var(--color-ink)]',
                  )}
                >
                  {s.bn}
                </button>
              ))}
            </div>
          </div>

          <div className="grid sm:grid-cols-2 gap-4">
            <div>
              <Label>অধ্যায় / Chapter</Label>
              <select className="field mt-2" value={chapter} onChange={(e) => setChapter(e.target.value)}>
                <option value="all">সব অধ্যায়</option>
                {chapters.map((c) => (
                  <option key={c} value={c}>
                    {c}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <Label>Question type</Label>
              <div className="flex gap-2 mt-2">
                {(['mcq', 'saq'] as const).map((t) => (
                  <button
                    key={t}
                    onClick={() => setType(t)}
                    className={cn(
                      'flex-1 px-3 py-2.5 rounded-xl text-[13px] font-semibold border transition-all',
                      type === t ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)] text-[var(--accent)]' : 'border-[rgba(139,151,184,.18)] text-[var(--color-mute)]',
                    )}
                  >
                    {TYPE_LABEL[t].bn}
                  </button>
                ))}
              </div>
            </div>
          </div>

          <div>
            <Label>
              প্রশ্ন সংখ্যা — <span className="text-[var(--accent)] font-bold">{bn(count)}</span>
            </Label>
            <input
              type="range"
              min={5}
              max={50}
              step={5}
              value={count}
              onChange={(e) => setCount(Number(e.target.value))}
              className="w-full mt-3 accent-[var(--accent)]"
            />
            <div className="flex justify-between text-[11px] text-[var(--color-faint)] mt-1">
              <span>৫</span>
              <span>৫০</span>
            </div>
          </div>

          <div className="flex items-center justify-between gap-4 pt-1">
            <span className="text-[13px] text-[var(--color-mute)]">
              {eligible.length ? `${bn(Math.min(count, eligible.length))}টি প্রশ্ন প্রস্তুত` : 'এই ফিল্টারে প্রশ্ন নেই'}
            </span>
            <button className="btn btn-primary" disabled={!eligible.length} onClick={start}>
              <Play size={16} /> শুরু করুন
            </button>
          </div>
        </div>

        <RecentResults />
      </div>
    );
  }

  // ── Done ───────────────────────────────────────────────────────────────
  if (stage === 'done' && result) {
    const pct = Math.round((result.correct / result.total) * 100);
    const verdict = pct >= 80 ? 'Outstanding!' : pct >= 60 ? 'Good run' : pct >= 40 ? 'Keep grinding' : 'Needs work';
    return (
      <div className="max-w-2xl mx-auto px-4 sm:px-6 py-10">
        <motion.div initial={{ opacity: 0, scale: 0.95 }} animate={{ opacity: 1, scale: 1 }} className="glass-hi rounded-3xl p-8 text-center space-y-6">
          <div className="w-20 h-20 mx-auto rounded-3xl grid place-items-center glow-accent" style={{ background: 'linear-gradient(140deg,var(--accent),var(--accent-2))' }}>
            <Trophy size={34} className="text-[#06101a]" />
          </div>
          <div>
            <div className="font-[family-name:var(--font-display)] text-3xl font-bold tracking-tight">{verdict}</div>
            <div className="text-[var(--color-mute)] text-sm mt-1">
              {subjectMeta(result.subjectId).bn}
              {result.chapter ? ` · ${result.chapter}` : ''}
            </div>
          </div>

          <div className="text-6xl font-[family-name:var(--font-display)] font-bold text-grad">{pct}%</div>

          <div className="grid grid-cols-3 gap-3">
            <Stat icon={<CheckCircle2 size={15} />} value={bn(result.correct)} label="সঠিক" tone="text-[var(--color-lime)]" />
            <Stat icon={<XCircle size={15} />} value={bn(result.wrong)} label="ভুল" tone="text-[var(--color-rose)]" />
            <Stat icon={<SkipForward size={15} />} value={bn(result.skipped)} label="বাদ" tone="text-[var(--color-amber)]" />
          </div>

          <div className="flex flex-wrap gap-3 justify-center pt-1">
            <button className="btn btn-primary" onClick={start}>
              <RotateCcw size={15} /> আবার চেষ্টা
            </button>
            <button className="btn btn-ghost" onClick={() => setStage('setup')}>
              নতুন সেটআপ
            </button>
            <button className="btn btn-ghost" onClick={() => nav('/bank')}>
              ব্যাংকে যান <ArrowRight size={15} />
            </button>
          </div>
        </motion.div>
      </div>
    );
  }

  // ── Run ────────────────────────────────────────────────────────────────
  const progress = ((idx + (revealed ? 1 : 0)) / queue.length) * 100;
  return (
    <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-5" ref={topRef}>
      {/* Progress HUD */}
      <div className="flex items-center gap-4">
        <div className="flex-1">
          <div className="flex justify-between text-[12px] font-semibold text-[var(--color-mute)] mb-1.5">
            <span>
              প্রশ্ন {bn(idx + 1)} / {bn(queue.length)}
            </span>
            <span className="text-[var(--accent)]">
              ✓ {bn(correctN)} · ✗ {bn(wrongN)}
            </span>
          </div>
          <div className="h-2 rounded-full bg-[rgba(139,151,184,.14)] overflow-hidden">
            <motion.div
              className="h-full rounded-full"
              style={{ background: 'linear-gradient(90deg,var(--accent),var(--accent-2))' }}
              animate={{ width: `${progress}%` }}
              transition={{ type: 'spring', stiffness: 120, damping: 20 }}
            />
          </div>
        </div>
        <button
          className="btn btn-ghost !py-2 text-[13px]"
          onClick={() => setStage('setup')}
        >
          বন্ধ
        </button>
      </div>

      <AnimatePresence mode="wait">
        <motion.article
          key={idx}
          initial={{ opacity: 0, x: 24 }}
          animate={{ opacity: 1, x: 0 }}
          exit={{ opacity: 0, x: -24 }}
          transition={{ duration: 0.22 }}
          className="glass rounded-2xl p-5 sm:p-6 space-y-4"
        >
          <div className="flex items-center gap-2 text-[12px] text-[var(--color-faint)] font-semibold uppercase tracking-wider">
            <span className="chip border border-[rgba(139,151,184,.22)] text-[var(--color-mute)] normal-case">{q?.chapter}</span>
          </div>

          {q && <QuestionBody q={q} />}

          {q && isMcq(q) && (
            <OptionList
              payload={q.payload}
              picked={picked ?? undefined}
              reveal={revealed}
              onPick={(i) => answer(i)}
            />
          )}
          {q && !isMcq(q) && (
            <div className="space-y-3">
              <details className="rounded-xl border border-[rgba(127,231,220,.25)] bg-[rgba(127,231,220,.05)]">
                <summary className="cursor-pointer px-4 py-3 text-[13.5px] font-semibold text-[var(--accent)] select-none">উত্তর লিখে নিজে মিলিয়ে দেখুন</summary>
                <div className="px-4 pb-4 text-[14.5px] bn">{(q.payload as { answer: string }).answer}</div>
              </details>
              {!revealed && (
                <div className="flex gap-3">
                  <button className="btn btn-primary flex-1" onClick={() => answer(0)}>
                    <CheckCircle2 size={15} /> পারেছি
                  </button>
                  <button className="btn btn-ghost flex-1" onClick={() => answer(-1)}>
                    <XCircle size={15} /> পারিনি
                  </button>
                </div>
              )}
            </div>
          )}

          {revealed && q && (
            <motion.div initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} className="space-y-3 pt-1">
              {isMcq(q) && (
                <div
                  className={cn(
                    'flex items-center gap-2 text-[13.5px] font-bold',
                    picked === q.payload.correctIndex ? 'text-[var(--color-lime)]' : 'text-[var(--color-rose)]',
                  )}
                >
                  {picked === q.payload.correctIndex ? <CheckCircle2 size={16} /> : <XCircle size={16} />}
                  {picked === q.payload.correctIndex ? 'সঠিক উত্তর!' : `সঠিক উত্তর — ${['ক', 'খ', 'গ', 'ঘ'][q.payload.correctIndex]}`}
                </div>
              )}
              <Explain q={q} />
              <button className="btn btn-primary w-full" onClick={next}>
                {idx + 1 >= queue.length ? 'ফলাফল দেখুন' : 'পরের প্রশ্ন'} <ArrowRight size={15} />
              </button>
            </motion.div>
          )}
        </motion.article>
      </AnimatePresence>
    </div>
  );
}

function Label({ children }: { children: React.ReactNode }) {
  return <div className="text-[12px] font-semibold uppercase tracking-wider text-[var(--color-faint)]">{children}</div>;
}

function Stat({ icon, value, label, tone }: { icon: React.ReactNode; value: string; label: string; tone: string }) {
  return (
    <div className="rounded-xl border border-[rgba(139,151,184,.16)] bg-[rgba(5,7,14,.4)] py-3">
      <div className={cn('flex items-center justify-center gap-1.5 font-[family-name:var(--font-display)] text-xl font-bold', tone)}>
        {icon} {value}
      </div>
      <div className="text-[11px] text-[var(--color-faint)] mt-0.5">{label}</div>
    </div>
  );
}

function RecentResults() {
  const results = useApp((s) => s.results).slice(0, 5);
  if (!results.length) return null;
  return (
    <section>
      <SectionTitle>Recent sessions</SectionTitle>
      <div className="space-y-2">
        {results.map((r) => {
          const pct = Math.round((r.correct / r.total) * 100);
          return (
            <div key={r.id} className="glass rounded-xl px-4 py-3 flex items-center gap-3">
              <span
                className="w-11 h-11 rounded-xl grid place-items-center font-[family-name:var(--font-display)] font-bold text-[13px]"
                style={{
                  color: pct >= 70 ? 'var(--color-lime)' : pct >= 45 ? 'var(--color-amber)' : 'var(--color-rose)',
                  background: 'rgba(139,151,184,.07)',
                  border: '1px solid rgba(139,151,184,.16)',
                }}
              >
                {pct}%
              </span>
              <span className="flex-1 min-w-0">
                <span className="block text-[13.5px] font-medium truncate">
                  {subjectMeta(r.subjectId).bn} {r.chapter ? `· ${r.chapter}` : ''}
                </span>
                <span className="text-[11.5px] text-[var(--color-faint)]">
                  {bn(r.correct)}/{bn(r.total)} সঠিক · {new Date(r.at).toLocaleString()}
                </span>
              </span>
            </div>
          );
        })}
      </div>
    </section>
  );
}
