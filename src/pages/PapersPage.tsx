import { Link, useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import { Files, Plus, Trash2, Printer, Eye, ScanLine, FileText } from 'lucide-react';
import { useApp } from '../lib/store';
import { subjectMeta, bn } from '../lib/subjects';
import { timeAgo } from '../lib/util';
import { EmptyState, SectionTitle } from '../components/Modal';

const MODE_LABEL: Record<string, string> = {
  chapter: 'Chapter Model',
  full: 'Full Model',
  mcqomr: 'MCQ + OMR',
  custom: 'Customised',
};

export function PapersPage() {
  const papers = useApp((s) => s.papers);
  const del = useApp((s) => s.deletePaper);
  const nav = useNavigate();

  return (
    <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <div className="chip border border-[rgba(var(--accent-rgb),.35)] bg-[rgba(var(--accent-rgb),.08)] text-[var(--accent)] mb-3">
            <Files size={12} /> {bn(papers.length)} saved
          </div>
          <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold tracking-tight">
            Paper <span className="text-grad">Library</span>
          </h1>
        </div>
        <button className="btn btn-primary" onClick={() => nav('/studio')}>
          <Plus size={16} /> New paper
        </button>
      </header>

      {papers.length === 0 ? (
        <EmptyState
          icon={<FileText size={24} />}
          title="No papers yet"
          sub="Build a board-pattern paper in the Studio — it will live here, ready to print or scan."
          action={
            <Link to="/studio" className="btn btn-primary mt-1">
              Open Studio
            </Link>
          }
        />
      ) : (
        <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {papers.map((p, i) => {
            const meta = subjectMeta(p.subjectId);
            const count = p.sections.reduce((n, s) => n + s.questions.length, 0);
            return (
              <motion.div
                key={p.id}
                initial={{ opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: Math.min(i * 0.04, 0.3) }}
                className="glass rounded-2xl p-5 flex flex-col gap-3 hover:border-[rgba(var(--accent-rgb),.35)] transition-all group"
              >
                <div className="flex items-start gap-3">
                  <span
                    className="w-10 h-10 rounded-xl grid place-items-center text-[11px] font-bold shrink-0"
                    style={{ background: `linear-gradient(140deg, ${meta.gradFrom}30, ${meta.gradTo}18)`, color: meta.gradFrom, boxShadow: `0 0 0 1px ${meta.gradFrom}44` }}
                  >
                    {meta.code}
                  </span>
                  <div className="min-w-0 flex-1">
                    <Link to={`/papers/${p.id}`} className="font-semibold text-[14.5px] leading-snug hover:text-[var(--accent)] transition-colors line-clamp-2">
                      {p.title}
                    </Link>
                    <div className="text-[11.5px] text-[var(--color-faint)] mt-1">
                      {MODE_LABEL[p.mode]} · {bn(count)} প্রশ্ন · {timeAgo(p.createdAt)}
                    </div>
                  </div>
                </div>

                {p.omr && (
                  <span className="chip self-start border border-[rgba(255,201,60,.35)] bg-[rgba(255,201,60,.08)] text-[var(--color-amber)]">
                    <ScanLine size={11} /> OMR {bn(p.omrTotal ?? 0)}
                  </span>
                )}

                <div className="flex gap-2 mt-auto pt-1">
                  <Link to={`/papers/${p.id}`} className="btn btn-ghost flex-1 !py-2 text-[12.5px]">
                    <Eye size={14} /> View
                  </Link>
                  <button className="btn btn-ghost flex-1 !py-2 text-[12.5px]" onClick={() => nav(`/papers/${p.id}/print`)}>
                    <Printer size={14} /> Print
                  </button>
                  <button
                    className="btn btn-danger !px-2.5 !py-2"
                    aria-label="Delete"
                    onClick={() => {
                      if (confirm(`Delete "${p.title}"?`)) del(p.id);
                    }}
                  >
                    <Trash2 size={14} />
                  </button>
                </div>
              </motion.div>
            );
          })}
        </div>
      )}
    </div>
  );
}
