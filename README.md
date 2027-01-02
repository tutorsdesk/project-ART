<div align="center">

# পাঠদান (Pathdan)

**সহজ পাঠদান, নির্ভুল মূল্যায়ন**
*Simple teaching, accurate assessment.*

An offline-first question-paper studio and rapid-fire OMR batch scanner for
SSC teachers and coaching centres in Bangladesh.

[![Android](https://github.com/tutorsdesk/project-ART/actions/workflows/android.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/android.yml)
[![Windows](https://github.com/tutorsdesk/project-ART/actions/workflows/windows.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/windows.yml)
[![omr-smoke](https://github.com/tutorsdesk/project-ART/actions/workflows/omr-smoke.yml/badge.svg)](https://github.com/tutorsdesk/project-ART/actions/workflows/omr-smoke.yml)
[![Latest release](https://img.shields.io/github/v/release/tutorsdesk/project-ART?label=latest)](https://github.com/tutorsdesk/project-ART/releases/latest)

</div>

---

## Overview

Pathdan helps a teacher do three jobs in one app, without needing an
internet connection:

1. **Create question papers** from the SSC 2027 pattern or a custom layout,
   in English or বাংলা, and export them as PDF.
2. **Print pink drop-out OMR sheets** for multiple-choice questions.
3. **Scan filled sheets in batches** with a phone camera or photo, review
   unclear marks, and get a class summary with a per-question miss rate.

## Features

| Area | What it does |
| --- | --- |
| **Papers** | Create papers from the SSC 2027 pattern or a custom layout. Add, edit, reorder, and undo MCQ, creative (CQ), and short questions. |
| **Paper PDF** | Export a paper as PDF. Labels switch between English and বাংলা with the bundled Bengali fonts. |
| **OMR sheets** | Print pink drop-out answer sheets for 15, 25, 30, 50, or 100 MCQs, with registration corners and an optional QR code (off by default). |
| **Batch scanning** | Scan sheets from the camera or gallery in a sitting. The engine reads answers and flags unclear marks for review. |
| **Sheet review** | Fix flagged answers and roll numbers before saving. |
| **Rosters** | Create a batch, paste a student list, and import it. |
| **Results** | Per-question miss rates (worst first, over 50% flagged), the class summary, and a shareable results view. |
| **Accounts** | Create an account, sign in, edit your profile, and sign out. Data stays on the device. |
| **Language** | English or বাংলা from Settings. The choice is saved and applies to the UI and paper PDFs. |

## Status

| Area | State |
| --- | --- |
| Paper editor, PDF export, SSC 2027 pattern | Implemented |
| OMR sheet generation and batch scanning engine | Implemented; verified headlessly in CI (`omr-smoke`) |
| Rosters, batch summary, results, sharing | Implemented |
| Bangla UI and PDF labels | Implemented |
| Help & Support | Implemented, with a placeholder-free support address |
| On-device accounts | Implemented (local only) |
| Supabase auth and profiles | **Planned.** `AuthService` is the interface a Supabase implementation will replace. |
| Plan & Billing | **Planned.** Shows an honest empty state until a backend is connected. No prices are hardcoded. |
| AI Assistant | **Planned.** The chat screen is ready. It shows a "not configured" state until a service is connected. |

The OMR engine is pure Dart and is tested in CI. Real-phone photo quality has
not been field-tested yet.

## Getting started

### Requirements

- Flutter **3.35.7** (pinned in CI; newer SDKs reject the pinned Phosphor icon package)
- Python 3, used only to set the display name in generated platform folders

### Run the checks

```bash
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

### Generate platform folders

The `android/` and `windows/` folders are generated, not committed:

```bash
flutter create --platforms=android,windows --org com.pathdan --project-name pathdan .
python3 tool/set_platform_names.py
```

The script sets the display name to পাঠদান. It skips folders that do not
exist, so it is safe to run on any platform.

## Project layout

| Path | Contents |
| --- | --- |
| `lib/app`, `lib/main.dart` | App entry point, theme wiring, startup |
| `lib/features/` | Screens, grouped by feature (papers, editor, scan, results, rosters, auth, settings, help, billing, AI) |
| `lib/paper/` | Paper model, SSC 2027 pattern, editing, PDF layout |
| `lib/omr/` | OMR engine: geometry, homography, rectification, decoding, grading, sheet PDF |
| `lib/qr/` | QR payload and Reed–Solomon codec |
| `lib/data/`, `lib/roster/` | Local stores (SharedPreferences) and roster parsing |
| `lib/core/` | Localization, Bangla strings, preference readers |
| `lib/theme/`, `lib/widgets/` | Design tokens and shared widgets |
| `assets/fonts/` | HindSiliguri and NotoSerifBengali (SIL Open Font License) |
| `supabase/migrations/` | Planned backend schema (subscription plans) |
| `tool/` | Build helper scripts |
| `test/` | Unit, widget, and design-invariant tests |

## Language

Settings → Language switches the app between **English** and **বাংলা**. The
choice is saved under the `app_language` key. Bangla text lives in
`lib/core/bn_strings.dart`, keyed by the English text. A key that is missing
there shows English, so add an entry to translate a new label.

## Design principles

- **Offline first.** Papers, scans, and results work without a network.
- **Flat and matte.** No gradients, glass, or blur. Phosphor icons only.
- **Pink drop-out OMR only.** There is no black-and-white mode.
- **Fixed OMR thresholds** (fill 0.45, weak 0.22) so results are repeatable.
- **No hardcoded prices or secrets.** Plans will come from the backend.

## Testing and CI

| Workflow | Runs on | Checks |
| --- | --- | --- |
| `android.yml` | push, pull request | Analyze, format, tests, release APK artifact |
| `windows.yml` | push, pull request | Analyze, tests, Windows release build |
| `omr-smoke.yml` | push, pull request | Headless OMR end-to-end scan |
| `release.yml` | `vX.Y.Z` tag | Builds APK and Windows zip, publishes the release |

## Release

Official releases are built by `.github/workflows/release.yml` when a
`vX.Y.Z` tag is pushed. The workflow builds the Android APK and the Windows
zip, then publishes a GitHub release that is not a prerelease and is marked
as the latest.

```bash
git tag -a v1.0.0 -m "পাঠদান 1.0.0"
git push origin v1.0.0
```

To build the same artifacts locally:

```bash
flutter build apk --release
flutter build windows --release
```

> **Signing:** release builds currently use the Flutter template's debug
> signing. Before a store release, add an upload keystore as repository
> secrets and configure it in `android/app/build.gradle`. Never commit
> keystores or `key.properties`.

## Contributing

1. Branch from `main` and keep each change focused.
2. Run `flutter analyze`, the format check, and `flutter test` before pushing.
3. Keep Dart files under 2,000 lines and lines within 80 columns.
4. Follow the design principles above. Any change to the OMR engine must keep
   the fixed thresholds and the pink drop-out template.

## License

**All rights reserved.** Pathdan is proprietary software, not open source.
© 2027 পাঠদান (Pathdan). See [LICENSE](LICENSE) for the full notice. No part
of this software may be copied, modified, distributed, or used without prior
written permission from the copyright holder.
