/-
Print the axiom footprint of the three checked theorems, without trusting any prose.

This is the minimal form of the check the upstream project describes as
`lake env lean scripts/PrintAxioms.lean`. Run it from the project root, after `lake build`:

    lake env lean ../../scripts/PrintAxioms.lean

or, if `lake env` gives an empty LEAN_PATH (Lake 5 on Windows does), set LEAN_PATH
by hand and call `lean` directly.

Expected: each line names exactly [propext, Classical.choice, Quot.sound] — the
`permitted_axioms` of comparator.json. Anything else (sorryAx, Lean.ofReduceBool,
a local axiom) is a finding.
-/

import Solution

#print axioms Solution.onL2
#print axioms Solution.not_ISP
#print axioms Solution.hilbert_space_form
