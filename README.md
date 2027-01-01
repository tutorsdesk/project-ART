# পাঠদান (pathdan)

*সহজ পাঠদান, নির্ভুল মূল্যায়ন*

An offline-first question-paper studio and rapid-fire OMR batch scanner for
Bangladeshi SSC teachers and coaching centers. Flutter (Android + Windows)
with Supabase for auth, profiles, and live plan data.

## Status

Foundation only (commit 1):

- Project config, strict analyzer (correctness lints as errors)
- Flat matte design tokens and shared `td_ui` widgets
- 4-tab workspace shell (Home · Papers · Results · More), rail past 900px
- Type-checked SharedPreferences readers, Bengali digit normalizer
- Design-invariant tests (no Material Icons, no glass/blur/gradients, no B&W mode)
- Supabase migration for `subscription_plans` and `profiles` with RLS
- CI: Android (analyze, test, format, APK) and Windows build

Not yet built: the 24 screens, the OMR engine (`OMrGeometry`, orientation probe,
homography, grading), QR encode/decode, the roster parser, Supabase auth flows,
and the `omr-smoke` headless job. See the roadmap in the project notes.

## Setup

```bash
flutter pub get
flutter analyze
flutter test
```

Platform folders (`android/`, `windows/`) are generated with
`flutter create --platforms=android,windows --org com.tutorsdesk .` on a
machine with the Flutter SDK. Bundled font files go in `assets/fonts/`
(HindSiliguri Regular and Bold).

## Rules

- Flat matte UI only. Phosphor icons only.
- OMR: pink/red drop-out template only. No B&W mode anywhere.
- Never hardcode prices or secrets; read plans from `subscription_plans`.
- Check `context.mounted` after every await before navigating or showing dialogs.
