import { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  Wand2,
  Layers,
  ClipboardList,
  SlidersHorizontal,
  ArrowRight,
  Dumbbell,
  ScanLine,
  Sparkles,
  FileText,
  TrendingUp,
  LibraryBig,
} from 'lucide-react';
import { loadManifest, loadSubject, Manifest } from '../lib/bank';
import { SUBJECTS, subjectMeta, bn } from '../lib/subjects';
import { useApp } from '../lib/store';
import { timeAgo } from '../lib/util';
import { SectionTitle } from '../components/Modal';

const BUILDERS = [
  {
    mode: 'chapter',
    title: 'Chapter-wise Model Test',
    sub: 'One chapter · your counts · instant PDF',
    icon: Layers,
    tint: '#5B8CFF',
  },
  {
    mode: 'full',
    title: 'Full Model Test',
    sub: 'Official SSC-2027 board pattern',
    icon: ClipboardList,
    tint: '#7FE7DC',
  },
  {
    mode: 'mcqomr',
    title: 'Custom MCQ + OMR',
    sub: 'Chapter quotas · up to 100 · scan ready',
    icon: ScanLine,
    tint: '#FFC93C',
  },
  {
    mode: 'custom',
    title: 'Customised Paper',
    sub: 'Mix chapters with MCQ / SAQ / CQ',
    icon: SlidersHorizontal,
    tint: '#A78BFA',
  },
];

