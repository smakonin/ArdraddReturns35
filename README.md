# Ardradd Returns — 35th Anniversary Edition

A faithful browser restoration of Stephen Makonin's 1991 QuickBASIC RPG, originally titled *Quikk Quest 1 (QQ1): Ardradd Returns*. Created for his Grade 11 English final project, the game returns thirty-five years later using Godot 4.8.

[Play the game](https://makonin.com/ArdraddReturns35/play.html) · [History](https://makonin.com/ArdraddReturns35/history.html) · [Original manual](https://makonin.com/ArdraddReturns35/manual.html) · [Original hints & walkthrough](https://makonin.com/ArdraddReturns35/hints.html)

The original DOS game, source code and release are preserved separately at [smakonin/ArdraddReturns](https://github.com/smakonin/ArdraddReturns). The restoration uses the source at `1f10b94c847ceadc5eba8f30f2edb7e20bae402e`.

## Repository layout

| Directory | Purpose |
|---|---|
| `game/` | Godot project, source-derived art, maps and gameplay tables |
| `tools/` | Original asset decoder, DOS raster comparison and Pages export helper |
| `reference/dos/` | Raw 320×200 reference captures from the archived DOS executable |
| `docs/` | Static GitHub Pages site, browser build, history and manual |

## Play locally

Run `python3 -m http.server 8765 --bind 127.0.0.1 --directory docs` at the repository root. Open http://127.0.0.1:8765/play.html. Press M to make a hero, C to continue, I for the intro, F2 for the original opening, and F1 to skip it. Use Q to save or quit. Browser saves stay on the same browser profile and origin; local and hosted progress is separate.

## Build from source

Godot 4.8 with matching single-threaded Web export templates is required. The decoded assets are already tracked. To regenerate them from the archival source, clone the historical repository locally into the ignored `OG/` folder and check out the pinned commit:

```sh
git clone https://github.com/smakonin/ArdraddReturns.git OG
git -C OG checkout 1f10b94c847ceadc5eba8f30f2edb7e20bae402e
python3 tools/decode_assets.py
```

Then import, test, export and sync to the Pages directory:

```sh
godot --headless --path game --editor --import --quit
godot --headless --path game --quit-after 180 -- --self-test
python3 tools/compare_dos.py
mkdir -p web
godot --headless --path game --export-release Web ../web/index.html
python3 tools/publish_web.py
```

GitHub Pages serves `docs/` from `main`. The single-threaded Web build does not require cross-origin-isolation headers.

## Fidelity and validation

All fourteen original maps, EGA graphics, original quest and conclusion, shops, combat and spells, ships and first-person dungeons are implemented. DOSBox Staging 0.83.1 reference captures matched all 20,736 map-area pixels at the starting shoreline, the blocked westward move, and Castle entry. Both role quest-route regressions passed using boosted test characters; normal-difficulty full completion, precise DOS timing, font and dungeon raster parity have not been independently established. Animation timing, the browser-local save and footer controls are adaptations.

Original game © 1991 Stephen Makonin. The original archive includes the Mozilla Public License 2.0 and an all-rights-reserved copyright notice; both are preserved in LICENSE. No additional license grant for the newly written restoration is implied. Godot and its dependencies have their own licenses; see `docs/THIRD_PARTY_NOTICES.txt`. The provisional bitmap font is public domain; see `tools/font8x8_basic.h`.
