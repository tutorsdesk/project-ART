import { RawQuestion, McqPayload, SaqPayload, CqPayload, isCq, isMcq, isSaq } from '../lib/types';
import { subjectMeta, TYPE_LABEL, bn } from '../lib/subjects';
import { cn } from '../lib/util';
import { BookOpen, Sparkle } from 'lucide-react';
import { ReactNode } from 'react';

export function QTypeChip({ type }: { type: string }) {
  const cls =
    type === 'mcq'
      ? 'bg-[rgba(91,140,255,.14)] text-[#93b4ff] border-[rgba(91,140,255,.3)]'
      : type === 'saq'
        ? 'bg-[rgba(127,231,220,.12)] text-[var(--accent)] border-[rgba(127,231,220,.3)]'
        : 'bg-[rgba(255,201,60,.12)] text-[var(--color-amber)] border-[rgba(255,201,60,.3)]';
  return <span className={cn('chip border', cls)}>{TYPE_LABEL[type]?.bn ?? type}</span>;
}

export function SourceChip({ label }: { label?: string }) {
  if (!label) return null;
  return (
    <span className="chip border border-[rgba(139,151,184,.22)] text-[var(--color-faint)] bg-[rgba(139,151,184,.06)]">
      {label}
    </span>
  );
}

/** Static rendering of any bank question. */
export function QuestionView({
  q,
  showExplain,
  children,
}: {
  q: RawQuestion;
  showExplain?: boolean;
  children?: ReactNode;
}) {
  const meta = subjectMeta(q.subjectId);
  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-center gap-2 text-[12px]">
        <span className="chip border border-[rgba(139,151,184,.2)] text-[var(--color-mute)]">{meta.bn}</span>
        <QTypeChip type={q.type} />
        <span className="text-[var(--color-faint)] truncate max-w-[46vw] sm:max-w-xs">{q.chapter}</span>
        <SourceChip label={q.sourceLabel} />
      </div>

      <QuestionBody q={q} />

      {isMcq(q) && <OptionList payload={q.payload} />}
      {isSaq(q) && q.payload.answer && (
        <details className="rounded-xl border border-[rgba(127,231,220,.22)] bg-[rgba(127,231,220,.05)] overflow-hidden">
          <summary className="cursor-pointer px-4 py-2.5 text-[13px] font-semibold text-[var(--accent)] select-none flex items-center gap-2">
            <BookOpen size={14} /> উত্তর দেখুন
          </summary>
          <div className="px-4 pb-4 text-[14.5px] bn text-[var(--color-ink)]/90">{q.payload.answer}</div>
        </details>
      )}

      {showExplain && <Explain q={q} />}

      {children}
    </div>
  );
}

export function QuestionBody({ q }: { q: RawQuestion }) {
  if (isMcq(q)) {
    return <p className="text-[15.5px] leading-relaxed bn">{q.payload.questionText}</p>;
  }
  if (isSaq(q)) {
    return <p className="text-[15.5px] leading-relaxed bn">{q.payload.questionText}</p>;
  }
  const p = q.payload as CqPayload;
  return (
    <div className="space-y-3">
      {p.stem && (
        <div className="rounded-xl border border-[rgba(139,151,184,.18)] bg-[rgba(139,151,184,.05)] px-4 py-3 text-[15px] bn text-[var(--color-ink)]/90">
          <span className="text-[12px] font-semibold text-[var(--color-faint)] uppercase tracking-wider mr-2">উদ্দীপক</span>
          {p.stem}
        </div>
      )}
      <ol className="space-y-2.5">
        {[
          ['ক', p.questionK],
          ['খ', p.questionKh],
          ['গ', p.questionG],
          ['ঘ', p.questionGh],
        ]
          .filter(([, t]) => t)
          .map(([letter, text], i) => (
            <li key={i} className="flex gap-3 text-[15px] bn">
              <span className="shrink-0 w-6 h-6 rounded-md grid place-items-center text-[12px] font-bold bg-[rgba(255,201,60,.12)] text-[var(--color-amber)] border border-[rgba(255,201,60,.28)]">
                {letter}
              </span>
              <span className="pt-0.5">{text}</span>
            </li>
          ))}
      </ol>
      {p.marks && (
        <div className="text-[12px] text-[var(--color-faint)]">
          প্রশ্ন ক-ঘ এর মূল্যমান: {p.marks.map((m) => bn(m)).join(', ')}
        </div>
      )}
    </div>
  );
}

export function OptionList({ payload, picked, onPick, reveal }: { payload: McqPayload; picked?: number; onPick?: (i: number) => void; reveal?: boolean }) {
  const letters = ['ক', 'খ', 'গ', 'ঘ'];
  return (
    <div className="grid gap-2">
      {payload.options.map((opt, i) => {
        const isPicked = picked === i;
        const isCorrect = reveal && payload.correctIndex === i;
        const isWrongPick = reveal && isPicked && payload.correctIndex !== i;
        return (
          <button
            key={i}
            type="button"
            disabled={!onPick}
            onClick={() => onPick?.(i)}
            className={cn(
              'flex items-start gap-3 text-left rounded-xl border px-4 py-3 text-[14.5px] transition-all bn',
              isCorrect && 'border-[rgba(74,222,128,.5)] bg-[rgba(74,222,128,.1)]',
              isWrongPick && 'border-[rgba(251,113,133,.5)] bg-[rgba(251,113,133,.1)]',
              !isCorrect && !isWrongPick &&
                (isPicked
                  ? 'border-[rgba(var(--accent-rgb),.55)] bg-[rgba(var(--accent-rgb),.1)]'
                  : 'border-[rgba(139,151,184,.2)] hover:border-[rgba(var(--accent-rgb),.4)] hover:bg-[rgba(var(--accent-rgb),.05)]'),
              onPick && 'cursor-pointer',
            )}
          >
            <span
              className={cn(
                'shrink-0 w-6 h-6 rounded-full grid place-items-center text-[12px] font-bold border',
                isCorrect
                  ? 'bg-[var(--color-lime)] border-[var(--color-lime)] text-[#052e16]'
                  : isWrongPick
                    ? 'bg-[var(--color-rose)] border-[var(--color-rose)] text-[#3b0a14]'
                    : isPicked
                      ? 'border-[var(--accent)] text-[var(--accent)]'
                      : 'border-[rgba(139,151,184,.35)] text-[var(--color-faint)]',
              )}
            >
              {letters[i]}
            </span>
            <span className="flex-1 pt-0.5">{opt}</span>
          </button>
        );
      })}
    </div>
  );
}

export function Explain({ q }: { q: RawQuestion }) {
  const text = (isMcq(q) || isSaq(q) ? q.payload.explanation : undefined) as string | undefined;
  if (!text) return null;
  return (
    <div className="rounded-xl border border-[rgba(139,92,246,.3)] bg-[rgba(139,92,246,.07)] px-4 py-3">
      <div className="flex items-center gap-2 text-[12px] font-semibold text-[#c4b5fd] uppercase tracking-wider mb-1.5">
        <Sparkle size={13} /> ব্যাখ্যা
      </div>
      <p className="text-[14px] bn text-[var(--color-ink)]/85">{text}</p>
    </div>
  );
}
