# lean-formalization-audit

> The paper says X. The kernel checks Y. Those are not the same sentence.

An audit protocol for Lean 4 formalizations of research mathematics: map every paper
claim to the Lean statement that is actually machine-checked, and record the gap
between them.

Three-state verdict, plus two modifiers — because "the build is green" is not
"the paper was checked":

```
PASS           a paper claim is matched by a checked statement, and the check reproduces here
FAIL           a paper claim is contradicted by the checked statement, or by a rerun
UNDETERMINED   a paper claim cannot be reproduced with the artifact as shipped

PASS*          a fact that holds inside the development, but no checked statement asserts it —
               the comparator was never asked. A PASS with a caveat, never a clean PASS.
UNVERIFIED     this pass did not attempt the check. No verdict is recorded, the row stays open.
               (UNDETERMINED is different: we tried, and the artifact cannot do it.)
```

Those two are **modifiers, not a fourth and fifth state**. `PASS*` qualifies a PASS;
`UNVERIFIED` replaces a verdict with "not attempted", so the row is neither green nor red.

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

`PASS\*` (modifier) = the fact is true inside the development, but it is not a statement the
kernel was asked to check. Strengthening `OnL2` to `∃ T, ‖T‖ ≤ 1 ∧ …` would cost one line and
move it into the checked set; not doing so is a choice, not an error.

## Case 2 — `eth`

Same commit, same read-only rule. This one is 151,657 lines of proof behind a 182-line statement
file, an index of 493 `alias` entries, and an appendix in the paper that prints the Lean statements
and lists how they differ.

| # | Paper claim | Machine-checked? | Verdict |
|---|---|---|---|
| 1 | Theorem 1 (Main Theorem): one machine counts the satisfying assignments of a k-CNF in `2^{O(min{k²n loglog n/√log n, km/√log m})}` | `MainResults.MainTheorem` | **PASS** — modulo input coding and Turing-machine model |
| 2 | Theorem 2: for every δ > 0, **counts** #SAT of a 3-CNF in `O(2^{δn})` | six `threeSat` theorems, **decision form only** | **FAIL** — strictly weaker, and the author says so (`PaperIndex.lean:337`) |
| 3 | Definition 6: ETH = `s_k > 0` for all k ≥ 3, "the same as `s₃ > 0`" | `ETH := 0 < s 3` | **PASS** — the paper itself proves the equivalence |
| 4 | ETH is false | `ETHIsFalse` | **PASS**, with the boundary below |
| 5 | "Two steps … are not part of the Lean proof" (Appendix E) | — | **UNDETERMINED** — declared formalization boundary |
| 6 | "AI models, not a mechanical check, compared the Lean proof with the printed one" | — | **UNDETERMINED** — the route comparison is unmechanized |
| 7 | No sorry / three axioms / comparator | not run this pass | **—** *(UNVERIFIED)* |

The project formalizes **stronger** statements in a **weaker** machine model: Turing-machine
steps, not word-RAM time. Since `s₃^TM ≥ s₃^RAM`, proving `s₃^TM = 0` gives `s₃^RAM = 0`. The gap
is the translation, and it is written down: encoding the formula, and simulating the machine on a
word RAM, are *"not part of the Lean proof"*. Only Theorem 2 runs the other way, and it is
genuinely weaker.

## Two cases, two kinds of gap

| Gap type | `isp-hilbert-spaces` | `eth` |
|---|---|---|
| Checked set ≠ claim set | one checked statement the paper never makes | one claim checked only in a weaker form (counting → decision) |
| Formalization boundary | §7 names two external kernels the repo cannot run | two steps (coding, RAM simulation) outside Lean |
| Declared by the author? | not for §7; yes for proof routes | yes, in Appendix E |
| Index of the paper's statements | none; prose `DEVIATIONS.md` | 493 `alias` entries, machine-checked to exist |
| Project pins | comparator and nanoda replaced | none, registry defaults |

The second row is the one worth watching. A formalization always stops somewhere short of the
paper; the auditable question is **whether the stopping point is written down**. `eth` writes it
down — in the paper, next to the statements. `isp` does not, in the one place that matters.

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

A modifier is not a substitute for a verdict: `PASS*` still has to point at the line where
the fact is proved, and `UNVERIFIED` is a debt, not a conclusion.

## Where this comes from

This repository is one slice of a larger research workspace:
[`Garvin666/lean-statement-fidelity`](https://github.com/Garvin666/lean-statement-fidelity).
That workspace holds the programme, the working notes, and `statement-gym` — an exercise in
writing statements, whose reps 10–12 produced a proof of the symmetric exchange theorem
(Brualdi) that Mathlib does not have, and a counterexample showing `[M.RankFinite]` does not
suffice for a maximum-weight base. The audit cases here are the part of that work meant to be
read from outside; the workspace is the part that produced it.

## License

MIT. Audit text and scripts are original; quoted Lean and LaTeX belong to their authors
and are used for identification and criticism only.
