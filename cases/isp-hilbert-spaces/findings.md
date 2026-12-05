# 发现清单 — `isp-hilbert-spaces@6bb031d`

按严重度排序。每条给：事实、为什么重要、能不能被内核发现。

**一句话贯穿全篇**：这个仓库的缝隙不在「证明对不对」（内核管着），而在
**「陈述集 ≠ 主张集」**。下面的六条，没有一条能被 `lake build` 或 comparator 发现。

---

## S1｜检查集比论文陈述集大（结构性，非错误）

**事实.** `comparator.json` 的 `theorem_names` 是 3 条：`Solution.onL2`、`Solution.not_ISP`、
`Solution.hilbert_space_form`。论文中：Theorem 1.1 编号定理 1 条，§7 展示 `not_ISP` 1 条，
`HilbertSpaceForm` **0 次**（`paper.tex` 全文 `grep` 为 0）。

**为什么重要.** 外部人看到「comparator passed」时，无法从论文推出被检查的是什么。
必须自己打开 `comparator.json` 才知道检查集比论文多一条。口径必须是
「3 条声明通过」，不是「论文 3 条定理通过」。

**严重度.** 低（`hilbert_space_form` 是 `OnL2` 的存在形式重述，取 `H = ℓ²` 一步得到，
检查它不增加风险也不增加保证）。**但它是这类项目最需要被外部看的地方**——
「检查集与主张集的差」正是审计的定义域。

**内核能发现吗.** 不能。内核只知道它被要求检查什么。

---

## S2｜论文所称的两个外部检查器无法复现（UNDETERMINED）

**事实.** `paper.tex:115`：*two external checkers of Lean kernel exports, con-leche and its
Rust port con-ron, accepted the export of the main theorems.*

三层证据：

| 层 | 事实 | 出处 |
|---|---|---|
| 仓库 | `con-leche`/`con-ron` 全仓仅出现 1 次（就是这句论文）；CI 只拉 `nanoda` 一个外部内核 | `grep -rn` / `comparator-check.sh:102` |
| 生态 | 二者是 Lean **4.35.0**（2026-10-12）起随发行版提供的内核，入口 `lake check --paranoid` | Lean FRO 发布说明 |
| 本仓 | 项目 pin 在 `v4.34.1`；该版本 `lake` **没有 `check` 子命令**（实测 `error: unknown command 'check'`） | `lean-toolchain` / 本机实测 |

**为什么重要.** 这不是「CI 少跑一个内核」，是**在 pin 的工具链上这句话没有执行路径**。
该项目的全部卖点是「两个独立内核复核 AI 产出的证明」；这句话恰好是唯一不能被第三方复现的一条。
作者是否另行用 4.35 或 Kernel Arena 跑过，仓库内无任何记录。

**判定.** `UNDETERMINED` — fail closed。不是指控，是「缺证据」。
修复成本极低：README 的 *Check the proofs* 加一段 4.35+ 的 `lake check --paranoid` 步骤，
并注明它不在 CI 内。

**内核能发现吗.** 不能。这是文本与产物之间的对照问题。

---

## S3｜项目自带 pin，改掉了验算器的默认版本（可复现性）

**事实.** `.github/pins/isp-hilbert-spaces.env` 由 `read-pins.sh` 自动 source，
覆盖了脚本默认值：

| 项 | 脚本默认（注册表口径） | 本项目实际 |
|---|---|---|
| `COMPARATOR_COMMIT` | `575674928e…` | `d03acab154d…`（注释标 v4.34.0） |
| `NANODA_REPO` | `robsimmons/nanoda_lib` | `ammkrn/nanoda_lib` |
| `NANODA_COMMIT` | `68d5ca9db2…` | `0da9f98fea…`（注释标 0.4.32） |

pin 文件自带理由（*the same as lattices/, which uses the same toolchain*），
脚本注释也明写「A project may have pins of its own」——**合法机制，不是造假**。

**为什么重要.** 「本项目 comparator 通过」这句话，只有连带说明 pin 才有意义。
第三方按注册表默认 pins 复跑，用的是另一份 nanoda 与另一版 comparator；
若结论分歧，无法区分「工具版本差异」还是「证明本身问题」。

**这是全案唯一一条只有真跑 comparator 才能发现的发现**——读 `comparator.json` 读不出来，
因为 pin 在另一个文件里。

**内核能发现吗.** 不能。

---

## S4｜论文 §1 的时态与自己的定理冲突（文本层）

