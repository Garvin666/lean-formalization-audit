# 发现清单 — `eth@6bb031d`

## 头条：这个项目的形式化策略是「在更弱的模型里证更强的陈述」

这不是一句评价，是理解全部差异的钥匙。

论文说「算法」，Lean 说「Mathlib 多栈图灵机（`Turing.FinTM2`）的步数」。图灵机比 word RAM 慢，
所以：

```
s₃^TM  ≥  s₃^RAM        （同一个 δ 下，TM 需要更多步）
Lean 证明:  s₃^TM = 0
⟹          s₃^RAM = 0   （因为 s₃^RAM ≤ s₃^TM = 0，且 s ≥ 0）
```

**方向是对的，而且是加强**：在更弱的机器上都能做到，在更强的机器上自然也能。
代价是「翻译」——从 TM 结论回到论文的「算法」表述，需要两步标准论证（编码 + 模拟），
这两步**不在 Lean 里**（作者在附录 E 明说）。

这与「Lean 把定理证弱了」是相反的两件事。下面 S2 才是真的弱化。

---

## S1｜形式化边界：两步在 Lean 之外（UNDETERMINED，已声明）

**原文**（`paper.pdf` 附录 E，pdftotext 4031–4035）：

> Two steps from the Lean statements to the printed ones are not part of the Lean proof: writing the
> formula as this word, in time polynomial in n and its length, and simulating Mathlib's machine on a
> word RAM, with a bounded number of operations for each step.

| 步骤 | 状态 |
|---|---|
| (a) 公式 → 输入词，多项式时间 | 未形式化 |
| (b) word RAM 模拟 Mathlib 机器 | 未形式化 |
| (c) 「该多项式低于 Main Theorem 的界」 | **已形式化**（`NamesInOrder.polynomialIsBelowTheBound`、`variablesAreFew`、`codeIsShort`） |

**为什么重要.** 作者把能形式化的部分（(c)）做了，把「模型间翻译」（(a)(b)）留在 Lean 外并写进附录。
这是标准的成本权衡，不是疏漏。但引用时必须知道：**「Lean 证否了 ETH」这个句子的形式化终点，
停在「Mathlib 机器版 ETH」**，而从那里到论文的「算法版 ETH」靠的是两段文字论证。

**严重度.** 中（影响引用口径，不影响正确性）。

---

## S2｜Theorem 2 只剩判定形式——这是真的弱化（FAIL）

**原文**（`proof/PaperIndex.lean:333-338`，作者自述）：

> In Lean: this is the decision form: the paper's Theorem 2 counts the satisfying assignments, and this
> statement says only that for every δ > 0 a machine decides satisfiability within c·2^{δn} steps,
> **which is weaker: it follows from the printed theorem, and Lean does not derive the printed theorem
> from it.**

| | 论文 Theorem 2（§2, p.3） | Lean 的 6 个 `threeSat` 定理 |
|---|---|---|
| 输出 | **满足赋值个数** | 1 bit（可满足 / 不可满足） |
| 时间 | `O(2^{δn})` | `c·2^{δn}` 步 |
| 方向 | 强 | 弱，且反方向未证 |

**反直觉之处**：更强的 Theorem 1 是完整 counting（`CountsWithin` 输出 `numSat`），
较弱的 Theorem 2 反而只有 decision。原因是 Lean 完整形式化了附录 A–D 的路线（服务 Theorem 1），
§2/§6 的简化路线只做到「够否证 ETH」。

**影响.** 不影响 ETH 否证——ETH 是判定性假设，decision 形式足够。但若有人引用
「Lean 验证了论文 §2 的计数算法」，这句话不成立。

**严重度.** 中高（唯一的真弱化；但作者已写明，非隐瞒）。

---

## S3｜可审计性：493 条 alias + 论文附录 E（正面，但改写审计工作量）

**事实.**

| 指标 | `eth` | `isp`（Case 1） |
|---|---|---|
| 逐条索引 | `proof/PaperIndex.lean`，2,848 行，**493 个 alias** | 无 |
| 覆盖的编号章节 | **28**（Theorem 1/2、Def 1–7、Lemma 1–13、Thm A–D、Cor 5–11） | 无 |
| 论文侧的自述 | 附录 E 印出 Lean 陈述 + 差异清单 | `DEVIATIONS.md`（R1–R7 / F1–F5），不管 §7 |
| 索引机制 | `alias`：Lean 检查每个对应物**确实存在**（类型即原声明的类型） | — |

`alias PaperIndex.mainTheorem := MainResults.mainTheorem` 这种写法有一个硬性质：
**alias 的类型必须与右侧一致，所以「索引指向的东西存在」由 Lean 自己保证**，
不是一份可能过期的文档。这是索引设计里最值得学的一点。

