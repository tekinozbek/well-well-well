#!/usr/bin/env bash
# In-game test: runs a separate headless copy of Factorio with its own config and write-data
# folder (so it doesn't touch your saves or a running game), loads Well, Well, Well and the
# well-well-well-test harness, and prints the harness's results.
#   bash tests/run.sh [path/to/factorio.exe]      (SPACE_AGE=1 to also load Space Age)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
exe="${1:-/c/Program Files (x86)/Steam/steamapps/common/Factorio/bin/x64/factorio.exe}"
work="${TMPDIR:-/tmp}/well-well-well-test"
rm -rf "$work" && mkdir -p "$work/mods" "$work/data"
win() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
cat > "$work/config.ini" <<INI
[path]
read-data=__PATH__executable__/../../data
write-data=$(win "$work/data")
INI
cp -r "$repo" "$work/mods/well-well-well" && rm -rf "$work/mods/well-well-well/.git" "$work/mods/well-well-well/tests"
cp -r "$here/well-well-well-test" "$work/mods/well-well-well-test"
sa=false; [ "${SPACE_AGE:-0}" = 1 ] && sa=true
cat > "$work/mods/mod-list.json" <<JSON
{"mods":[{"name":"base","enabled":true},{"name":"quality","enabled":true},
{"name":"recycler","enabled":true},
{"name":"elevated-rails","enabled":$sa},{"name":"space-age","enabled":$sa},{"name":"well-well-well","enabled":true},{"name":"well-well-well-test","enabled":true}]}
JSON
cfg="$(win "$work/config.ini")"; mods="$(win "$work/mods")"; save="$(win "$work/test.zip")"
"$exe" --config "$cfg" --mod-directory "$mods" --create "$save" > "$work/create.log" 2>&1 \
  || { tail -20 "$work/create.log"; exit 1; }
"$exe" --config "$cfg" --mod-directory "$mods" --benchmark "$save" --benchmark-ticks 1500 \
  --disable-audio > "$work/bench.log" 2>&1 || true
out="$work/data/script-output/well-well-well-test.txt"
if [ -f "$out" ]; then cat "$out"; else echo "no results; see $work/bench.log"; tail -40 "$work/bench.log"; exit 1; fi
grep -q "RESULT PASS" "$out"
