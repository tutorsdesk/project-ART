// ─── Paper builders ──────────────────────────────────────────────────────────
// Four generators, one output model (SavedPaper). Every builder draws from
// the live question bank, honours board quotas, and is deterministic enough
// to print — only selection is random, layout is fixed.

import { loadSubject, chapterNumber, compareChapters } from './bank';
import { patternFor, MATH_DIVISIONS, MATH_MCQ_QUOTA, MATH_SAQ_QUOTA, MATH_CQ_QUOTA } from './patterns';
import type { RawQuestion, PaperQuestion, PaperSection, SavedPaper, BuilderMode, CqPayload } from './types';
import { isCq, isMcq, isSaq } from './types';
import { uid, shuffle } from './util';

function toPaperQ(q: RawQuestion): PaperQuestion {
  const base: PaperQuestion = { qid: q.id, type: q.type, chapter: q.chapter, sourceLabel: q.sourceLabel };
  if (isMcq(q)) {
    return { ...base, text: q.payload.questionText, options: q.payload.options, correctIndex: q.payload.correctIndex, explanation: q.payload.explanation };
  }
  if (isSaq(q)) {
    return { ...base, text: q.payload.questionText, answer: q.payload.answer, explanation: q.payload.explanation };
  }
  const p = q.payload as CqPayload;
  return {
    ...base,
    stem: p.stem,
    qk: p.questionK,
    qkh: p.questionKh,
    qg: p.questionG,
    qgh: p.questionGh,
    marks: p.marks,
  };
}

function withSerials(section: PaperSection): PaperSection {
  section.questions = section.questions.map((q, i) => ({ ...q, serial: i + 1 }));
  return section;
}

function take(pool: RawQuestion[], n: number): RawQuestion[] {
  if (pool.length <= n) return [...pool];
  return shuffle([...pool]).slice(0, n);
}

export interface ChapterSpec {
  chapter: string;
  mcq: number;
  saq: number;
  cq: number;
}

export interface BuildOpts {
  title: string;
  subjectId: string;
  mode: BuilderMode;
  timeMinutes?: number;
  omr?: boolean;
  watermark?: boolean;
}

async function banks(subjectId: string) {
  return loadSubject(subjectId);
}

function matchChapter(q: RawQuestion, chapter?: string) {
  return !chapter || q.chapter === chapter;
}

/** 1 · Chapter-wise model test — counts freely chosen per type. */
export async function buildChapterTest(opts: BuildOpts & { chapter: string; mcq: number; saq: number; cq: number }): Promise<SavedPaper> {
  const b = await banks(opts.subjectId);
  const mcqs = take(b.mcqs.filter((q) => matchChapter(q, opts.chapter)), opts.mcq);
  const saqs = take(b.saqs.filter((q) => matchChapter(q, opts.chapter)), opts.saq);
  const cqs = take(b.cqs.filter((q) => matchChapter(q, opts.chapter)), opts.cq);
  return assemble(opts, [mcqs, saqs, cqs], { patternNote: opts.chapter });
}

/** 2 · Full model test — official SSC-2027 board pattern for the subject. */
export async function buildFullModel(opts: BuildOpts): Promise<SavedPaper> {
  const pat = patternFor(opts.subjectId);
  const b = await banks(opts.subjectId);
  const isMath = opts.subjectId === 'general_math';

  let mcqs: RawQuestion[];
  let saqs: RawQuestion[];
  let cqs: RawQuestion[];

  if (isMath && b.mcqs.length >= pat.mcqCount) {
    // Board quota per division — mirrors GeneralMathBoardPatternGenerator.
    mcqs = [];
    saqs = [];
    cqs = [];
    const divOf = (q: RawQuestion) => {
      const n = chapterNumber(q.chapter);
      return MATH_DIVISIONS.findIndex((d) => d.chapters.includes(n));
    };
    MATH_DIVISIONS.forEach((_, i) => {
      const mcqPool = shuffle(b.mcqs.filter((q) => divOf(q) === i));
      const saqPool = shuffle(b.saqs.filter((q) => divOf(q) === i));
      const cqPool = shuffle(b.cqs.filter((q) => divOf(q) === i));
      mcqs.push(...mcqPool.slice(0, MATH_MCQ_QUOTA[i]));
      saqs.push(...saqPool.slice(0, MATH_SAQ_QUOTA[i]));
      cqs.push(...cqPool.slice(0, MATH_CQ_QUOTA[i]));
    });
  } else {
    mcqs = take(b.mcqs, pat.mcqCount);
    saqs = take(b.saqs, pat.saqCount);
    cqs = take(b.cqs, pat.cqCount);
  }

  const paper = await assemble(opts, [mcqs, saqs, cqs], { patternNote: pat.note });
  paper.fullMarks = 100;
  paper.timeMinutes ??= opts.subjectId === 'general_math' || opts.subjectId === 'higher_math' ? 180 : 150;
  return paper;
}

