import type { RawQuestion, QType } from './types';

// ─── Question bank loader ────────────────────────────────────────────────────
// The bank ships as static JSON under /data/questions (same manifest the
// Flutter app used). Files load lazily and cache — the dashboard only needs
// manifest counts, the browser loads subjects on demand.

export interface Manifest {
  version: number;
  files: string[];
  counts: Record<string, number>;
  total: number;
}

let manifestPromise: Promise<Manifest> | null = null;
export function loadManifest(): Promise<Manifest> {
  manifestPromise ??= fetch('/data/questions/manifest.json').then((r) => r.json());
  return manifestPromise;
}

const cache = new Map<string, RawQuestion[]>();

/** fileKey examples: 'physics_mcqs', 'general_math_cqs' */
export async function loadFile(fileKey: string): Promise<RawQuestion[]> {
  const hit = cache.get(fileKey);
  if (hit) return hit;
  const res = await fetch(`/data/questions/${fileKey}.json`);
  if (!res.ok) throw new Error(`Cannot load ${fileKey}`);
  const data: RawQuestion[] = await res.json();
  cache.set(fileKey, data);
  return data;
}

export interface SubjectBank {
  mcqs: RawQuestion[];
  saqs: RawQuestion[];
  cqs: RawQuestion[];
}

const bankCache = new Map<string, Promise<SubjectBank>>();

/** Subject ids that ship in the JSON bank. */
export const BANK_SUBJECTS = [
  'physics',
  'chemistry',
  'biology',
  'general_math',
  'higher_math',
] as const;
export type BankSubjectId = (typeof BANK_SUBJECTS)[number];

/** Load all three types for one subject (deduped by question id). */
export function loadSubject(subjectId: string): Promise<SubjectBank> {
  const hit = bankCache.get(subjectId);
  if (hit) return hit;
  const p = (async () => {
    const keys = [`${subjectId}_mcqs`, `${subjectId}_saqs`, `${subjectId}_cqs`];
    // core/extra banks feed math & physics — merged below via manifest sweep.
    const results = await Promise.allSettled(keys.map((k) => loadFile(k)));
    const pick = (i: number): RawQuestion[] =>
      results[i].status === 'fulfilled' ? (results[i] as PromiseFulfilledResult<RawQuestion[]>).value : [];
    const mcqs = dedupe([...pick(0)]);
    const saqs = dedupe([...pick(1)]);
    const cqs = dedupe([...pick(2)]);
    // Fold in shared banks (core/extra) that carry this subject's rows.
    for (const shared of ['core_mcqs', 'extra_mcqs', 'core_cqs', 'extra_cqs']) {
      try {
        const rows = await loadFile(shared);
        const mine = rows.filter((q) => q.subjectId === subjectId);
        if (mine.length) {
          if (shared.includes('mcq')) mcqs.push(...dedupe(mine));
          else cqs.push(...dedupe(mine));
        }
      } catch {
        /* shared bank missing — fine */
      }
    }
    return { mcqs: dedupe(mcqs), saqs, cqs };
  })();
  bankCache.set(subjectId, p);
  return p;
}

function dedupe(rows: RawQuestion[]): RawQuestion[] {
  const seen = new Set<string>();
  const out: RawQuestion[] = [];
  for (const r of rows) {
    if (seen.has(r.id)) continue;
    seen.add(r.id);
    out.push(r);
  }
  return out;
}

/** Distinct chapters of a subject, ordered by chapter number then name. */
export function chaptersOf(subjectId: string, types: QType[] = ['mcq', 'saq', 'cq']): Promise<string[]> {
  return loadSubject(subjectId).then((b) => {
    const set = new Set<string>();
    if (types.includes('mcq')) b.mcqs.forEach((q) => set.add(q.chapter));
    if (types.includes('saq')) b.saqs.forEach((q) => set.add(q.chapter));
    if (types.includes('cq')) b.cqs.forEach((q) => set.add(q.chapter));
    return [...set].sort(compareChapters);
  });
}

const BN_DIGITS = '০১২৩৪৫৬৭৮৯';

/** Bengali numerals → number (e.g. '১৭' → 17). Returns NaN when not numeric. */
export function bnNumber(s: string): number {
  let out = '';
  for (const ch of s) {
    const i = BN_DIGITS.indexOf(ch);
    out += i >= 0 ? String(i) : /[0-9]/.test(ch) ? ch : '';
  }
  return out ? Number(out) : NaN;
}

/** Chapter number parsed from 'অধ্যায় ৩: …' (NaN when absent). */
export function chapterNumber(chapter: string): number {
  const m = chapter.match(/অধ্যায়\s*([০-৯0-9]+)/);
  return m ? bnNumber(m[1]) : NaN;
}

/** Natural chapter ordering: numeric by board chapter, then alpha. */
export function compareChapters(a: string, b: string): number {
  const na = chapterNumber(a);
  const nb = chapterNumber(b);
  if (!Number.isNaN(na) && !Number.isNaN(nb) && na !== nb) return na - nb;
  if (!Number.isNaN(na) && Number.isNaN(nb)) return -1;
  if (Number.isNaN(na) && !Number.isNaN(nb)) return 1;
  return a.localeCompare(b, 'bn');
}
