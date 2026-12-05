#!/usr/bin/env bash
# probe.sh <project-dir>
#
# Static fingerprint of a Palomar-style Lean project, plus the three checks that need
# no build. Three-state exit:
#   0  every check agrees with the paper
#   1  a claim is contradicted (checked set contains something the paper never states)
#   2  a claim cannot be reproduced from the artifact (UNDETERMINED, fail closed)
#
# No Lean install needed. Requires: git, jq.

set -u
P="${1:-}"
if [ -z "$P" ] || [ ! -d "$P" ]; then
  echo "usage: probe.sh <project-dir>" >&2
  exit 2
fi
cd "$P" || exit 2

rc=0
say() { printf '%s\n' "$*"; }

say "== identity"
[ -f lean-toolchain ] && say "toolchain : $(cat lean-toolchain)" || { say "toolchain : MISSING"; rc=2; }
if [ -f lake-manifest.json ]; then
  say "mathlib   : $(jq -r '.packages[]? | select(.name=="mathlib") | .rev' lake-manifest.json 2>/dev/null | head -1)"
fi
say "commit    : $(git rev-parse --short HEAD 2>/dev/null || echo 'not a git checkout')"

say ""
say "== checked set (comparator.json)"
if [ -f comparator.json ]; then
  say "theorems  : $(jq -r '.theorem_names | join(", ")' comparator.json)"
  say "axioms    : $(jq -r '.permitted_axioms | join(", ")' comparator.json)"
  say "nanoda    : $(jq -r '.enable_nanoda' comparator.json)"
else
  say "comparator.json MISSING"; rc=2
fi

say ""
say "== check 1: is every checked theorem stated in the paper?"
if [ -f paper.tex ]; then
  # strip CR (jq and git on Windows emit CRLF) and LaTeX's escaped underscores
  paper_txt=$(tr -d '\r' < paper.tex | sed 's/\\_/_/g')
  extra=0
  for t in $(jq -r '.theorem_names[]' comparator.json 2>/dev/null | tr -d '\r'); do
    short="${t##*.}"                      # Solution.foo -> foo
    camel=$(printf '%s' "$short" | sed -E 's/(^|_)([a-z])/\U\2/g')   # foo_bar -> FooBar
    n=$(printf '%s' "$paper_txt" | grep -cF -e "$short" -e "$camel" || true)
    say "  $t -> occurrences in paper.tex: ${n:-0}"
    [ "${n:-0}" -eq 0 ] && extra=1
  done
  if [ "$extra" -ne 0 ]; then
    say "  VERDICT: checked set contains a statement the paper never makes"
    rc=1
  else
    say "  VERDICT: every checked theorem has a paper counterpart"
  fi
else
  say "  paper.tex not found, cannot compare"; [ "$rc" -eq 0 ] && rc=2
fi

say ""
say "== check 2: does the CI run every checker the paper names?"
if [ -f ../.github/scripts/comparator-check.sh ]; then
  ci_kernels=$(grep -oE "NANODA|lean4lean|con-leche|con-ron" ../.github/scripts/comparator-check.sh | tr -d "\r" | sort -u | tr "\n" " ")
  say "  kernels wired in CI: ${ci_kernels:-none detected}"
  if [ -f paper.tex ]; then
    claimed=$(grep -oE "con-leche|con-ron|lean4lean" paper.tex | sort -u | tr '\n' ' ')
    say "  kernels named in paper: ${claimed:-none}"
    for k in $claimed; do
      case " $ci_kernels " in
        *" $k "*) ;;
        *) say "  VERDICT: '$k' is claimed by the paper but not run by CI -> UNDETERMINED"
           rc=2 ;;
      esac
    done
  fi
else
  say "  ../.github/scripts/comparator-check.sh not found"
  [ "$rc" -eq 0 ] && rc=2
fi

say ""
say "== check 3: can the claimed kernels run on the pinned toolchain?"
if command -v lake >/dev/null 2>&1; then
  if lake check --help >/dev/null 2>&1; then
    say "  lake check: available"
  else
    say "  lake check: NOT available on this toolchain ($(cat lean-toolchain 2>/dev/null))"
    say "  VERDICT: kernels shipped from Lean 4.35 (con-leche / con-ron) cannot be run here"
    rc=2
  fi
else
  say "  lake not on PATH, skipped"
fi

say ""
case "$rc" in
  0) say "RESULT: PASS" ;;
  1) say "RESULT: FAIL (a checked statement has no paper counterpart)" ;;
  *) say "RESULT: UNDETERMINED (a claim cannot be reproduced from the artifact)" ;;
esac
exit "$rc"
