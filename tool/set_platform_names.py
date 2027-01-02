"""Sets the Bangla display name in the generated platform folders.

Run after `flutter create --platforms=android,windows ...` (CI and the
release steps in README.md do this). Only display-name strings change;
the package id (com.pathdan) and the version (1.0.0+1) stay as they are.
Folders that do not exist are skipped, so the script is safe to run on
any platform.
"""

import pathlib
import re
import sys

DISPLAY_NAME = 'পাঠদান'
ROOT = pathlib.Path(__file__).resolve().parent.parent


def patch(path, pattern, replacement):
    text = path.read_text(encoding='utf-8')
    # A function keeps the \uXXXX escapes literal (re would read them as
    # template escapes).
    new, count = re.subn(pattern, lambda _match: replacement, text)
    if count == 0:
        sys.exit('no match for %s in %s' % (pattern, path))
    path.write_text(new, encoding='utf-8')
    print('updated %s (%d)' % (path.relative_to(ROOT), count))


def main():
    manifest = ROOT / 'android/app/src/main/AndroidManifest.xml'
    if manifest.exists():
        patch(manifest, r'android:label="[^"]*"',
              'android:label="%s"' % DISPLAY_NAME)

    main_cpp = ROOT / 'windows/runner/main.cpp'
    if main_cpp.exists():
        # Wide-string escapes keep the source ASCII for the MSVC compiler.
        escaped = ''.join('\\u%04x' % ord(ch) for ch in DISPLAY_NAME)
        patch(main_cpp, r'window\.Create\(L"[^"]*"',
              'window.Create(L"%s"' % escaped)

    # Version resource text. RC files use ASCII here for compiler safety.
    rc = ROOT / 'windows/runner/Runner.rc'
    if rc.exists():
        patch(rc, r'VALUE "FileDescription", "[^"]*"',
              'VALUE "FileDescription", "Pathdan"')
        patch(rc, r'VALUE "ProductName", "[^"]*"',
              'VALUE "ProductName", "Pathdan"')


if __name__ == '__main__':
    main()
