#!/usr/bin/env bash
# run-comparator.sh <project-dir>
#
# Rerun a Palomar comparator check the way the CI does, with the two fixes that are
# required on an ordinary machine and are not in the upstream script:
#
#   1. ulimit -s 262144   — the default 8 MB stack segfaults the comparator while it
#                           garbage-collects a ~400 MB export. See evidence.md §7.
#   2. print the project pins — if .github/pins/<project>.env exists it silently replaces
#                           the registry defaults, and a PASS without saying so is not
#                           reproducible by a third party.
#
# Linux / WSL2 only (needs bubblewrap, go, cargo, jq). First run ~12 min, it compiles
# comparator + lean4export + nanoda + landrun.

set -euo pipefail
P="${1:-}"
if [ -z "$P" ] || [ ! -d "$P" ]; then
  echo "usage: run-comparator.sh <project-dir>" >&2
  exit 2
fi
cd "$P"

case "$(uname -s)" in
  Linux) ;;
  *) echo "error: this needs Linux/WSL2 (bubblewrap sandbox). On Windows use: wsl.exe -u root -- bash $0 $P" >&2; exit 2 ;;
esac

for b in go cargo jq bwrap git; do
  command -v "$b" >/dev/null 2>&1 || { echo "error: missing '$b'" >&2; exit 2; }
done

proj="$(basename "$(pwd)")"
pin="../.github/pins/${proj}.env"
echo "== project: $proj"
echo "== toolchain: $(cat lean-toolchain 2>/dev/null || echo unknown)"
if [ -f "$pin" ]; then
  echo "== pins in effect (these REPLACE the registry defaults):"
  grep -vE '^\s*(#|$)' "$pin" | sed 's/^/   /'
else
  echo "== pins: none, registry defaults apply"
fi

echo "== ulimit -s 262144 (required; see evidence.md §7)"
ulimit -s 262144

echo "== running ../.github/scripts/comparator-check.sh"
set +e
bash ../.github/scripts/comparator-check.sh
rc=$?
set -e

echo "== COMPARATOR_EXIT=$rc"
if [ "$rc" -eq 0 ]; then
  echo "== PASS. Quote it together with the pins above and the two stack/sandbox caveats."
elif [ "$rc" -eq 139 ]; then
  echo "== 139 = segfault. Check 'ulimit -s' took effect, and dmesg for 'comparator[...]: segfault'." >&2
fi
exit "$rc"