**事实.** 同一页：`paper.tex:29` 写 *On Hilbert space the problem **has remained open***（现在时），
紧接着 `paper.tex:32` 的 Theorem 1.1 给出反例。作为历史叙述应改过去时；照字面读，论文自我否证。

**为什么重要.** 这是纯文本问题，任何内核都发现不了，但它影响读者分辨率：
被否证的只是「复 + 可分 + 无限维」这一支；**实空间、非可分空间均未被触及**。
只读标题的人会以为 ISP 全解决——这是该仓库外部争议（#55、#71 类）的来源之一。

任何引用「ISP 已解决」的说法都必须带这个限定词。

**严重度.** 中（传播风险，不是数学错误）。

---

## S5｜同一条定理四个名字，审计时对不上号

见 [`statement-map.md`](statement-map.md) 附表。一条命题、四个名字（`exists_no_invariant_subspace`
/ `Statement.OnL2` / `Solution.onL2` / §7 展示的非逐字写法），足够让不熟悉仓库的审计者
第一步走错门。

**严重度.** 低（可复现性摩擦）。修法：§7 展示块加一句「示意，非逐字代码」。

---

## INFO｜`‖T‖ ≤ 1` 证了但没进检查集（不是缺陷）

**事实.** 论文散文（`paper.tex:36`）说构造出的算子有 `‖T‖ ≤ 1`；Lean 证明内部确实建立了
（`Minimal/Limit.lean:271` 的 `∃ T, ‖T‖ ≤ 1 ∧ …`，`norm_le` @ `:342`）；但
`Statement.OnL2`（`Statement.lean:21`）不含该合取项，因此 comparator 不检查它。

**为什么不是缺陷.** 论文的**编号定理本身不含这个条件**（`paper.tex:32-34` 只有「存在有界算子」），
所以 Lean 陈述没有弱化定理。这属于「散文里的附加性质」：证明里是真的，记录里也写了
（`DEVIATIONS.md` F1：*with `‖T‖ ≤ 1`*），只是没升格成被检查的陈述。

**唯一后果.** 若有人引用「存在**范数 ≤ 1** 的 ℓ² 反例」，形式化检查不为这句话背书。
升格成本：`OnL2` 加一个合取项，一行，按 F1 应仍通过。

---

## 加分项｜`¬ ISP` 走的是最小充分路径

`ISP` 是全称命题，取 `H = ℓ²` 即得反例。需要且只需要两件事，仓库都自己证了：

- `ℓ2_separable`（`Minimal/Main.lean:45`，25 行，逐行注明所跟踪的 Mathlib 引理）
- `ℓ2_not_finiteDimensional`（`:59`，`lp.single` 正交性 + `Module.Finite.not_linearIndependent_of_infinite`）

**它没有借道「所有可分无限维复 Hilbert 空间同构于 ℓ²」的酉等价。** 那条路要多证一个同构，
风险更高、收益为零。这一点直接给出一个硬结论：

> 「ISP 不只是 ℓ²，凭 ℓ² 反例否证不了 ISP」这个常见质疑，在形式上无效。
> ISP 作为全称命题天然量化到 `H = ℓ²` 这个实例。要救 ISP 只能改量化域
> （非可分空间、或实空间），不能靠「你只做了 ℓ²」。

---

## 对上游 `DEVIATIONS.md` 的覆盖边界

作者把偏差分两类：**Proof routes**（R1–R7）与 **Forms of statements**（F1–F5）。
分类专业，F4 甚至列了「假设被削弱、结论被加强、有些东西没陈述」。但它有三处边界：

| 边界 | 说明 | 本清单对应 |
|---|---|---|
| 「text」指数学正文，不含 §7 的形式化声明本身 | 故 con-leche 冲突、§7 非逐字展示、检查集多一条，全在视野外 | S1 / S2 / S5 |
| 无「为推论新引入的辅助定理」类 | `ℓ2_separable` / `ℓ2_not_finiteDimensional` 不在论文里，若错则 `not_ISP` 错而 Theorem 1.1 仍对 | 加分项的反面 |
| 无「散文性质未进陈述」类 | F1 记录 `‖T‖ ≤ 1` 是「证明内部为真」，不是「已进入检查集」 | INFO |

另记一处量级观察（不下判断）：`Minimal/` 11 文件 3,640 行，覆盖论文 §2–§6（blocks 与估计 (1)、
Lemma 3.1、Lemma 3.2 三部分、构造与 (2)–(4)、Fibers/Splitting/Limit 三步反证）。密度偏高，
与 R7 自述「若干等式只证了所需方向的不等式」一致。**这是「忠实但更薄」的信号，不是错误**——
薄的地方 R7 都点了名，可逐条查。
