# 陈述对照表 — `eth@6bb031d`

PDF 无 `paper.tex`，行号用两种定位：**页码**（`paper.pdf` 实际页）与 **pdftotext 行号**
（`pdftotext paper.pdf -` 的稳定输出行号，可复现）。

---

## 1. Theorem 1（Main Theorem）— 完整

| | |
|---|---|
| 论文 | *There is a deterministic algorithm that, given a k-CNF with m clauses in which n variables occur, computes the number of satisfying assignments of these n variables in time `2^{O(min{k²n log log n/√log n, km/√log m})}`, where the `O(·)` hides an absolute constant.*（p.1） |
| Lean | `def MainTheorem : Prop := ∃ (M : TM2ComputableAux Bool Bool) (C : ℕ), (∀ i, Finite (M.tm.Γ i)) ∧ ∀ (k n : ℕ) (φ : CNF n), 1 ≤ k → IsKCNF k φ → 2 ≤ φ.length → 4 ≤ n → AllOccur φ → CountsWithin M k φ (timeMin C k φ.length n)`（`MainResults.lean:177`） |
| 判定 | **PASS**（到编码与机器模型为止） |

逐项对齐：

| 论文 | Lean | 关系 |
|---|---|---|
| deterministic algorithm | `TM2ComputableAux Bool Bool`（Mathlib 多栈图灵机） | 机器模型替换，见下 |
| given a k-CNF with m clauses | `IsKCNF k φ := (∀ C ∈ φ, C.length ≤ k) ∧ φ.Nodup`，`m = φ.length` | 一致；Lean 的 clause 可为空列表或重复文字，论文是集合 |
| in which n variables occur | `AllOccur φ := ∀ i : Fin n, ∃ C ∈ φ, ∃ l ∈ C, l.1 = i` | 一致（x₀…x_{n−1} 即论文 x₁…xₙ） |
| computes the number of satisfying assignments | `CountsWithin` 要求输出 `binary n (numSat φ)`（n+1 位，低位在前） | 一致 |
| `2^{O(min{…})}` | `timeMin C k m n = ⌊2^{C·min{expM, expN}}⌋₊` | 一致：`O(·)` 展开为「存在常数 C」 |
| （无范围） | `1 ≤ k`，`2 ≤ φ.length`，`4 ≤ n` | **显式化**，见 F5 |
| （无编码） | 输入 `1ᵏ 0 1ⁿ 0` + 每子句 k 槽 × `⌊log₂(2n)⌋+1` bits | 论文未规定编码，见 F1 |

机器模型：`Turing.FinTM2` 是有限栈图灵机，时间是步数。论文的「algorithm」通常是 word RAM。
`MainResults.lean:36-48` 给出了论证（RAM 模拟该机器每步常数操作；多项式改写公式），
**但这个论证不在 Lean 里**——见 `paper.pdf` 附录 E 原文。

---

## 2. Theorem 2 — 只到判定形式

| | |
|---|---|
| 论文 | *For every δ > 0 there is a deterministic algorithm that **computes the number of satisfying assignments** of a 3-CNF on n variables, with any number of clauses, in time `O(2^{δn})`.*（§2, p.3） |
| Lean | 六个 `threeSat` 定理（`Given.threeSat_through_eStar` 等），全部是**判定形式**：机器判定可满足性，只输出 1 bit |
| 判定 | **FAIL**（陈述强度弱于论文） |

`proof/PaperIndex.lean:333-338` 原文（作者自述，逐字）：

> In Lean: this is the decision form: the paper's Theorem 2 counts the satisfying assignments, and
> this statement says only that for every δ > 0 a machine decides satisfiability within c·2^{δn} steps,
> **which is weaker: it follows from the printed theorem, and Lean does not derive the printed theorem
> from it.** No Lean statement states the printed, counting sentence on its own; it is the case k = 3
> of the first half of Corollary 6.

含义：

- 论文 Theorem 2 ⟹ Lean 的 decision 形式（counting 为正 ⟺ 可满足），这个方向成立；
- 反方向 Lean **没有**证明，所以 Lean 的定理不能替代论文的 Theorem 2；
- counting 形式在 Lean 里存在，但藏在 `Corollary 6` 的 k = 3 特例中
  （`FromPrinted.SplitCount.countingCorollary`），不叫 Theorem 2。

反直觉之处：**更强的 Theorem 1 是完整 counting 形式，较弱的 Theorem 2 反而只有 decision**。
因为 Theorem 1 的路线（附录 A–D）被完整形式化，而 §2/§6 的简化路线只形式化到够否证 ETH 为止。

---

## 3. Definition 6（ETH）— 等价，有论文自己的论证

