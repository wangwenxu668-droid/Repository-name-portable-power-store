#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/product_panel_skeleton.rbz"
rm -f "$OUT"
cd "$ROOT"
zip -r "$OUT" product_panel_skeleton.rb product_panel_skeleton \
  -x "*.DS_Store" -x "*__MACOSX*"
echo "Created: $OUT"