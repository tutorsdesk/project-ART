import { create } from 'zustand';
import { persist } from 'zustand/middleware';
import type { SavedPaper, PaperEntry, PracticeResult, ScanRecord } from './types';

// ─── Persistent app state (localStorage) ─────────────────────────────────────

export interface Settings {
  studentName: string;
  schoolName: string;
  defaultPaperTitle: string;
  omrPrefill: boolean;
  pro: boolean; // local-only Pro flag (no server)
  geminiKey: string;
  geminiModel: string;
  accent: 'teal' | 'violet' | 'amber';
}

interface State {
  papers: SavedPaper[];
  results: PracticeResult[];
  scans: ScanRecord[];
  settings: Settings;
  savePaper: (p: SavedPaper) => void;
  deletePaper: (id: string) => void;
  getPaper: (id: string) => SavedPaper | undefined;
  addResult: (r: PracticeResult) => void;
  addScan: (s: ScanRecord) => void;
  clearScans: () => void;
  setSettings: (patch: Partial<Settings>) => void;
  clearAll: () => void;
}

const defaultSettings: Settings = {
  studentName: '',
  schoolName: '',
  defaultPaperTitle: '',
  omrPrefill: true,
  pro: true,
  geminiKey: '',
  geminiModel: 'gemini-2.5-flash',
  accent: 'teal',
};

export const useApp = create<State>()(
  persist(
    (set, get) => ({
      papers: [],
      results: [],
      scans: [],
      settings: defaultSettings,

      savePaper: (p) =>
        set((s) => {
          const i = s.papers.findIndex((x) => x.id === p.id);
          if (i >= 0) {
            const papers = [...s.papers];
            papers[i] = { ...p, updatedAt: Date.now() };
            return { papers };
          }
          return { papers: [p, ...s.papers].slice(0, 300) };
        }),

      deletePaper: (id) => set((s) => ({ papers: s.papers.filter((p) => p.id !== id) })),

      getPaper: (id) => get().papers.find((p) => p.id === id),

      addResult: (r) => set((s) => ({ results: [r, ...s.results].slice(0, 200) })),

      addScan: (s2) => set((s) => ({ scans: [s2, ...s.scans].slice(0, 100) })),

      clearScans: () => set({ scans: [] }),

      setSettings: (patch) => set((s) => ({ settings: { ...s.settings, ...patch } })),

      clearAll: () => set({ papers: [], results: [], scans: [], settings: defaultSettings }),
    }),
    { name: 'tutors-desk-nova-v1' },
  ),
);

/** Compact index for the library list. */
export function paperEntries(papers: SavedPaper[]): PaperEntry[] {
  return papers.map((p) => ({
    id: p.id,
    title: p.title,
    subjectId: p.subjectId,
    mode: p.mode,
    createdAt: p.createdAt,
    questionCount: p.sections.reduce((n, s) => n + s.questions.length, 0),
  }));
}
