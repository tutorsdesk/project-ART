// ─── Question bank types (mirrors the SSC repo's JSON contract) ──────────────

export type QType = 'mcq' | 'saq' | 'cq';

export interface McqPayload {
  questionText: string;
  options: string[];
  correctIndex: number;
  explanation?: string;
}

export interface SaqPayload {
  questionText: string;
  answer: string;
  explanation?: string;
}

export interface CqPayload {
  stem?: string;
  questionK: string;
  questionKh: string;
  questionG?: string;
  questionGh?: string;
  marks: number[];
}

export interface RawQuestion {
  id: string;
  type: QType;
  bank: string;
  subjectId: string;
  chapter: string;
  source: string;
  sourceLabel?: string;
  payload: McqPayload | SaqPayload | CqPayload;
}

export function isMcq(q: RawQuestion): q is RawQuestion & { payload: McqPayload } {
  return q.type === 'mcq';
}
export function isSaq(q: RawQuestion): q is RawQuestion & { payload: SaqPayload } {
  return q.type === 'saq';
}
export function isCq(q: RawQuestion): q is RawQuestion & { payload: CqPayload } {
  return q.type === 'cq';
}

// ─── Paper model ─────────────────────────────────────────────────────────────

/** A question embedded into a generated/saved paper (self-contained). */
export interface PaperQuestion {
  qid: string; // source bank id (or synthesized)
  type: QType;
  chapter: string;
  sourceLabel?: string;
  // mcq
  text?: string;
  options?: string[];
  correctIndex?: number;
  explanation?: string;
  // saq
  answer?: string;
  // cq
  stem?: string;
  qk?: string;
  qkh?: string;
  qg?: string;
  qgh?: string;
  marks?: number[];
  // display order inside section (1-based serial for print)
  serial?: number;
}

export interface PaperSection {
  /** Header line, e.g. "ক অংশ — বহুনির্বাচনী প্রশ্ন (৩০টি)" */
  label: string;
  /** Sub note, e.g. "প্রতিটির মান ১" */
  note?: string;
  answerCount?: number; // how many of this section must be answered
  kind: 'mcq' | 'saq' | 'cq';
  questions: PaperQuestion[];
}

export type BuilderMode = 'chapter' | 'full' | 'mcqomr' | 'custom';

export interface SavedPaper {
  id: string;
  title: string;
  subjectId: string;
  mode: BuilderMode;
  createdAt: number;
  updatedAt: number;
  timeMinutes?: number;
  fullMarks?: number;
  /** Pattern description line for print header */
  patternNote?: string;
  sections: PaperSection[];
  /** true when an OMR answer sheet belongs with this paper */
  omr?: boolean;
  omrTotal?: number;
  watermark?: boolean;
}

export interface PaperEntry {
  id: string;
  title: string;
  subjectId: string;
  mode: BuilderMode;
  createdAt: number;
  questionCount: number;
}

// ─── Practice / analytics ────────────────────────────────────────────────────

export interface PracticeResult {
  id: string;
  at: number;
  subjectId: string;
  chapter?: string;
  type: QType;
  total: number;
  correct: number;
  wrong: number;
  skipped: number;
}

export interface ScanRecord {
  id: string;
  at: number;
  paperId?: string;
  title: string;
  total: number;
  correct: number;
  answers: number[]; // detected option index per question, -1 blank
}
