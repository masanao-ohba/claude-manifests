#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TEMPLATE="$SCRIPT_DIR/../templates/.claude/settings.json"
USAGE="Usage: $(basename "$0") <project-dir>"

if [ $# -ne 1 ]; then
  echo "$USAGE" >&2
  exit 1
fi

PROJECT_DIR="$1"
TARGET_DIR="$PROJECT_DIR/.claude"
TARGET="$TARGET_DIR/settings.json"

if [ ! -d "$PROJECT_DIR" ]; then
  echo "Error: Directory does not exist: $PROJECT_DIR" >&2
  exit 1
fi

if [ ! -f "$TEMPLATE" ]; then
  echo "Error: Template not found: $TEMPLATE" >&2
  exit 1
fi

if ! command -v jq &> /dev/null; then
  echo "Error: jq is required" >&2
  exit 1
fi

mkdir -p "$TARGET_DIR"

if [ ! -f "$TARGET" ]; then
  cp "$TEMPLATE" "$TARGET"
  echo "Created: $TARGET"
else
  # Merge: template hooks into existing settings
  # Existing hooks take precedence on key collision
  MERGED=$(jq -s '
    .[0] as $existing |
    .[1] as $template |
    $existing * {
      hooks: (
        ($template.hooks // {}) as $th |
        ($existing.hooks // {}) as $eh |
        ($th | keys) as $tkeys |
        reduce $tkeys[] as $k (
          $eh;
          if .[$k] then
            .[$k] as $existing_hooks |
            ($th[$k] // []) as $template_hooks |
            ($existing_hooks | map(._comment) | map(select(. != null))) as $existing_comments |
            .[$k] = ($existing_hooks + [
              $template_hooks[] |
              select(._comment as $c | $existing_comments | index($c) | not)
            ])
          else
            .[$k] = $th[$k]
          end
        )
      )
    }
  ' "$TARGET" "$TEMPLATE")

  echo "$MERGED" | jq '.' > "$TARGET"
  echo "Merged: $TARGET"
fi
