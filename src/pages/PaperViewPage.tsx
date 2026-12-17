import { useParams, useNavigate, Link } from 'react-router-dom';
import { Printer, ArrowLeft, ScanLine, Pencil, Check, Trash2 } from 'lucide-react';
import { useApp } from '../lib/store';
import { subjectMeta, bn, TYPE_LABEL } from '../lib/subjects';
import { QuestionBody } from '../components/QuestionView';
import { useState } from 'react';

export function PaperViewPage() {
  const { id } = useParams();
  const nav = useNavigate();
  const paper = useApp((s) => s.papers.find((p) => p.id === id));
  const savePaper = useApp((s) => s.savePaper);
  const del = useApp((s) => s.deletePaper);
  const [editTitle, setEditTitle] = useState(false);
  const [draft, setDraft] = useState('');

  if (!paper) {
    return (
      <div className="max-w-xl mx-auto px-6 py-24 text-center space-y-4">
        <div className="text-lg font-semibold">Paper not found</div>
        <p className="text-sm text-[var(--color-mute)]">It may have been deleted from this device.</p>
        <Link to="/papers" className="btn btn-ghost">
          <ArrowLeft size={15} /> Back to library
        </Link>
      </div>
    );
  }

  const meta = subjectMeta(paper.subjectId);

  return (
    <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-5">
      <div className="flex flex-wrap items-center gap-3">
        <button className="btn btn-ghost !py-2" onClick={() => nav('/papers')}>
          <ArrowLeft size={15} /> Library
        </button>
        <div className="flex-1" />
        <button className="btn btn-ghost !py-2" onClick={() => nav(`/papers/${paper.id}/print`)}>
          <Printer size={15} /> PDF / Print
        </button>
        {paper.omr && (
          <button className="btn btn-primary !py-2" onClick={() => nav(`/omr?paper=${paper.id}`)}>
            <ScanLine size={15} /> OMR Lab
          </button>
        )}
      </div>

      <header className="glass rounded-2xl p-5 space-y-3">
        <div className="flex items-start gap-3">
          <span
            className="w-11 h-11 rounded-xl grid place-items-center text-[12px] font-bold shrink-0"
            style={{ background: `linear-gradient(140deg, ${meta.gradFrom}30, ${meta.gradTo}18)`, color: meta.gradFrom, boxShadow: `0 0 0 1px ${meta.gradFrom}44` }}
          >
            {meta.code}
          </span>
          <div className="min-w-0 flex-1">
            {editTitle ? (
              <div className="flex gap-2">
                <input className="field" value={draft} onChange={(e) => setDraft(e.target.value)} autoFocus />
                <button
                  className="btn btn-primary !py-2"
                  onClick={() => {
                    savePaper({ ...paper, title: draft.trim() || paper.title });
                    setEditTitle(false);
                  }}
                >
                  <Check size={15} />
                </button>
              </div>
            ) : (
              <h1 className="font-[family-name:var(--font-display)] text-xl font-bold tracking-tight leading-snug">{paper.title}</h1>
            )}
            <div className="text-[12.5px] text-[var(--color-faint)] mt-1">
              {meta.bn} · {paper.sections.reduce((n, s) => n + s.questions.length, 0)}টি প্রশ্ন
              {paper.fullMarks ? ` · পূর্ণমান ${bn(paper.fullMarks)}` : ''}
              {paper.timeMinutes ? ` · ${bn(paper.timeMinutes)} মিনিট` : ''}
            </div>
          </div>
          {!editTitle && (
            <button
              className="btn btn-ghost !px-2.5 !py-2"
              onClick={() => {
                setDraft(paper.title);
                setEditTitle(true);
              }}
            >
              <Pencil size={14} />
            </button>
          )}
        </div>
        {paper.patternNote && <p className="text-[13px] bn text-[var(--color-mute)] border-t border-[rgba(139,151,184,.14)] pt-3">{paper.patternNote}</p>}
        <div className="flex gap-2">
          <button
            className="btn btn-danger !py-2 text-[12.5px]"
            onClick={() => {
              if (confirm('Delete this paper?')) {
                del(paper.id);
                nav('/papers');
              }
            }}
          >
            <Trash2 size={14} /> Delete
          </button>
        </div>
      </header>

      <article className="paper-page glass rounded-2xl p-5 sm:p-7 space-y-7">
        {paper.sections.map((sec, si) => (
          <section key={si} className="space-y-4">
            <div className="flex items-baseline justify-between gap-3 border-b border-[rgba(139,151,184,.16)] pb-2">
              <h3 className="font-[family-name:var(--font-display)] font-semibold text-[15px]">{sec.label}</h3>
              {sec.note && <span className="text-[12px] text-[var(--color-faint)] bn text-right">{sec.note}</span>}
            </div>
            <div className="space-y-5">
              {sec.questions.map((q, i) => (
                <div key={q.qid + i} className="flex gap-3">
                  <span className="shrink-0 w-7 h-7 rounded-lg grid place-items-center text-[12.5px] font-bold bg-[rgba(139,151,184,.1)] border border-[rgba(139,151,184,.2)]">
                    {bn(q.serial ?? i + 1)}
                  </span>
                  <div className="flex-1 min-w-0">
                    <RawFromPaper q={q} />
                    {sec.kind === 'mcq' && q.correctIndex !== undefined && (
                      <div className="mt-1.5 text-[12px] font-bold text-[var(--color-lime)]">উত্তর: {['ক', 'খ', 'গ', 'ঘ'][q.correctIndex]}</div>
                    )}
                  </div>
                </div>
              ))}
            </div>
          </section>
        ))}
      </article>
    </div>
  );
}

function RawFromPaper({ q }: { q: import('../lib/types').PaperQuestion }) {
  const raw =
    q.type === 'mcq'
      ? { id: q.qid, type: 'mcq', bank: '', subjectId: '', chapter: q.chapter, source: '', sourceLabel: q.sourceLabel, payload: { questionText: q.text ?? '', options: q.options ?? [], correctIndex: q.correctIndex ?? 0, explanation: q.explanation } }
      : q.type === 'saq'
        ? { id: q.qid, type: 'saq', bank: '', subjectId: '', chapter: q.chapter, source: '', sourceLabel: q.sourceLabel, payload: { questionText: q.text ?? '', answer: q.answer ?? '', explanation: q.explanation } }
        : { id: q.qid, type: 'cq', bank: '', subjectId: '', chapter: q.chapter, source: '', sourceLabel: q.sourceLabel, payload: { stem: q.stem, questionK: q.qk ?? '', questionKh: q.qkh ?? '', questionG: q.qg, questionGh: q.qgh, marks: q.marks ?? [1, 2, 3, 4] } };
  return <QuestionBody q={raw as never} />;
}