**代价与收益.** 审计工作从「自己建对照表」变成「核对作者的自述」。这既降低了门槛，
也把风险转移了：**如果自述本身不全，审计者反而容易漏**。所以本仓的做法是——
凡作者自述的差异，都回原文核一遍（S1/S2/S4 的引文都是这么来的）。

---

## S4｜Step 5 的阈值「按 Calabro 取，未对原文」（作者自认未核）

**原文**（附录 E）：

> in Step 5, Lean's own analysis of Appendix C's procedure replaces Calabro's cited results [Cal09],
> **with thresholds we take to be Calabro's, not checked against the dissertation**

**为什么重要.** 这是全案唯一一处「作者承认某个数学输入没有对过原始文献」。
它不影响 Lean 内部正确性（Lean 证的是「以这些阈值为前提的定理」），但影响「Lean 结论 =
论文结论」这一层：如果 Calabro 的实际阈值与此不同，Lean 证的就是一条略有差异的定理。

**严重度.** 中（可外部核实：查 Calabro 博士论文即可；本仓未做）。

---

## S5｜`m ≥ 2`、`n ≥ 4` 是 promise，不是定理的一部分

**原文**（附录 E）：*The hypotheses are a promise: nothing is said about inputs that do not meet them.*

论文 Theorem 1 不写范围，「leaves them to its `O(·)`」；Lean 显式写 `2 ≤ φ.length`、`4 ≤ n`。

**为什么加.** `m = 1` 时 `√(log m) = 0`，`km/√(log m)` 无定义；`n = 2` 时 `log log n = 0`，
界退化成 1 步。所以这两个范围是「让表达式有意义」的最小值，不是额外的数学假设。

**判定.** 无实质影响（`O(·)` 本来只在渐近意义成立）。但严格说，Lean 覆盖的输入集比论文小两个边界点。

---

## 附 A｜无项目级 pin（正面，与 Case 1 相反）

| | `isp` | `eth` |
|---|---|---|
| 项目 pin 文件 | `.github/pins/isp-hilbert-spaces.env` | **无** |
| comparator | `d03acab`（非默认） | 注册表默认 |
| nanoda | `ammkrn/nanoda_lib@0da9f98`（非默认） | `robsimmons/nanoda_lib@68d5ca9`（默认） |

`eth` 的复现完全按注册表口径，第三方不需要额外声明。这一点上 `eth` 的可复现性优于 `isp`。

---

## 附 B｜本轮未验证（按规矩不进 PASS）

构建、`#print axioms`、comparator 重放**均未跑**。原因：`eth` pin 在 Lean `v4.33.1`，
与 Case 1 的 `v4.34.1` 缓存不通用，需要重新 `cache get`（约 7 GB）+ 构建（README 自述
8 分钟 / 24 vCPU / 峰值 7 GB）。

因此本案例所有 PASS 都只到**「陈述对齐」层**，不含「内核确实检查了」。
这一层的证据是文本（论文 PDF、`MainResults.lean`、`PaperIndex.lean`），不是运行输出。

要补齐，需要跑：

```bash
cd eth
lake exe cache get && lake build
lake env lean scripts/PrintAxioms.lean     # 期望两条 [propext, Classical.choice, Quot.sound]
bash ../.github/scripts/comparator-check.sh  # 期望 PASS，注册表默认 pins
```

---

## 附 C｜两案例的类型学对照（初版）

| 缺口类型 | 定义 | Case 1（isp） | Case 2（eth） |
|---|---|---|---|
| **检查集偏差** | 被检查的陈述集合 ≠ 论文主张的集合 | 多一条 `hilbert_space_form`（论文 0 次） | 少一种强度（counting → decision） |
| **形式化边界** | 论文主张的某部分落在形式化之外 | §7 自称 con-leche/con-ron 检查，仓库无法复现 | 两步（编码 + RAM 模拟）不在 Lean 里 |
| **工具声称** | 论文说的检查器 ≠ 仓库实际跑的 | con-leche/con-ron vs nanoda | 一致（都是 nanoda） |
| **已声明 vs 未声明** | 缺口是否被作者写出 | DEVIATIONS 覆盖不到 §7 | 附录 E 主动写明 |

→ `eth` 的两条主要缺口**都被作者提前写出来了**；`isp` 的一条没有（§7 与 CI）。
这不是道德判断，是**可审计性设计**的差异：附录 E + PaperIndex 这种「把差异写在论文里」的做法，
让审计从「发现」降级为「核对」——对作者是自证清白，对审计者是省力，对读者是可信度。
