#!/usr/bin/env python3
"""Copy the verified Godot web export into the GitHub Pages directory."""
from pathlib import Path
import shutil
root=Path(__file__).resolve().parents[1]
web=root/'web'
docs=root/'docs'
for f in ('index.html','index.js','index.pck','index.wasm','index.png','index.icon.png','index.apple-touch-icon.png','index.audio.worklet.js','index.audio.position.worklet.js'):
    if not (web/f).is_file(): raise SystemExit(f'Missing exported asset: {f}')
    shutil.copy2(web/f, docs/('play.html' if f=='index.html' else f))
print('Updated Pages game export; landing, history, manual and notices preserved.')