export function Dashboard() {
  const [manifest, setManifest] = useState<Manifest | null>(null);
  const [counts, setCounts] = useState<Record<string, number>>({});
  const papers = useApp((s) => s.papers);
  const results = useApp((s) => s.results);
  const nav = useNavigate();

  useEffect(() => {
    loadManifest().then(setManifest).catch(() => {});
    Promise.all(SUBJECTS.map((s) => loadSubject(s.id).then((b) => [s.id, b.mcqs.length + b.saqs.length + b.cqs.length] as const)))
      .then((rows) => setCounts(Object.fromEntries(rows)))
      .catch(() => {});
  }, []);

  const totalQ = Object.values(counts).reduce((a, b) => a + b, 0);
  const recent = papers.slice(0, 4);
  const acc =
    results.length > 0
      ? Math.round((results.reduce((a, r) => a + r.correct, 0) / Math.max(1, results.reduce((a, r) => a + r.total, 0))) * 100)
      : null;

  return (
    <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-10 py-8 lg:py-10 space-y-10">
      {/* Hero */}
      <header className="relative">
        <motion.div initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5 }}>
          <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-4">
            <Sparkles size={12} /> SSC 2027 · Question-Paper Studio
          </div>
          <h1 className="font-[family-name:var(--font-display)] text-3xl sm:text-4xl lg:text-5xl font-bold tracking-tight leading-[1.1]">
            আসসালামু আলাইকুম, Tutor.
            <br />
            <span className="text-grad">Build the paper. Run the class.</span>
          </h1>
          <p className="text-[var(--color-mute)] mt-3 max-w-xl text-[15px] leading-relaxed">
            {totalQ > 0 ? `${bn(totalQ)}টি প্রশ্ন` : 'Question bank'} · {manifest ? `${manifest.files.length} ব্যাংক` : 'loading bank'} · board-pattern
            builders · OMR scanning — all in one futuristic workspace.
          </p>
        </motion.div>

        {/* Live stats strip */}
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mt-7">
          {[
            { label: 'Questions', value: totalQ > 0 ? bn(totalQ) : '…', icon: LibraryBig },
            { label: 'Papers built', value: bn(papers.length), icon: FileText },
            { label: 'Practice sets', value: bn(results.length), icon: Dumbbell },
            { label: 'Avg accuracy', value: acc !== null ? `${acc}%` : '—', icon: TrendingUp },
          ].map((s, i) => (
            <motion.div
              key={s.label}
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.1 + i * 0.06 }}
              className="glass rounded-2xl px-4 py-3.5 flex items-center gap-3"
            >
              <span className="w-9 h-9 rounded-xl grid place-items-center bg-[rgba(var(--accent-rgb),.1)] text-[var(--accent)]">
                <s.icon size={16} />
              </span>
              <span>
                <span className="block font-[family-name:var(--font-display)] font-semibold text-xl leading-none">{s.value}</span>
                <span className="text-[11.5px] text-[var(--color-faint)] font-medium uppercase tracking-wider">{s.label}</span>
              </span>
            </motion.div>
          ))}
        </div>
      </header>

      {/* Builders */}
      <section>
        <SectionTitle
          right={
            <Link to="/studio" className="text-[13px] font-semibold text-[var(--accent)] flex items-center gap-1 hover:gap-1.5 transition-all">
              Open studio <ArrowRight size={14} />
            </Link>
          }
        >
          Paper Studio
        </SectionTitle>
        <div className="grid sm:grid-cols-2 gap-4">
          {BUILDERS.map((b, i) => (
            <motion.button
              key={b.mode}
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.05 * i }}
              onClick={() => nav(`/studio?mode=${b.mode}`)}
              className="glass group rounded-2xl p-5 text-left hover:border-[rgba(var(--accent-rgb),.4)] transition-all hover:-translate-y-0.5"
            >
              <div className="flex items-start gap-4">
                <span
                  className="w-11 h-11 rounded-xl grid place-items-center shrink-0 transition-shadow"
                  style={{ background: `linear-gradient(140deg, ${b.tint}26, ${b.tint}10)`, color: b.tint, boxShadow: `0 0 0 1px ${b.tint}40` }}
                >
                  <b.icon size={20} />
                </span>
                <span className="flex-1 min-w-0">
                  <span className="block font-[family-name:var(--font-display)] font-semibold text-[15.5px] tracking-tight">{b.title}</span>
                  <span className="block text-[13px] text-[var(--color-mute)] mt-0.5">{b.sub}</span>
                </span>
                <ArrowRight size={16} className="text-[var(--color-faint)] group-hover:text-[var(--accent)] group-hover:translate-x-1 transition-all mt-1" />
              </div>
            </motion.button>
          ))}
        </div>
      </section>

      {/* Subjects + recent */}
      <div className="grid lg:grid-cols-5 gap-6">
        <section className="lg:col-span-3">
          <SectionTitle>Question bank</SectionTitle>
          <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
            {SUBJECTS.map((s) => (
              <Link
                key={s.id}
                to={`/bank?subject=${s.id}`}
                className="glass rounded-2xl p-4 hover:-translate-y-0.5 transition-all group"
                style={{ borderColor: `${s.gradFrom}33` }}
              >
                <div className="flex items-center justify-between">
                  <span
                    className="w-9 h-9 rounded-xl grid place-items-center text-[11px] font-bold"
                    style={{ background: `linear-gradient(140deg, ${s.gradFrom}30, ${s.gradTo}18)`, color: s.gradFrom, boxShadow: `0 0 0 1px ${s.gradFrom}44` }}
                  >
                    {s.code}
                  </span>
                  <span className="text-[12px] font-semibold text-[var(--color-faint)] group-hover:text-[var(--accent)] transition-colors">
                    {counts[s.id] !== undefined ? `${bn(counts[s.id])} প্রশ্ন` : '…'}
                  </span>
                </div>
                <div className="mt-3 bn font-semibold text-[14.5px]">{s.bn}</div>
                <div className="text-[11.5px] text-[var(--color-faint)]">{s.en}</div>
              </Link>
            ))}
          </div>
        </section>

        <section className="lg:col-span-2">
          <SectionTitle
            right={
              <Link to="/papers" className="text-[13px] font-semibold text-[var(--accent)] flex items-center gap-1">
                All <ArrowRight size={14} />
              </Link>
            }
          >
            Recent papers
          </SectionTitle>
          <div className="space-y-2.5">
            {recent.length === 0 && (
              <div className="glass rounded-2xl p-6 text-center text-sm text-[var(--color-mute)]">
                No papers yet — build your first one in the studio.
              </div>
            )}
            {recent.map((p) => (
              <Link key={p.id} to={`/papers/${p.id}`} className="glass rounded-xl px-4 py-3 flex items-center gap-3 hover:border-[rgba(var(--accent-rgb),.4)] transition-all">
                <span className="w-8 h-8 rounded-lg grid place-items-center text-[10px] font-bold" style={{ background: `linear-gradient(140deg, ${subjectMeta(p.subjectId).gradFrom}30, ${subjectMeta(p.subjectId).gradTo}18)`, color: subjectMeta(p.subjectId).gradFrom }}>
                  {subjectMeta(p.subjectId).code}
                </span>
                <span className="min-w-0 flex-1">
                  <span className="block text-[13.5px] font-medium truncate">{p.title}</span>
                  <span className="text-[11.5px] text-[var(--color-faint)]">{timeAgo(p.createdAt)}</span>
                </span>
                <FileText size={14} className="text-[var(--color-faint)]" />
              </Link>
            ))}
          </div>

          <div className="grid grid-cols-2 gap-3 mt-4">
            <Link to="/practice" className="glass rounded-xl p-3.5 flex items-center gap-2.5 text-[13px] font-semibold hover:border-[rgba(var(--accent-rgb),.4)] transition-all">
              <Dumbbell size={16} className="text-[var(--accent)]" /> Practice
            </Link>
            <Link to="/mimi" className="glass rounded-xl p-3.5 flex items-center gap-2.5 text-[13px] font-semibold hover:border-[rgba(var(--accent-rgb),.4)] transition-all">
              <Sparkles size={16} className="text-[var(--color-violet)]" /> Ask MiMi
            </Link>
          </div>
        </section>
      </div>
    </div>
  );
}
