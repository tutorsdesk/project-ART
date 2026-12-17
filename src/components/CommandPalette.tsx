import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, CornerDownLeft, FileText, Dumbbell, LibraryBig, Wand2, ScanLine, Sparkles } from 'lucide-react';
import { BANK_SUBJECTS, loadSubject } from '../lib/bank';
import { subjectMeta } from '../lib/subjects';
import { RawQuestion } from '../lib/types';
import { isMcq } from '../lib/types';

interface Props {
  open: boolean;
  onClose: () => void;
}

const PAGES = [
  { to: '/', label: 'Dashboard', icon: FileText },
  { to: '/studio', label: 'Paper Studio', icon: Wand2 },
  { to: '/bank', label: 'Question Bank', icon: LibraryBig },
  { to: '/practice', label: 'Practice Arena', icon: Dumbbell },
  { to: '/omr', label: 'OMR Lab', icon: ScanLine },
  { to: '/mimi', label: 'MiMi AI', icon: Sparkles },
];

export function CommandPalette({ open, onClose }: Props) {
  const [q, setQ] = useState('');
  const [rows, setRows] = useState<{ kind: 'page' | 'question'; label: string; sub?: string; to: string }[]>([]);
  const [loading, setLoading] = useState(false);
  const [sel, setSel] = useState(0);
  const nav = useNavigate();
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (open) {
      setQ('');
      setRows([]);
      setSel(0);
      setTimeout(() => inputRef.current?.focus(), 30);
    }
  }, [open]);

  // Debounced bank search across all subjects.
  useEffect(() => {
    if (!open) return;
    const term = q.trim().toLowerCase();
    const pageRows = PAGES.filter((p) => !term || p.label.toLowerCase().includes(term)).map((p) => ({
      kind: 'page' as const,
      label: p.label,
      to: p.to,
    }));
    if (term.length < 2) {
      setRows(pageRows);
      setLoading(false);
      return;
    }
    setLoading(true);
    let alive = true;
    const t = setTimeout(async () => {
      try {
        const hits: { kind: 'question'; label: string; sub: string; to: string }[] = [];
        for (const sid of BANK_SUBJECTS) {
          const b = await loadSubject(sid);
          for (const row of b.mcqs) {
            if (hits.length >= 8) break;
            const text = isMcq(row) ? row.payload.questionText : '';
            if (text.toLowerCase().includes(term)) {
              hits.push({
                kind: 'question',
                label: text.slice(0, 90),
                sub: `${subjectMeta(sid).bn} · ${row.chapter}`,
                to: `/bank?q=${encodeURIComponent(term)}&subject=${sid}`,
              });
            }
          }
          if (hits.length >= 8) break;
        }
        if (alive) setRows([...pageRows, ...hits]);
      } finally {
        if (alive) setLoading(false);
      }
    }, 220);
    return () => {
      alive = false;
      clearTimeout(t);
    };
  }, [q, open]);

  useEffect(() => setSel(0), [rows]);

  if (!open) return null;

  const go = (i: number) => {
    const r = rows[i];
    if (!r) return;
    onClose();
    nav(r.to);
  };

  return (
    <div className="fixed inset-0 z-[90] flex items-start justify-center pt-[12vh] px-4 no-print" onClick={onClose}>
      <div className="absolute inset-0 bg-[rgba(3,5,10,.7)] backdrop-blur-sm" />
      <div className="glass-hi relative w-full max-w-xl rounded-2xl overflow-hidden route-enter" onClick={(e) => e.stopPropagation()}>
        <div className="flex items-center gap-3 px-4 py-3.5 border-b border-[rgba(139,151,184,.14)]">
          <Search size={17} className="text-[var(--accent)]" />
          <input
            ref={inputRef}
            value={q}
            onChange={(e) => setQ(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'ArrowDown') {
                e.preventDefault();
                setSel((s) => Math.min(rows.length - 1, s + 1));
              } else if (e.key === 'ArrowUp') {
                e.preventDefault();
                setSel((s) => Math.max(0, s - 1));
              } else if (e.key === 'Enter') {
                go(sel);
              } else if (e.key === 'Escape') {
                onClose();
              }
            }}
            placeholder="Search pages, chapters, questions…"
            className="flex-1 bg-transparent outline-none text-[15px] placeholder:text-[var(--color-faint)]"
          />
          {loading && <span className="text-[11px] text-[var(--color-faint)] animate-pulse">scanning bank…</span>}
          <kbd className="text-[10px] px-1.5 py-0.5 rounded border border-[rgba(139,151,184,.25)] text-[var(--color-faint)]">ESC</kbd>
        </div>
        <div className="max-h-[52vh] overflow-y-auto py-1.5">
          {rows.length === 0 && !loading && (
            <div className="px-4 py-6 text-center text-sm text-[var(--color-faint)]">No matches — try a chapter or topic</div>
          )}
          {rows.map((r, i) => (
            <button
              key={r.to + i}
              onMouseEnter={() => setSel(i)}
              onClick={() => go(i)}
              className={`w-full text-left px-4 py-2.5 flex items-center gap-3 transition-colors ${
                i === sel ? 'bg-[rgba(var(--accent-rgb),.12)]' : ''
              }`}
            >
              <span className="shrink-0 w-7 h-7 rounded-lg grid place-items-center bg-[rgba(139,151,184,.1)]">
                {r.kind === 'page' ? <FileText size={13} className="text-[var(--color-mute)]" /> : <Search size={13} className="text-[var(--accent)]" />}
              </span>
              <span className="min-w-0">
                <span className="block text-sm font-medium truncate">{r.label}</span>
                {'sub' in r && r.sub && <span className="block text-[11.5px] text-[var(--color-faint)] truncate">{r.sub}</span>}
              </span>
              {i === sel && <CornerDownLeft size={14} className="ml-auto text-[var(--color-faint)]" />}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}
