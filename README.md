<div align="center">

<img src="docs/images/banner.png" alt="পাঠদান (Pathdan) brand banner" width="100%">

<h1>পাঠদান</h1>

**Pathdan**  ·  ![Brand](https://img.shields.io/badge/brand-emerald%20%230D4F35-0D4F35?style=flat-square) ![Theme](https://img.shields.io/badge/theme-flat%20matte-EAF4EF?style=flat-square&labelColor=0D4F35)

### সহজ পাঠদান, নির্ভুল মূল্যায়ন
*Simple teaching, accurate assessment.*

An offline-first question-paper studio and rapid-fire OMR batch scanner for
SSC teachers and coaching centres in Bangladesh.

[![Android](https://github.com/tutorsdesk/project-ART/actions/workflows/android.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/android.yml)
[![Windows](https://github.com/tutorsdesk/project-ART/actions/workflows/windows.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/windows.yml)
[![omr-smoke](https://github.com/tutorsdesk/project-ART/actions/workflows/omr-smoke.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/omr-smoke.yml)
[![Latest release](https://img.shields.io/github/v/release/tutorsdesk/project-ART?label=latest&color=0D4F35)](https://github.com/tutorsdesk/project-ART/releases/latest)

[Features](#-features) · [How it works](#-how-scanning-works) · [Getting started](#-getting-started) · [Release](#-release) · [License](#-license)

</div>

---

## ✨ Why Pathdan

Pathdan does three jobs for a teacher, with no internet connection needed:

| | Job | Outcome |
| :-: | --- | --- |
| 📝 | **Create papers** | SSC 2027 pattern or a custom layout, in English or বাংলা, exported as PDF |
| 🖨️ | **Print OMR sheets** | Pink drop-out answer sheets for 15 to 100 MCQs |
| ⚡ | **Scan in batches** | Camera or photo capture, instant marks, review of unclear answers, class summary |

## 🧭 Features

<table>
<tr>
<td width="50%" valign="top">

**📚 Papers**
- SSC 2027 pattern templates
- MCQ, creative (CQ), and short questions
- Add, edit, reorder, undo and redo
- Bengali digits and labels

**🖨️ Paper and OMR PDFs**
- Paper export in English or বাংলা
- Bundled Bengali fonts (HindSiliguri, Noto Serif Bengali)
- OMR sheets with registration corners
- Optional QR code, off by default

</td>
<td width="50%" valign="top">

**⚡ Batch scanning**
- Sittings scanned from camera or gallery
- Answers read per question, `?` for unclear marks
- Sheet review to fix flagged answers and roll numbers

**📊 Results**
- Class summary with per-question miss rates
- Worst questions first, over 50% flagged
- Shareable results view

</td>
</tr>
<tr>
<td width="50%" valign="top">

**👥 Rosters**
- Create a batch and paste a student list
- Import roll numbers in one step

</td>
<td width="50%" valign="top">

**🌐 Language and accounts**
- English or বাংলা from Settings, saved on the device
- On-device accounts with profile editing

</td>
</tr>
</table>

## 🗺️ Status

| Area | State |
| --- | --- |
| Paper editor, PDF export, SSC 2027 pattern | ✅ Implemented |
| OMR sheet generation and batch scanning engine | ✅ Implemented, verified headlessly in CI (`omr-smoke`) |
| Rosters, batch summary, results, sharing | ✅ Implemented |
| Bangla UI and PDF labels | ✅ Implemented |
| Help & Support | ✅ Implemented |
| On-device accounts | ✅ Implemented (local only) |
| Supabase auth and profiles | 🔜 Planned. `AuthService` is the interface a Supabase implementation will replace. |
| Plan & Billing | 🔜 Planned. Shows an honest empty state until a backend is connected. No prices are hardcoded. |
| AI Assistant | 🔜 Planned. The chat screen is ready and shows a "not configured" state. |

> The OMR engine is pure Dart and tested in CI. Real-phone photo quality has not been field-tested yet.

## 🔍 How scanning works

```mermaid
flowchart LR
    A[📷 Photo or camera] --> B[Find corner squares]
    B --> C[Rectify to 200 dpi template]
    C --> D[Orient sheet: 4 rotations]
    D --> E[Mask pink drop-out ink]
    E --> F{Classify each bubble}
    F -->|fill ≥ 0.45| G[Answer A–D]
    F -->|weak 0.22–0.45| H[? unclear]
    F -->|below 0.22| I[- blank]
    G --> J[Sheet review]
    H --> J
    I --> J
    J --> K[📊 Batch results]
```

Pink drop-out printing keeps the scanner from reading the template itself.
The thresholds are fixed, so the same sheet always gives the same answer.

## 🏗️ Architecture

```mermaid
flowchart TB
    UI["Screens · lib/features"] --> Paper["Papers · lib/paper"]
    UI --> OMR["OMR engine · lib/omr"]
    UI --> Roster["Rosters · lib/roster"]
    UI --> Loc["Language · lib/core"]
    OMR --> QR["QR codec · lib/qr"]
    Paper --> Store[("On-device stores · lib/data")]
    Roster --> Store
    OMR --> Store
    UI -. planned .-> Cloud[("Supabase · planned")]
```

## 🚀 Getting started

**Requirements:** Flutter **3.35.7** (pinned in CI) and Python 3, used only to set the display name.

```bash
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

Platform folders are generated, not committed:

```bash
flutter create --platforms=android,windows --org com.pathdan --project-name pathdan .
python3 tool/set_platform_names.py   # sets the পাঠদান display name
```

<details>
<summary><b>📁 Project layout</b></summary>

| Path | Contents |
| --- | --- |
| `lib/app`, `lib/main.dart` | Entry point, theme wiring, startup |
| `lib/features/` | Screens, grouped by feature |
| `lib/paper/` | Paper model, SSC 2027 pattern, editing, PDF layout |
| `lib/omr/` | OMR engine: geometry, homography, rectification, decoding, grading |
| `lib/qr/` | QR payload and Reed–Solomon codec |
| `lib/data/`, `lib/roster/` | Local stores and roster parsing |
| `lib/core/` | Localization, Bangla strings, preference readers |
| `lib/theme/`, `lib/widgets/` | Design tokens and shared widgets |
| `assets/fonts/` | HindSiliguri and Noto Serif Bengali (SIL OFL) |
| `supabase/migrations/` | Planned backend schema |
| `tool/` | Build helper scripts |
| `test/` | Unit, widget, and design-invariant tests |

</details>

## 🌐 Language

Settings → Language switches the app between **English** and **বাংলা**. The
choice is saved under `app_language`. Bangla text lives in
`lib/core/bn_strings.dart`, keyed by the English text. A missing key shows
English, so add an entry to translate a new label.

## 🎨 Design principles

- 📴 **Offline first.** Papers, scans, and results work without a network.
- ▫️ **Flat and matte.** No gradients, glass, or blur. Phosphor icons only.
- 🩷 **Pink drop-out OMR only.** There is no black-and-white mode.
- 🎯 **Fixed OMR thresholds** (fill 0.45, weak 0.22) so results are repeatable.
- 🔐 **No hardcoded prices or secrets.** Plans will come from the backend.

## ✅ Testing and CI

| Workflow | Runs on | Checks |
| --- | --- | --- |
| `android.yml` | push, pull request | Analyze, format, tests, release APK artifact |
| `windows.yml` | push, pull request | Analyze, tests, Windows release build |
| `omr-smoke.yml` | push, pull request | Headless OMR end-to-end scan |
| `release.yml` | `vX.Y.Z` tag | Builds APK and Windows zip, publishes the release |

## 📦 Release

Pushing a `vX.Y.Z` tag runs `release.yml`. It builds the Android APK and the
Windows zip, then publishes a GitHub release that is not a prerelease and is
marked as the latest.

```bash
git tag -a v1.0.0 -m "পাঠদান 1.0.0"
git push origin v1.0.0
```

> **Signing:** release builds currently use the Flutter template's debug
> signing. Before a store release, add an upload keystore as repository
> secrets. Never commit keystores or `key.properties`.

## 🤝 Contributing

1. Branch from `main` and keep each change focused.
2. Run `flutter analyze`, the format check, and `flutter test` before pushing.
3. Keep Dart files under 2,000 lines and lines within 80 columns.
4. Keep the fixed OMR thresholds and the pink drop-out template.

## 📄 License

**All rights reserved.** Pathdan is proprietary software, not open source.
© 2027 পাঠদান (Pathdan). See [LICENSE](LICENSE) for the full notice. No part
of this software may be copied, modified, distributed, or used without prior
written permission from the copyright holder.

---

<div align="center">
<sub>Built for teachers in Bangladesh · পাঠদান © 2027</sub>
</div>
