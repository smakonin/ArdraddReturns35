#!/bin/bash
set -e
cd "$(dirname "$0")"
printf 'Ardradd Returns local preview
Game: http://127.0.0.1:8765/play.html
History: http://127.0.0.1:8765/history.html
Press Ctrl+C to stop.
'
exec python3 -m http.server 8765 --bind 127.0.0.1 --directory docs
