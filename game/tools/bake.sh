#!/usr/bin/env bash
# Bake every backdrop's three moods to img/bd/<id>_{cold,neutral,warm}.png with pixelcore's live renderer.
# Uses Vulkan (pixelcore's composite shader fails on Chrome's default D3D11 backend on this laptop).
#   bash tools/bake.sh [id ...]        (default: every backdrops/*.plan.json)    needs the dev server on PX_PORT
set -euo pipefail
cd "$(dirname "$0")/.."
S="$(cd ../.claude/skills/pixelcore && pwd)"
export CHROME="${CHROME:-C:/Program Files/Google/Chrome/Application/chrome.exe}" PX_PORT="${PX_PORT:-8393}" PX_GPU="${PX_GPU:-vulkan}"
ids=("$@"); [ ${#ids[@]} -eq 0 ] && for f in backdrops/*.plan.json; do b=$(basename "$f"); ids+=("${b%.plan.json}"); done
mkdir -p img/bd shots/bake
for id in "${ids[@]}"; do
  node "$S/scripts/shot.mjs" index.html --out "shots/bake/$id.png" --strict --step 30 \
    --vary cold="bake=-1&bd=$id" --vary neutral="bake=0&bd=$id" --vary warm="bake=1&bd=$id"
  for v in cold neutral warm; do cp "shots/bake/${id}_$v.png" "img/bd/${id}_$v.png"; done
  echo "baked $id -> img/bd/${id}_{cold,neutral,warm}.png"
done
