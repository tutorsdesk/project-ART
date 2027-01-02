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
- CI: Android (analyze, test, format, APK), Windows build, and `omr-smoke` (headless OMR end-to-end)

OMR engine (pure Dart, `lib/omr/`):

- `OmrGeometry`: single source of truth for the 1654 x 2339 px (200 dpi) pink drop-out template
- Homography (DLT solve + inverse), corner-square detection, page rectification
- Four-rotation orientation probe with the `identity.varMean < 60 && identity.varMean * 2 < blank.varMean` guard
- Per-panel ring refinement (±12 px, accepted only when it beats (0,0))
- Red-channel dropout + Bradley-Roth masking; fixed `fillThreshold = 0.45`, `weakThreshold = 0.22`
- `classifyRow`, `composeDigits` (`?` for unclear), count detection with a mismatch flag
- `td1:<paperToken>:<total>:<set>` payload codec (QR matrix encode/decode not yet built)

Not yet built: the 24 screens, the QR matrix codec, the photo decoding adapter
(camera/gallery bytes to `OmrImage`), the roster parser, and Supabase auth flows.
The OMR code has not yet been compiled or run on a machine with the Flutter SDK.

## Setup

```bash
flutter pub get
flutter analyze
flutter test
```

Platform folders (`android/`, `windows/`) are generated with
`flutter create --platforms=android,windows --org com.pathdan .` on a
machine with the Flutter SDK. Bundled font files go in `assets/fonts/`
(HindSiliguri Regular; NotoSerifBengali Regular and Bold).

## Language

Settings → Language switches the UI between English and বাংলা, and the
choice is saved. Bangla text lives in `lib/core/bn_strings.dart`, keyed by
the English string. A key that is missing there shows English, so add an
entry there to translate a new label. Paper PDFs use the same switch.

## Release

Official builds come from `.github/workflows/release.yml` when a `vX.Y.Z`
tag is pushed. It builds the Android APK and the Windows zip, then publishes
a GitHub release that is not a prerelease and is marked as latest.

```bash
git tag v1.0.0
git push origin v1.0.0
```

To build the same artifacts locally:

```bash
flutter create --platforms=android,windows --org com.pathdan --project-name pathdan .
python3 tool/set_platform_names.py   # sets the পাঠদান display name
flutter build apk --release
flutter build windows --release
```

Do not commit the generated `android/` and `windows/` folders. Release
builds currently use the template's debug signing. Add an upload keystore
as repository secrets before a store release.

## Rules

- Flat matte UI only. Phosphor icons only.
- OMR: pink/red drop-out template only. No B&W mode anywhere.
- Never hardcode prices or secrets; read plans from `subscription_plans`.
- Check `context.mounted` after every await before navigating or showing dialogs.
