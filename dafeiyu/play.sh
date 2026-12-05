#!/bin/zsh
ROOT="$(cd "$(dirname "$0")" && pwd)"
STEAM_GODOT="$HOME/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot"
if [[ -z "${GODOT:-}" && -x "$STEAM_GODOT" ]]; then
  GODOT="$STEAM_GODOT"
fi
if [[ -z "${GODOT:-}" || ! -x "$GODOT" ]]; then
  echo "找不到 Steam 里的 Godot。" >&2
  echo "期望路径：$STEAM_GODOT" >&2
  echo "也可以用 GODOT=/path/to/Godot $0" >&2
  exit 1
fi
if [[ ! -f "$ROOT/.godot/global_script_class_cache.cfg" ]]; then
  "$GODOT" --headless --import --path "$ROOT"
fi
exec "$GODOT" --path "$ROOT" "$@"