/** 3 · Custom MCQ test + OMR — one quantity per selected chapter, ≤ 100. */
export async function buildMcqOmr(opts: BuildOpts & { specs: { chapter: string; count: number }[] }): Promise<SavedPaper> {
  const b = await banks(opts.subjectId);
  const picked: RawQuestion[] = [];
  for (const s of opts.specs) {
    picked.push(...take(b.mcqs.filter((q) => q.chapter === s.chapter), s.count));
  }
  // Keep chapter order on the paper regardless of spec order.
  picked.sort((a, b2) => compareChapters(a.chapter, b2.chapter));
  const total = Math.min(picked.length, 100);
  const section = withSerials({ kind: 'mcq', label: 'বহুনির্বাচনী প্রশ্ন', note: 'প্রতিটির মান ১ · উত্তর ওসিআর শিটে দিন', questions: picked.slice(0, total).map(toPaperQ) });
  const paper: SavedPaper = {
    id: uid(),
    title: opts.title,
    subjectId: opts.subjectId,
    mode: 'mcqomr',
    createdAt: Date.now(),
    updatedAt: Date.now(),
    timeMinutes: opts.timeMinutes,
    fullMarks: total,
    patternNote: `${total}টি MCQ · OMR শিটসহ`,
    sections: [section],
    omr: opts.omr ?? true,
    omrTotal: total,
    watermark: opts.watermark,
  };
  return paper;
}

/** 4 · Customised test — mix chapters with explicit MCQ/SAQ/CQ counts. */
export async function buildCustom(opts: BuildOpts & { chapters: string[]; mcq: number; saq: number; cq: number }): Promise<SavedPaper> {
  const b = await banks(opts.subjectId);
  const inSet = (q: RawQuestion) => opts.chapters.length === 0 || opts.chapters.includes(q.chapter);
  const mcqs = take(b.mcqs.filter(inSet), opts.mcq);
  const saqs = take(b.saqs.filter(inSet), opts.saq);
  const cqs = take(b.cqs.filter(inSet), opts.cq);
  const note =
    opts.chapters.length === 0
      ? 'সব অধ্যায় থেকে'
      : opts.chapters.length <= 2
        ? opts.chapters.join(', ')
        : `${opts.chapters.length}টি অধ্যায় মিলিয়ে`;
  return assemble(opts, [mcqs, saqs, cqs], { patternNote: note });
}

async function assemble(
  opts: BuildOpts,
  groups: [RawQuestion[], RawQuestion[], RawQuestion[]],
  extra: { patternNote?: string },
): Promise<SavedPaper> {
  const [mcqs, saqs, cqs] = groups;
  const sections: PaperSection[] = [];
  if (mcqs.length) {
    sections.push(
      withSerials({
        kind: 'mcq',
        label: 'ক অংশ — বহুনির্বাচনী প্রশ্ন',
        note: `প্রতিটির মান ১ (${mcqs.length}টি)`,
        questions: mcqs.map(toPaperQ),
      }),
    );
  }
  if (saqs.length) {
    sections.push(
      withSerials({
        kind: 'saq',
        label: 'খ অংশ — সংক্ষিপ্ত উত্তরপ্রশ্ন',
        note: `প্রতিটির মান ২ (${saqs.length}টি, উত্তর দিন ${Math.min(saqs.length, Math.max(1, Math.round(saqs.length * 0.66)))}টি)`,
        answerCount: Math.min(saqs.length, Math.max(1, Math.round(saqs.length * 0.66))),
        questions: saqs.map(toPaperQ),
      }),
    );
  }
  if (cqs.length) {
    const ans = Math.min(cqs.length, Math.max(1, Math.round(cqs.length * 0.625)));
    sections.push(
      withSerials({
        kind: 'cq',
        label: 'গ অংশ — সৃজনশীল প্রশ্ন',
        note: `উত্তর দিন ${ans}টি করে (${cqs.length}টি প্রশ্ন)`,
        answerCount: ans,
        questions: cqs.map(toPaperQ),
      }),
    );
  }
  const mcqCount = mcqs.length;
  const written = cqs.length * 10 + saqs.length * 2; // generous upper bound
  const paper: SavedPaper = {
    id: uid(),
    title: opts.title,
    subjectId: opts.subjectId,
    mode: opts.mode,
    createdAt: Date.now(),
    updatedAt: Date.now(),
    timeMinutes: opts.timeMinutes,
    fullMarks: opts.mode === 'chapter' || opts.mode === 'custom' ? written + mcqCount : undefined,
    patternNote: extra.patternNote,
    sections,
    omr: opts.omr,
    omrTotal: opts.omr ? mcqCount : undefined,
    watermark: opts.watermark,
  };
  return paper;
}

/** Flat MCQ list for the OMR answer key (section order). */
export function omrQuestions(paper: SavedPaper): PaperQuestion[] {
  return paper.sections.filter((s) => s.kind === 'mcq').flatMap((s) => s.questions);
}
