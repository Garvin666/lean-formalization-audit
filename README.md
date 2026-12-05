# lean-formalization-audit

> The paper says X. The kernel checks Y. Those are not the same sentence.

An audit protocol for Lean 4 formalizations of research mathematics: map every paper
claim to the Lean statement that is actually machine-checked, and record the gap
between them.

Three-state verdict, because "the build is green" is not "the paper was checked":

```
PASS           a paper claim is matched by a checked statement, and the check reproduces here
FAIL           a paper claim is contradicted by the checked statement, or by a rerun
UNDETERMINED   a paper claim cannot be reproduced with the artifact as shipped
```

`UNDETERMINED` is the point. Fail closed: if the artifact does not let a third party
reproduce a claim, the claim is not verified — no matter how green the CI badge is.

## The gap this targets

`lake build` and a passing Palomar comparator prove one thing:

> the proof proves the statement

They do not prove:

> the statement is the paper's statement

No kernel can check the second sentence — it is a question about the *relation between
two texts*, not about a proof term. One project states this explicitly, in
`isp-hilbert-spaces/README.md:15`:

> Lean checks the proofs, but no machine checks that Statement.lean says what the paper
> says; the file is short so that a reader can check this.

That sentence is the whole attack surface. This repository is what happens when a reader
takes it up, and writes down the result in a form someone else can rerun.

## Case 1 — `isp-hilbert-spaces`

Audited at `anthropics/formal-math@6bb031d`, 2026-12-05. Upstream is a *research artifact*
and does not accept contributions; this is an independent audit record, not a PR.

| # | Paper claim (line) | Machine-checked? | Verdict |
|---|---|---|---|
| 1 | Theorem 1.1: bounded `T` on ℓ², only closed invariant subspaces `{0}`, `ℓ²` (`paper.tex:32`) | `Statement.OnL2`, in `comparator.json` | **PASS** — logically equivalent, no hidden weakening |
| 2 | "The operator … has `‖T‖ ≤ 1`" (`paper.tex:36`) | not in any checked statement | **PASS\*** — proved inside (`Minimal/Limit.lean:271`) but not lifted into the statement; citing it is not backed by the comparator |
| 3 | ISP is false as usually posed (`paper.tex:29` prose, §7 block) | `not_ISP` | **PASS** — quantifying over all separable ∞-dim complex Hilbert spaces; ℓ² is an instance |
| 4 | `HilbertSpaceForm` — **no such claim in the paper** (`grep` = 0) | `hilbert_space_form`, in `comparator.json` | **FAIL** (as an audit: checked set ⊋ paper's claim set) |
| 5 | "two external checkers, con-leche and its Rust port con-ron, accepted the export" (`paper.tex:115`) | CI runs **nanoda only**; `con-leche`/`con-ron` appear nowhere else in the repo | **UNDETERMINED** — and stronger: the pinned toolchain `v4.34.1` has no `lake check` command at all, so the claim cannot be rerun on the shipped toolchain |
| 6 | "no sorry, no axioms, only propext / Classical.choice / Quot.sound" (`paper.tex:115`) | `#print axioms` on all three theorems | **PASS** — measured, exact match |
| 7 | "uses Lean 4.34.1 and Mathlib at `d13f23b7`" (`paper.tex:115`) | `lean-toolchain`, `lake-manifest.json` | **PASS** — character-exact |
| 8 | Full comparator re-check (two kernels + `permitted_axioms` gate) | rerun under WSL2, project pins | **PASS** — `Your solution is okay!` (with three caveats, see evidence) |

`PASS\*` = the fact is true inside the development, but it is not a statement the kernel
was asked to check. Strengthening `OnL2` to `∃ T, ‖T‖ ≤ 1 ∧ …` would cost one line and
move it into the checked set; not doing so is a choice, not an error.

## 30-second demo (no build, no Lean install)

```bash
git clone --depth 1 https://github.com/anthropics/formal-math
cd formal-math/isp-hilbert-spaces

# 1. The checked set is not the paper's claim set: one checked theorem is not in the paper
grep -c "HilbertSpaceForm\|hilbert_space_form" paper.tex      # -> 0
jq -r '.theorem_names[]' comparator.json                      # -> 3 names, one of them the above

# 2. The paper names two external kernels; the repo names one
grep -rn "con-leche\|con-ron" --include=*.tex --include=*.lean . | wc -l   # -> 1 (paper.tex:115)
grep -c "nanoda" ../.github/scripts/comparator-check.sh                    # -> the only kernel wired in CI

# 3. Those two kernels cannot even run on the pinned toolchain
cat lean-toolchain                                            # -> leanprover/lean4:v4.34.1
lake check --help                                             # -> error: unknown command 'check'
```

Three commands, three findings, under a minute — and none of them needs to read 3,640
lines of proof, or compile anything. That is the point: **the audit layer is reading
statements and types, not writing tactics.**

## Layout

```
cases/<project>/README.md       verdict matrix for one project
cases/<project>/statement-map.md  paper claim -> Lean statement, line by line
cases/<project>/findings.md     what the gap is, ordered by severity
cases/<project>/evidence.md     commands and real output, including failures
scripts/probe.sh                print the toolchain fingerprint of a checkout
scripts/run-comparator.sh       one-shot comparator rerun (WSL2/Linux), with the stack fix
scripts/PrintAxioms.lean        the three-theorem axiom check
reports/                        dated run reports: what was run, how long, what broke
```

Case documents are written in Chinese; the README and all commands are language-neutral.

## Rule of the house

A claim goes in the `PASS` column only if this repository contains the command that
reproduces it and the output that command produced. Everything else is `UNDETERMINED`,
and saying so is the deliverable.

## License

MIT. Audit text and scripts are original; quoted Lean and LaTeX belong to their authors
and are used for identification and criticism only.