| | |
|---|---|
| 论文 | *Let s_k be the infimum of all δ ≥ 0 such that some deterministic algorithm decides k-SAT on n variables in time `O(2^{δn})` … The Exponential Time Hypothesis (ETH) is the statement that `s_k > 0` for all k ≥ 3.*（§7；pdftotext 1730–1735） |
| 论文紧接着 | *A k-CNF is also a (k+1)-CNF, so `s_k ≤ s_{k+1}`. Hence `s∞ = lim s_k`, and **ETH is the same as `s₃ > 0`**.*（1736–1737） |
| Lean | `def ETH : Prop := 0 < s 3`（`MainResults.lean:117`）；`s k := ⨅ (δ : ℝ≥0) (_ : InTime k δ), (δ : ℝ≥0∞)`（`:107`） |
| 判定 | **PASS** |

三点一致：论文正文给出等价论证 → Lean 注释（`MainResults.lean:109-116`）复述同一论证 →
`ETH := 0 < s 3` 是「只取 k = 3」的形式。因为 `s_k ≤ s_{k+1}`，`s₃ > 0` 即可推出所有 `k ≥ 3`。

这是全案最强的一条 PASS：**等价性不是审计者推断的，是论文自己写的**。

---

## 4. `ETHIsFalse` — 真，但终点在 TM 版

| | |
|---|---|
| Lean | `def ETHIsFalse : Prop := ¬ ETH`（`:122`）；`Solution.lean:27` 给出证明项 `(Wrap.countingBoundImpliesFailureOfETH (…)).2.2.1` |
| 论文 | 附录 E：*ETHIsFalse holds if and only if for every δ > 0 some machine decides 3-SAT within `c·2^{δn}` steps, the decision version of Theorem 2.* |
| 判定 | **PASS**（条件：接受附录 E 声明的两步） |

严格说，Lean 证明的是「Mathlib 机器版 `s₃ = 0`」；论文声称的是「算法版 `s₃ = 0`」。
两者之间隔两步，下一步单列。

---

## 5. 附录 E 声明的两步（形式化边界）

`paper.pdf` 附录 E 原文（pdftotext 4031–4035）：

> ETHIsFalse holds if and only if for every δ > 0 some machine decides 3-SAT within c · 2^{δn} steps,
> the decision version of Theorem 2. **Two steps from the Lean statements to the printed ones are not
> part of the Lean proof: writing the formula as this word, in time polynomial in n and its length, and
> simulating Mathlib's machine on a word RAM, with a bounded number of operations for each step.**

| 步骤 | 内容 | 在 Lean 里？ |
|---|---|---|
| (a) 编码 | 把公式写成输入词 `1ᵏ0 1ⁿ0 …`，时间多项式于 n 与公式长度 | **否** |
| (b) 模拟 | 在 word RAM 上模拟 Mathlib 机器，每步有界操作数 | **否** |
| (c) 多项式界 | 「该多项式 ≤ Main Theorem 的界」——`n ≤ km`、`m ≤ (2n+1)^k` 等 | **是**（`NamesInOrder.polynomialIsBelowTheBound` 等） |

作者补了一句：*The hypotheses are a promise: nothing is said about inputs that do not meet them.*

**判定：UNDETERMINED（形式化边界）** — 不是说错，是说「Lean 保证的范围到 TM 版为止」。
这一步是任何「TM 步数 ↔ RAM 时间」形式化都会遇到的，作者选择声明而不是形式化，成本判断合理；
但引用「Lean 证否了 ETH」时，必须知道形式化终点在哪。

---

## 6. 证明路线 — 作者自认未机械化

`paper.pdf` 附录 E（pdftotext 4052 附近）：

> **AI models, not a mechanical check, compared the Lean proof with the printed one**; because of these
> differences the strictest of them count it as a different proof of the same statement, along the
> printed route.

以及：*in Step 5, Lean's own analysis of Appendix C's procedure replaces Calabro's cited results [Cal09],
with thresholds we take to be Calabro's, **not checked against the dissertation***。

| 项 | 状态 |
|---|---|
| 「Lean 证明 = 论文证明的同一路线」 | AI 判定，非机械检查（作者声明） |
| Step 5 的阈值 | 按 Calabro 取，未对过原文（作者声明） |
| 交替运行两台机器的代价 | Lean 里是常数次幂，论文是常数因子（附录 E） |
| 附录 B 片的 padding | 写约 `2^{cλ}` 个 1 再单步完成全部工作（Lean 的模型允许） |

这四项都在附录 E 里写明了，属于**已声明的方法论差异**，不是隐藏缺陷。

---

## 附：`MainResults.lean` 的 21 个定义

陈述层共 21 个 `def`/`abbrev`（`MainResults.lean`），无 `theorem`：

```
Lit / CNF / IsKCNF / slot                      公式与子句
Satisfiable / encClauses / DecidesKSat / InTime / s / ETH / ETHIsFalse
AllOccur / numSat / binary / encInput / lg / expM / expN / timeMin / CountsWithin / MainTheorem
```

`MainResults.lean` 只 `import Mathlib`，所以「读了这 182 行就知道两条定理的全部含义」——
这句话成立，前提是接受 Mathlib 的 `Turing.FinTM2` 与 `TM2OutputsInTime` 的语义。
