# Case 2 — `eth`

| | |
|---|---|
| 审计对象 | [`anthropics/formal-math`](https://github.com/anthropics/formal-math) → `eth/` |
| 版本 | `6bb031d`（2026-12-05 浅克隆） |
| 论文 | *A 2^o(n) Time Algorithm for 3-SAT*（`paper.pdf`, 49 页，2026-10-26） |
| 规模 | 根目录 14 文件；`MainResults.lean` 182 行；`proof/` **1047 文件 / 151,657 行** |
| 索引 | `proof/PaperIndex.lean` 2,848 行，**493 个 alias**，覆盖 **28 个编号章节** |
| 工具链 | Lean `v4.33.1` + Mathlib `v4.33.1`；**无项目级 pin**（走注册表默认） |
| 本轮范围 | **仅静态对照**。构建 / 三公理 / comparator 未跑，见文末 |

## 先纠正一个前提

一般说法是「`eth` 是最小的项目，适合入门」。**这句话只对根目录的 14 个文件成立。**
`proof/` 下是 1047 个 Lean 文件、151,657 行——它是六个项目里体量最大的之一。

但它仍然是**最好的第二个案例**，理由不是小，而是三件事：

1. `MainResults.lean` 只有 182 行，全是 `def`，无一条 `theorem`，`import Mathlib` 一行——陈述层可以完整读完。
2. `proof/PaperIndex.lean` 把论文**每个编号陈述**（Theorem 1/2、Definition 1–7、Lemma 1–13、Theorem A–D、Corollary 5–11）与 Lean 对应物一一对上，共 493 条。
3. 论文**附录 E** 主动印出 Lean 陈述并声明它和印刷版本的差异。

也就是说：`isp` 的对照要靠审计者自己建，`eth` 的对照作者已经建好了——审计者要做的是**核对这份自述是否成立**。

## 判定矩阵

| # | 论文主张（出处） | Lean 对应 | 判定 |
|---|---|---|---|
| 1 | **Theorem 1 (Main Theorem)**：deterministic algorithm，给定 k-CNF（m 子句、n 个变量都出现），算出满足赋值数，时间 `2^{O(min{k²n loglog n/√log n, km/√log m})}`（`paper.pdf` p.1） | `MainResults.MainTheorem`：`∃ M C, ∀ k n φ, 1≤k → IsKCNF → 2≤φ.length → 4≤n → AllOccur → CountsWithin M k φ (timeMin C k len n)`（`MainResults.lean:177`） | **PASS**（到编码与机器模型为止，见 F1） |
| 2 | **Theorem 2**：∀δ>0，**算出** 3-CNF 满足赋值数，时间 `O(2^{δn})`（§2, p.3） | 6 个 `threeSat` 定理**全部只证判定形式**（decides satisfiability），counting 形式仅见于 Corollary 6 的 k=3 | **FAIL**（陈述强度：Lean 弱于论文，作者自述） |
| 3 | **Definition 6**：`ETH := s_k > 0 for all k ≥ 3`，并注明 "ETH is the same as s₃ > 0"（§7） | `ETH := 0 < s 3`（`MainResults.lean:117`） | **PASS** — 等价性由论文自己论证（见 F6） |
| 4 | ETH 假 / `s₃ = 0` | `ETHIsFalse := ¬ ETH`（`:122`） | **PASS**，但形式化终点在 TM 版（见 F1） |
| 5 | 附录 E：*"Two steps from the Lean statements to the printed ones are not part of the Lean proof"* | 无（作者主动声明） | **UNDETERMINED**（形式化边界） |
| 6 | 附录 E：*"AI models, not a mechanical check, compared the Lean proof with the printed one"* | 无 | **UNDETERMINED**（证明路线的对照未机械化） |
| 7 | 附录 E：Step 5 阈值 *"taken to be Calabro's, not checked against the dissertation"* | 无 | **记录**（唯一自认未核的数学输入） |
| 8 | 无 `sorry` / 三公理 / comparator 通过 / 版本 pin | 本轮未跑 | **—** *(UNVERIFIED，见文末)* |

## 三条硬结论

1. **`eth` 的形式化终点比论文主张早两步，而这两步被作者写在附录里。**
   论文否证的是「算法版 ETH」（`s_k` 定义在"deterministic algorithm"上）；Lean 证明的是
   「Mathlib 多栈图灵机版 ETH 为假」。连接两者需要的两步——把公式编码成输入词、在 word RAM 上
   模拟该机器——**`paper.pdf` 附录 E 明说不在 Lean 里**。这不是隐瞒，是声明；但它是**形式化覆盖
   的真实边界**，而且恰好落在论文最强的主张（ETH 被否证）上。

2. **Theorem 2 在 Lean 里只剩判定形式，比论文弱，且方向反直觉。**
   论文 §2 的 Theorem 2 是 counting（算个数），Lean 的六个 `threeSat` 定理都是 decision（判有无）。
   `PaperIndex.lean:337` 原文：*"which is weaker: it follows from the printed theorem, and Lean does
   not derive the printed theorem from it"*。而**更强的** Theorem 1 反而是完整 counting 形式。
   原因不难猜：Theorem 1 走附录 A–D 的路线被完整形式化，§2/§6 的简化路线只形式化到够用于否证 ETH
   的程度。不影响结论（ETH 是判定性假设），但「论文第 2 条定理在 Lean 里更弱」这件事必须写明。

3. **这个项目的可审计性显著高于 `isp`。**
   493 条 alias、28 个编号章节、论文附录 E 印出 Lean 陈述并声明差异——审计者的工作从「自己建对照表」
   变成「核对作者的自述」。这不是小事：它把审计从**发现**降级为**验证**，也让「漏记」变得可判定。
   `isp` 只有散文式的 R1–R7/F1–F5，覆盖边界只能靠审计者推断。

## 与 Case 1 的类型学对比

| | `isp-hilbert-spaces` | `eth` |
|---|---|---|
| 检查集 vs 主张集 | 检查集**多**一条论文没有的陈述 | 检查集**少**一种陈述强度（counting → decision） |
| 主缺口类型 | 检查器声称不一致（con-leche / nanoda） | 形式化边界（两步在 Lean 外） |
| 陈述文件 | 1.8 KB，3 个 `def` | 182 行，21 个 `def`/`abbrev` |
| 论文文本 | 有 `paper.tex`，可逐字符 grep | 只有 `paper.pdf`，只能读 |
| 偏差记录 | `DEVIATIONS.md` 散文（R1–R7 / F1–F5） | `PaperIndex.lean` 493 条 alias + 论文附录 E |
| 项目 pin | 私改 comparator 与 nanoda | 无，走注册表默认 |
| 证明体量 | 3,640 行 | 151,657 行 |

→ 初步类型：**「检查集偏差」**（Case 1）与 **「形式化边界」**（Case 2）是两类不同的缺口，
前者能被对照文件发现，后者只能靠读论文的自我声明。

## 本轮没做什么（说清楚）

构建、`#print axioms`、comparator 重放**全部未跑**。原因：`eth` pin 在 Lean `v4.33.1`，
Mathlib 也是另一个 commit，与 Case 1 的 `v4.34.1` 缓存不通用，需要重新 `cache get`（约 7 GB）
再构建（README 自述约 8 分钟 / 24 vCPU / 峰值 7 GB）。

所以本案例的判定只到**「陈述对齐」层**，不含「内核确实检查了」。
按本仓的规矩，这一层不能进 PASS 列的「已验证」——见 README 的 *Rule of the house*。

## 文档

- [`statement-map.md`](statement-map.md) — Theorem 1 / Theorem 2 / Definition 6 / 附录 E 逐条对照
- [`findings.md`](findings.md) — 7 条发现，含形式化边界与三条自认未核项
- [`evidence.md`](evidence.md) — 全部命令与真实输出（含 PDF 提取方法）
