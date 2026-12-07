# Contributing to Scratch

Thanks for looking. Scratch is a single-window scratchpad for Omarchy. The shape of the project follows the [omarchy-make-app](https://github.com/omacom) conventions used by Omacut, Hype, Folio and the rest.

## Build and test

Everything the app needs ships with Omarchy. On another Arch install:

```sh
sudo pacman -S --needed base-devel cmake qt6-base qt6-declarative qt6-multimedia qt6-svg qt6-wayland ffmpeg
```

Then from the project root:

```sh
bin/build                  # cmake into build/
bin/test                   # build, run every test offscreen
bin/test -V                # ...with per-case output
cmake --install build --prefix ~/.local   # try it in the Omarchy launcher
```

Before switching to a packaged install, remove the local copy with
`xargs rm < build/install_manifest.txt` so its `.desktop` entry stops
shadowing the package's.

## Layout

```text
CMakeLists.txt              src/ as a library + app + tests, warnings, install
bin/build  bin/test         shared scripts, same across every omarchy-make-app project
src/backend.{h,cpp}         pad state, autosave, font prefs (QSettings)
src/formatter.{h,cpp}       bold/italic/underline toggles on a QTextDocument selection
src/theme.{h,cpp}           Omarchy palette + Hyprland rounding, live
src/translator.{h,cpp}      Omarchy language, live
src/Main.qml                window, layout, shortcuts
src/i18n/<code>.json        one JSON catalog per language; en.json is the source of truth
tests/scratch_tests.cpp     Qt Test, offscreen; one `private slots:` per behavior
share/scratch.desktop       launcher entry
share/scratch.svg           icon
```

Add a new C++ file to `src/`; `file(GLOB)` picks it up — no `CMakeLists.txt` change needed.

## Rules of thumb

- QML owns layout and interaction; the backend owns everything that can fail.
- Shortcuts live as `Shortcut` elements in `Main.qml`; add the key + action to the help Repeater too.
- Every new user-visible string goes through `qsTr()` / `tr()`, and into `src/i18n/en.json` as the source of truth. Other catalogs are a subset — a missing string falls back to English.
- The `catalogsMatchTheEnglishOne` test catches English drift.
- Save atomically with `QSaveFile`; never truncate the user's pad in place.
- Keep the build warning-free; `-Wall -Wextra` is on for the whole project.

## Checking the look

```sh
omarchy agent look app -- ./build/scratch            # default theme
omarchy agent look app --theme catppuccin-latte -- ./build/scratch
omarchy agent look app --language da   -- ./build/scratch
omarchy agent look app --language ar   -- ./build/scratch
omarchy agent look app --keys "F1"     -- ./build/scratch
```

`omarchy agent look app` prints the path of a PNG; open it, check nothing is clipped, overlapping, or still in English.

## Translating

Catalogs live in `src/i18n/`. Add or complete one by:

1. Copying `en.json` to `<code>.json` (e.g. `de.json`, `fr.json`).
2. Replacing each English string with the translation. A string that counts items keeps its `one` / `other` (and whatever other forms the language uses) with the `%Ln` placeholder preserved.
3. Running `bin/test` — `catalogsMatchTheEnglishOne` catches a missing form or a mismatched placeholder.

A string that is not translated stays in English at runtime; partial catalogs are fine.

## Commits and pull requests

- One commit per focused change; keep the message short and imperative.
- Rebase onto `main` before the pull request, so it merges without a merge commit.
- The repo's GitHub Actions workflow runs `bin/test` on Arch; make sure it is green before asking for review.
