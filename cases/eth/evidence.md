# 证据 — `eth@6bb031d`

本文件的原则同 Case 1：**每条结论下面必须有一条命令和它真实的输出。**
本案例只做静态对照，所以全部证据都是文本命令，没有构建。

时限：2026-12-05，GMT+8。

---

## 0. 环境

| | |
|---|---|
| 同一台机器 | Windows 11 / 32 核 / 47.6 GB；WSL2 Ubuntu 22.04.5 |
| Lean | `v4.33.1`（项目 pin，与 Case 1 的 v4.34.1 不同） |
| Mathlib | `v4.33.1` 对应 commit（`lake-manifest.json` 第一个 `rev`） |
| PDF 提取 | `pdftotext`（poppler / MiKTeX 版），`pypdf 6.16.2` 备用 |

`paper.pdf` 是 49 页、880 KB 的二进制 PDF。**本仓的 Read 工具无法解析它**（返回
`Cannot display content of binary file`），所以全部论文引用都走 `pdftotext` 文本层。
这本身是一条方法学记录：**当论文只有 PDF 时，审计的第一步是确认文本层可提取**——
扫描件或公式图形化的 PDF 会让静态对照直接失效。

---

## 1. 身份与配置

```bash
$ cd eth && cat lean-toolchain
leanprover/lean4:v4.33.1

$ ls ../.github/pins/
isp-hilbert-spaces.env
lattices.env
# → 没有 eth.env，所以 eth 用注册表默认的 comparator / nanoda

$ jq -r '.theorem_names[]' comparator.json
MainResults.ethIsFalse
MainResults.mainTheorem

$ jq -r '.permitted_axioms | join(", ")' comparator.json
propext, Quot.sound, Classical.choice
```

规模：

```bash
$ find proof -name "*.lean" | wc -l
1047
$ cat $(find proof -name "*.lean") | wc -l
151657
$ wc -l MainResults.lean
182 MainResults.lean

$ grep -c "^alias PaperIndex" proof/PaperIndex.lean
493
$ grep -c "^/-! ## " proof/PaperIndex.lean
28
$ grep -cE "^(def|abbrev|noncomputable def) " MainResults.lean
21
```

---

## 2. Theorem 1 原文

```bash
$ pdftotext -f 1 -l 8 paper.pdf - | head -60
...
Theorem 1 (Main Theorem). There is a deterministic algorithm that, given a k-CNF with m
clauses in which n variables occur, computes the number of satisfying assignments of these n
variables in time
2^{O(min{k²n log log n/√log n, km/√log m})},
where the O(·) hides an absolute constant.
```

对应 `MainResults.lean:177` 的 `MainTheorem`，见 `statement-map.md` §1 的逐项对齐表。

---

## 3. Theorem 2 原文（counting）与 Lean 的 decision 形式

```bash
$ pdftotext -f 3 -l 6 paper.pdf - | grep -A 3 "Theorem 2"
Theorem 2 (Simplified version of Theorem 1). For every δ > 0 there is a deterministic
algorithm that computes the number of satisfying assignments of a 3-CNF on n variables, with
any number of clauses, in time O(2^{δn}).
```

Lean 侧（作者自述，逐字）：

```bash
$ sed -n '333,338p' proof/PaperIndex.lean
/-- **Theorem 2** (for every δ > 0 a deterministic algorithm counts the satisfying assignments of a
3-CNF on n variables, with any number of clauses, in time O(2^{δn}); the statement here is its
decision form). In Lean: this is the decision form: the paper's Theorem 2 counts the satisfying
assignments, and this statement says only that for every δ > 0 a machine decides satisfiability
within c·2^{δn} steps, which is weaker: it follows from the printed theorem, and Lean does not
derive the printed theorem from it. ...
```

---

## 4. Definition 6（ETH）与等价性

