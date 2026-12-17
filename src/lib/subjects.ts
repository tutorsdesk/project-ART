// Subject presentation metadata (Bengali-first, like the original app).

export interface SubjectMeta {
  id: string;
  bn: string;
  en: string;
  /** short code used on chips / print headers */
  code: string;
  gradFrom: string;
  gradTo: string;
  hasPractical?: boolean;
}

export const SUBJECTS: SubjectMeta[] = [
  { id: 'physics', bn: 'পদার্থবিজ্ঞান', en: 'Physics', code: 'PHY', gradFrom: '#5B8CFF', gradTo: '#8B5CF6', hasPractical: true },
  { id: 'chemistry', bn: 'রসায়ন', en: 'Chemistry', code: 'CHE', gradFrom: '#7FE7DC', gradTo: '#2DD4BF', hasPractical: true },
  { id: 'biology', bn: 'জীববিজ্ঞান', en: 'Biology', code: 'BIO', gradFrom: '#4ADE80', gradTo: '#22D3EE', hasPractical: true },
  { id: 'general_math', bn: 'সাধারণ গণিত', en: 'General Math', code: 'G.M', gradFrom: '#FFC93C', gradTo: '#FF8A5B' },
  { id: 'higher_math', bn: 'উচ্চতর গণিত', en: 'Higher Math', code: 'H.M', gradFrom: '#F472B6', gradTo: '#A78BFA', hasPractical: true },
];

const byId = new Map(SUBJECTS.map((s) => [s.id, s]));

export function subjectMeta(id: string): SubjectMeta {
  return (
    byId.get(id) ?? {
      id,
      bn: id,
      en: id,
      code: id.slice(0, 3).toUpperCase(),
      gradFrom: '#5B8CFF',
      gradTo: '#8B5CF6',
    }
  );
}

export const TYPE_LABEL: Record<string, { bn: string; en: string }> = {
  mcq: { bn: 'বহুনির্বাচনী', en: 'MCQ' },
  saq: { bn: 'সংক্ষিপ্ত উত্তর', en: 'Short answer' },
  cq: { bn: 'সৃজনশীল', en: 'Creative' },
};

/** Bengali digits for print copy (numbers the tutor sees on paper). */
export function bn(n: number | string): string {
  return String(n).replace(/[0-9]/g, (d) => BN_DIGITS[Number(d)]);
}
const BN_DIGITS = '০১২৩৪৫৬৭৮৯';
