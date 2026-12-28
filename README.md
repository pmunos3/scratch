# Scratch

A persistent scratchpad for Omarchy. Many named pads in one window, autosaved. Open it, type, close it; next time it is exactly as you left it.

![Scratch on the default theme](docs/screenshot.png)

[![Test](https://github.com/pmunos3/scratch/actions/workflows/test.yml/badge.svg)](https://github.com/pmunos3/scratch/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Omarchy](https://img.shields.io/badge/for-Omarchy-7aa2f7.svg)](https://omarchy.org)

## Why

Every desktop has a text file you keep open "just to paste a thing into." Scratch is that file as a first-class app: one window, many named pads in a sidebar, autosaved, keyboard-driven, theming and language pulled from Omarchy live, rich-text formatting without an editor's weight.

## Shortcuts

| Key                   | Action                                   |
| --------------------- | ---------------------------------------- |
| Ctrl + N              | New pad                                  |
| Ctrl + Tab / Ctrl + Shift + Tab | Next / previous pad            |
| F2                    | Rename the current pad                   |
| Ctrl + Shift + Delete | Delete the current pad (with confirm)    |
| Ctrl + Z / Ctrl + Shift + Z | Undo / redo                        |
| Ctrl + B / Ctrl + I / Ctrl + U | Bold / italic / underline the selection |
| Ctrl + F              | Cycle sans → serif → monospace           |
| Ctrl + = / Ctrl + -   | Larger / smaller text                    |
| Ctrl + 0              | Reset the text size                      |
| Ctrl + T              | Flip light and dark locally              |
| Ctrl + K              | Clear the pad                            |
| Ctrl + D              | Insert the current date and time         |
| F1 or Ctrl + ?        | Show or hide the shortcuts popup         |
| Ctrl + Q              | Quit                                     |
| Ctrl + W              | Close the window                         |

![Shortcuts popup](docs/shortcuts.png)

Each pad is a separate HTML file under `~/.local/share/scratch/pads/`, with a `pads.json` manifest tracking the order and the active pad. Font preferences and the light/dark flip live in `~/.local/share/scratch/settings.ini`. Writes are atomic (`QSaveFile`), so a crash while typing leaves the old version intact. A pre-named-pads `scratchpad.html` (or the older `scratchpad.txt`) is read on first launch and migrated into one pad called "Scratch"; the original file is renamed `.bak` so nothing is lost.

## Install

### From source

Everything Scratch needs ships with Omarchy. On another Arch install:

```sh
sudo pacman -S --needed base-devel cmake qt6-base qt6-declarative qt6-multimedia qt6-svg qt6-wayland ffmpeg
git clone https://github.com/pmunos3/scratch.git
cd scratch
bin/build
bin/test
cmake --install build --prefix ~/.local
```

After `cmake --install`, Scratch appears in the Omarchy app launcher (`Super + Space`). Before switching to a packaged install later, remove the local copy with `xargs rm < build/install_manifest.txt`, or its `.desktop` entry will keep shadowing the package's.

### From Omarchy (planned)

Once packaged in [`omacom/omarchy-pkgs`](https://github.com/omacom/omarchy-pkgs) this will become a one-liner:

```sh
omarchy-pkg-add scratch   # not available yet
```

Tracking: [#1](https://github.com/pmunos3/scratch/issues).

## Releases

Releases are cut on tags. See the [releases page](https://github.com/pmunos3/scratch/releases) for every published version; `main` is where unreleased work lives.

- **v0.1.0** — first public cut: persistent rich-text pad, autosave, font + size + bold/italic/underline, English/Danish/Arabic.

## Packaging

The reference package will live in [`omacom/omarchy-pkgs`](https://github.com/omacom/omarchy-pkgs) as `pkgbuilds/scratch/`, built from the release tarball, following the omarchy-make-app convention. Other distro maintainers are welcome to package Scratch against any Qt 6.6+ build with QtQuick, QtQuickControls2, QtSvg, QtDBus and QtTest.

Minimum build-time requirements:

- CMake ≥ 3.21
- A C++17 compiler
- Qt 6.6 or newer (`qt6-base`, `qt6-declarative`, `qt6-svg`, `qt6-wayland`)

Runtime requirements beyond Qt:

- Hyprland (optional; enables live rounding and theme reload)
- xdg-desktop-portal (optional; only needed once a file picker is added)

To package, point the build system at this repository at a tag:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
cmake --install build --prefix /usr
```

That installs the binary, `.desktop` file, SVG icon, and LICENSE under the standard FHS paths.

## Translations

Scratch follows the language picked under Omarchy's **Setup → Region → Language**, live. Every visible string goes through `qsTr()` and lives in a per-language JSON catalog at `src/i18n/<code>.json`. `en.json` is the source of truth; other catalogs are a subset — any missing string falls back to English, so a partial translation is still useful.

Shipped so far:

| Code | Language           | Status      |
| ---- | ------------------ | ----------- |
| en   | English            | source      |
| da   | Dansk              | complete    |
| ar   | العربية (RTL)       | complete    |

To add a new language:

1. Copy `src/i18n/en.json` to `src/i18n/<code>.json`.
2. Replace each English string with the translation. Keep `%1`, `%Ln` and other placeholders exactly; add plural forms (`one`, `few`, `many`, `other` — whichever your language uses).
3. Run `bin/test`. The `catalogsMatchTheEnglishOne` test catches missing forms and mismatched placeholders.
4. Open a pull request, or [an i18n issue](https://github.com/pmunos3/scratch/issues/new?template=translation.md) and attach the JSON.

For right-to-left languages, no extra work is needed: the window mirrors automatically when Omarchy's language registry marks the language as RTL.

## Contributors

Scratch is early, and every kind of contribution is welcome: bug reports, feature ideas, translations, code, packaging for other distros.

- **File a bug** or an idea: [open an issue](https://github.com/pmunos3/scratch/issues/new/choose) — the templates ask the right questions.
- **Write code**: start at [`CONTRIBUTING.md`](CONTRIBUTING.md) for the project shape, build/test loop, and rules of thumb.
- **Translate**: see the section above.
- **Package**: see the section above.

Thanks to everyone who makes this better. New contributors will be listed here; honouring the chain of authorship for the lifetime of the project is a condition of merging.

- [@pmunos3](https://github.com/pmunos3) — original author

## License

[MIT](LICENSE). Use it, fork it, ship it.