```bash
$ pdftotext paper.pdf - | sed -n '1730,1738p'
Definition 6 (sk , s∞ and ETH [IP01, p. 368]; SETH [CIP09, p. 77]). For an integer k ≥ 1,
a k-CNF is a finite set of clauses with at most k literals each, and k-SAT is the problem of
deciding whether a given k-CNF is satisfiable. Let sk be the infimum of all δ ≥ 0 such that some
deterministic algorithm decides k-SAT on n variables in time O(2δn ), and let s∞ = supk≥3 sk .
The Exponential Time Hypothesis (ETH) is the statement that sk > 0 for all k ≥ 3. ...
Trying all assignments gives sk ≤ 1, so s∞ ≤ 1. A k-CNF is also a (k + 1)-CNF, so sk ≤ sk+1 .
Hence s∞ = limk→∞ sk , and ETH is the same as s3 > 0.
```

Lean：

```lean
-- MainResults.lean:107
noncomputable def s (k : ℕ) : ℝ≥0∞ := ⨅ (δ : ℝ≥0) (_ : InTime k δ), (δ : ℝ≥0∞)
-- MainResults.lean:117
def ETH : Prop := 0 < s 3
-- MainResults.lean:122
def ETHIsFalse : Prop := ¬ ETH
```

> 行号为 `pdftotext paper.pdf -` 的**全文输出行号**（不是 PDF 页码），可用上面的
> `sed -n` 原样复现。

---

## 5. 附录 E：形式化边界

```bash
$ pdftotext paper.pdf - | sed -n '4027,4044p'
... in Lean a clause is a list of literals and a formula a list of clauses in which no clause
occurs twice: a clause may be empty or repeat a literal, and the same literals in another order
count as another clause. ETH is the statement s3 > 0 for s3 defined with Mathlib's machine;
for the s3 of Definition 6, ETH as defined there is equivalent to s3 > 0 by the remark after it.
ETHIsFalse holds if and only if for every δ > 0 some machine decides 3-SAT within c · 2δn
steps, the decision version of Theorem 2. Two steps from the Lean statements to the printed
ones are not part of the Lean proof: writing the formula as this word, in time polynomial in n
and its length, and simulating Mathlib's machine on a word RAM, with a bounded number of
operations for each step. That this polynomial is below the bound of the Main Theorem is
proved in Lean: n ≤ km, as every variable occurs, m ≤ (2n + 1)k , as no clause is repeated,
and every polynomial in the length of the input is at most 2^{C′ min{km/√log m, k²n log log n/√log n}}
for a C ′ that depends only on the polynomial. The hypotheses are a promise: nothing is said about
inputs that do not meet them.
```

以及同一附录后段：

```bash
$ pdftotext paper.pdf - | grep -n "AI models, not a mechanical check"
... AI models, not a mechanical check, compared the Lean proof with the printed one; because of
these differences the strictest of them count it as a different proof of the same statement, along
the printed route.

$ pdftotext paper.pdf - | grep -n "not checked against the dissertation"
... with thresholds we take to be Calabro's, not checked against the dissertation
```

---

## 6. 索引机制：alias 由 Lean 保证存在

```bash
$ grep -n "^alias PaperIndex.mainTheorem " proof/PaperIndex.lean
257:alias PaperIndex.mainTheorem := MainResults.mainTheorem

$ grep -c "^alias PaperIndex" proof/PaperIndex.lean
493
```

`alias A := B` 要求 A 的类型与 B 一致、且 B 存在——所以「索引指向的对应物存在」
是 Lean 检查的，不是文档承诺。这是 `PaperIndex` 比 `DEVIATIONS.md` 更硬的地方。

---

## 7. 本轮未跑

```bash
# 以下均未执行：
# lake exe cache get      # 约 7 GB，v4.33.1 的 mathlib 与 Case 1 不通用
# lake build              # README 自述 8 分钟 / 24 vCPU / 峰值 7 GB
# lake env lean scripts/PrintAxioms.lean
# bash ../.github/scripts/comparator-check.sh
```

因此本案例的证据链停在**文本层**：论文 PDF 的原文、Lean 声明的源码、作者自述的索引。
「内核确实检查过」这一层没有本轮证据，按本仓规矩不进 PASS。
