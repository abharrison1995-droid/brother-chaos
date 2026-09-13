#!/bin/sh
set -eu
SOURCE="${1:?path to preserved Gemini MP4}"
SOURCE=$(CDPATH= cd -- "$(dirname -- "$SOURCE")" && pwd)/$(basename -- "$SOURCE")
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
PACKAGE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"
python3 "$ROOT/tools/sprite_animation/process_video_to_sheet.py" "$SOURCE" "$ROOT/tools/sprite_animation/jabba_video_take02_512.json" "$PACKAGE/512" > "$PACKAGE/512/process.log"
python3 "$ROOT/tools/sprite_animation/process_video_to_sheet.py" "$SOURCE" "$ROOT/tools/sprite_animation/jabba_video_take02_128.json" "$PACKAGE/128" > "$PACKAGE/128/process.log"
python3 "$PACKAGE/render_previews.py"
