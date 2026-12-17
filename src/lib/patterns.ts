// ─── SSC board paper patterns ────────────────────────────────────────────────
// Reverse-engineered from the original app's `_patternFor` + the board
// PDFs it cites. Each pattern says how many questions a full model test
// draws and how many the candidate must answer.

export interface PaperPattern {
  mcqCount: number;
  cqCount: number;
  saqCount: number;
  cqAnswerCount: number;
  saqAnswerCount: number;
  practicalMarks: number;
  note: string; // Bengali pattern line shown on the builder + print header
}

const SCIENCE: PaperPattern = {
  mcqCount: 25,
  cqCount: 7,
  saqCount: 7,
  cqAnswerCount: 4,
  saqAnswerCount: 5,
  practicalMarks: 25,
  note: 'তত্ত্বীয় ৭৫ (CQ ৪০ + SAQ ১০ + MCQ ২৫) + ব্যবহারিক ২৫ = ১০০',
};

const GENERAL_100: PaperPattern = {
  mcqCount: 30,
  cqCount: 8,
  saqCount: 15,
  cqAnswerCount: 5,
  saqAnswerCount: 10,
  practicalMarks: 0,
  note: 'লিখিত ৭০ (CQ ৫০ + SAQ ২০) + MCQ ৩০ = ১০০',
};

const PATTERNS: Record<string, PaperPattern> = {
  general_math: {
    mcqCount: 30,
    cqCount: 8,
    saqCount: 15,
    cqAnswerCount: 5,
    saqAnswerCount: 10,
    practicalMarks: 0,
    note: 'বিভাগ-কোটা: বীজ ১৩, জ্যামিতি ১২, ত্রিকোণ+পরিমিতি ৪, পরিসংখ্যান ১ (MCQ) · CQ প্রতি বিভাগে ২টি',
  },
  physics: SCIENCE,
  chemistry: SCIENCE,
  biology: SCIENCE,
  higher_math: SCIENCE,
  ict: {
    mcqCount: 25,
    cqCount: 0,
    saqCount: 0,
    cqAnswerCount: 0,
    saqAnswerCount: 0,
    practicalMarks: 25,
    note: 'সেপ্ট ২০২৫ সংশোধনী: MCQ ২৫ + ব্যবহারিক ২৫ = ৫০',
  },
};

export function patternFor(subjectId: string): PaperPattern {
  return PATTERNS[subjectId] ?? GENERAL_100;
}

// ─── General Math divisions (board quota) ────────────────────────────────────
// Chapter numbers per division, from the original `GeneralMathDivisions`.

export const MATH_DIVISIONS: { name: string; chapters: number[] }[] = [
  { name: 'বীজগাণিতিক', chapters: [1, 2, 3, 4, 5, 11, 12, 13] },
  { name: 'জ্যামিতিক', chapters: [6, 7, 8, 14, 15] },
  { name: 'ত্রিকোণমিতি ও পরিমিতিক', chapters: [9, 10, 16] },
  { name: 'পরিসংখ্যানিক', chapters: [17] },
];

/** MCQ quota per division — sums to 30. */
export const MATH_MCQ_QUOTA = [13, 12, 4, 1];
/** SAQ available per division — sums to 15 (answer 10). */
export const MATH_SAQ_QUOTA = [4, 4, 4, 3];
/** CQ available per division — sums to 8 (answer 5). */
export const MATH_CQ_QUOTA = [2, 2, 2, 2];
