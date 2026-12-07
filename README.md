# Scratch

A persistent scratchpad for Omarchy. One window, one text, autosaved. Open it, type, close it; next time it is exactly as you left it.

![Scratch](docs/screenshot.png)

## Shortcuts

| Key      | Action                              |
| -------- | ----------------------------------- |
| Ctrl+K   | Clear the pad                       |
| Ctrl+D   | Insert the current date and time    |
| F1 or Ctrl+? | Show or hide the shortcuts      |
| Ctrl+Q   | Quit                                |
| Ctrl+W   | Close the window                    |

The pad lives at `~/.local/share/scratch/scratchpad.txt`. Writes are atomic
(`QSaveFile`), so a crash while typing leaves the old version intact.

## Build

```sh
bin/build
bin/test
cmake --install build --prefix ~/.local
```

After `cmake --install`, Scratch appears in the Omarchy app launcher
(`Super + Space`). Before switching to a packaged install, remove the local
copy with `xargs rm < build/install_manifest.txt`, or its `.desktop` entry
keeps shadowing the package's.
