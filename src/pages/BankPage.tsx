import { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Search, LibraryBig, ChevronLeft, ChevronRight, Dumbbell } from 'lucide-react';
import { loadSubject, chaptersOf } from '../lib/bank';
import { RawQuestion, QType } from '../lib/types';
import { SUBJECTS, subjectMeta } from '../lib/subjects';
import { QuestionView } from '../components/QuestionView';
import { EmptyState, SectionTitle } from '../components/Modal';
import { cn } from '../lib/util';
import { useNavigate } from 'react-router-dom';

const PAGE = 25;

export function BankPage() {
  const [params, setParams] = useSearchParams();
  const subject = params.get('subject') || 'physics';
  const initialQ = params.get('q') || '';
  const [term, setTerm] = useState(initialQ);
  const [type, setType] = useState<QType | 'all'>('all');
  const [chapter, setChapter] = useState('all');
  const [chapters, setChapters] = useState<string[]>([]);
  const [rows, setRows] = useState<RawQuestion[]>([]);
  const [loading, setLoading] = useState(true);
  const [page, setPage] = useState(0);
  const nav = useNavigate();

  useEffect(() => {
    let alive = true;
    setLoading(true);
    setPage(0);
    Promise.all([loadSubject(subject), chaptersOf(subject)]).then(([b, ch]) => {
      if (!alive) return;
      const all: RawQuestion[] = [];
      if (type === 'all' || type === 'mcq') all.push(...b.mcqs);
      if (type === 'all' || type === 'saq') all.push(...b.saqs);
      if (type === 'all' || type === 'cq') all.push(...b.cqs);
      setRows(all);
      setChapters(ch);
      setLoading(false);
    });
    return () => {
      alive = false;
    };
  }, [subject, type]);

  useEffect(() => {
    setParams((p) => {
      const n = new URLSearchParams(p);
      n.set('subject', subject);
      if (term) n.set('q', term);
      else n.delete('q');
      return n;
    }, { replace: true });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [subject, term]);

  const filtered = useMemo(() => {
    const t = term.trim().toLowerCase();
    return rows.filter((q) => {
      if (chapter !== 'all' && q.chapter !== chapter) return false;
      if (!t) return true;
      const hay = [
        q.chapter,
        q.sourceLabel ?? '',
        q.type === 'mcq' ? (q.payload as { questionText: string }).questionText : '',
        q.type === 'saq' ? (q.payload as { questionText: string }).questionText : '',
        q.type === 'cq'
          ? `${(q.payload as { stem?: string }).stem ?? ''} ${(q.payload as { questionK: string }).questionK} ${(q.payload as { questionKh: string }).questionKh}`
          : '',
      ]
        .join(' ')
        .toLowerCase();
      return hay.includes(t);
    });
  }, [rows, term, chapter]);

  const pages = Math.max(1, Math.ceil(filtered.length / PAGE));
  const view = filtered.slice(page * PAGE, page * PAGE + PAGE);
  const meta = subjectMeta(subject);

  return (
    <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-3">
            <LibraryBig size={12} /> {rows.length ? `${rows.length.toLocaleString()} loaded` : 'loading bank…'}
          </div>
          <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold tracking-tight">
            Question <span className="text-grad">Bank</span>
          </h1>
        </div>
        <button className="btn btn-primary" onClick={() => nav(`/practice?subject=${subject}`)}>
          <Dumbbell size={16} /> Practice this subject
        </button>
      </header>

      {/* Subject tabs */}
      <div className="flex gap-2 overflow-x-auto pb-1 -mx-1 px-1">
        {SUBJECTS.map((s) => (
          <button
            key={s.id}
            onClick={() => {
              setParams((prev) => {
                const n = new URLSearchParams(prev);
                n.set('subject', s.id);
                return n;
              });
            }}
            className={cn(
              'shrink-0 px-4 py-2 rounded-xl text-[13px] font-semibold border transition-all bn',
              s.id === subject
                ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)] text-[var(--color-ink)]'
                : 'border-[rgba(139,151,184,.18)] text-[var(--color-mute)] hover:text-[var(--color-ink)] hover:border-[rgba(139,151,184,.35)]',
            )}
          >
            {s.bn}
          </button>
        ))}
      </div>

      {/* Filters */}
      <div className="glass rounded-2xl p-3.5 grid sm:grid-cols-[1fr_auto_auto] gap-3 items-center">
        <div className="relative">
          <Search size={15} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[var(--color-faint)]" />
          <input
            className="field !pl-10"
            placeholder={`Search in ${meta.bn} — topic, board, question…`}
            value={term}
            onChange={(e) => {
              setTerm(e.target.value);
              setPage(0);
            }}
          />
        </div>
        <div className="flex gap-1.5">
          {(['all', 'mcq', 'saq', 'cq'] as const).map((t) => (
            <button
              key={t}
              onClick={() => setType(t)}
              className={cn(
                'px-3 py-2 rounded-lg text-[12.5px] font-semibold border transition-all uppercase tracking-wide',
                type === t
                  ? 'border-[rgba(var(--accent-rgb),.5)] bg-[rgba(var(--accent-rgb),.12)] text-[var(--accent)]'
                  : 'border-[rgba(139,151,184,.18)] text-[var(--color-mute)] hover:text-[var(--color-ink)]',
              )}
            >
              {t}
            </button>
          ))}
        </div>
        <select
          className="field !w-auto max-w-[260px]"
          value={chapter}
          onChange={(e) => {
            setChapter(e.target.value);
            setPage(0);
          }}
        >
          <option value="all">সব অধ্যায়</option>
          {chapters.map((c) => (
            <option key={c} value={c}>
              {c}
            </option>
          ))}
        </select>
      </div>

      {/* Results */}
      {loading ? (
        <div className="space-y-4">
          {[0, 1, 2].map((i) => (
            <div key={i} className="glass rounded-2xl h-40 animate-pulse" />
          ))}
        </div>
      ) : filtered.length === 0 ? (
        <EmptyState
          icon={<Search size={24} />}
          title="No questions match"
          sub="Try a different keyword, chapter, or question type."
        />
      ) : (
        <div className="space-y-4">
          {view.map((q, i) => (
            <article key={q.id + i} className="glass rounded-2xl p-5 hover:border-[rgba(var(--accent-rgb),.3)] transition-colors">
              <QuestionView q={q} showExplain />
            </article>
          ))}
        </div>
      )}

      {/* Pagination */}
      {pages > 1 && (
        <div className="flex items-center justify-between pt-1">
          <button className="btn btn-ghost" disabled={page === 0} onClick={() => setPage((p) => p - 1)}>
            <ChevronLeft size={15} /> Prev
          </button>
          <span className="text-[13px] text-[var(--color-mute)] font-medium">
            {(page * PAGE + 1).toLocaleString()}–{Math.min(filtered.length, (page + 1) * PAGE).toLocaleString()} of{' '}
            {filtered.length.toLocaleString()}
          </span>
          <button className="btn btn-ghost" disabled={page >= pages - 1} onClick={() => setPage((p) => p + 1)}>
            Next <ChevronRight size={15} />
          </button>
        </div>
      )}
    </div>
  );
}
