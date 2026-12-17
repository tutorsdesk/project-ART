# Tutor's Desk · Nova ⚡

A from-scratch, futuristic rebuild of the [tutorsdesk/SSC](https://github.com/tutorsdesk/SSC) Flutter app — the
question-paper studio for SSC 2027 tutors in Bangladesh. Same brains (the
5,279-question bank, board patterns, OMR workflow), a completely new body:
a dark, glassy, aurora-lit web experience built for today's screens.

## What's inside

| Area | What you get |
| --- | --- |
| **Dashboard** | Live bank stats, one-tap builders, recent papers, accuracy tracking |
| **Paper Studio** | 4 builders — Chapter Model Test, Full Model Test (official SSC-2027 board pattern incl. math division quotas), Custom MCQ + OMR (chapter quotas, ≤100), Customised mix |
| **Question Bank** | All 5,279 MCQ/SAQ/CQ questions, filter by subject/chapter/type, full-text search, answer keys + explanations |
| **Practice Arena** | Timed-style quiz runs with instant feedback, explanations, scorecards, session history |
| **Paper Library** | Saved papers (localStorage), rename, print, delete |
| **Print / PDF** | Pixel-stable A4 rendering — print dialog → Save as PDF (Bengali fonts embedded) |
| **OMR Lab** | Scanner-locked A4 answer sheets + photo grading: auto corner-mark detection, homography warp, bubble sampling, ambiguity flags, answer-key scoring |
| **MiMi AI** | Gemini-powered assistant (bring your own key, stored locally) with photo questions; demo mode without a key |
| **Settings** | Local profile, accent themes, OMR prefill, backup export/import — zero servers |

## Run

```bash
npm install
npm run dev      # http://localhost:5173
npm run build    # production bundle in dist/
```

## Architecture

```
src/
  lib/       types · bank loader (public/data/questions/*.json) · board patterns
             builders (4 generators → SavedPaper) · zustand store · utils
  omr/       geometry.ts — single source of truth for sheet mm-coordinates
             scan.ts     — Otsu → components → corner lock → homography → decode
  components/ UI kit · QuestionView · OmrSheet · CommandPalette (⌘K)
  layout/    AppShell (sidebar + mobile bottom nav)
  pages/     Dashboard · Bank · Practice · Studio · Papers · Print · OMR · MiMi · Settings
```

Design system: deep-void background with drifting aurora gradients, glass
surfaces, accent-reactive glows (teal / violet / amber), Space Grotesk +
Inter + Hind Siliguri typography, framer-motion transitions.

## Notes

- **Data** — question JSONs are copied from the original repo's `assets/questions/`
  (manifest-verified, 5,279 rows). The Dart-only banks (English board sets,
  Bangla literature) are not yet ported.
- **Auth** — intentionally local-only in this build (no Supabase, no bKash);
  the Pro toggle simply controls watermarks.
- **OMR** — print sheets at 100% scale ("fit to page" off) for best scans.
