# Case 1 — `isp-hilbert-spaces`

| | |
|---|---|
| 审计对象 | [`anthropics/formal-math`](https://github.com/anthropics/formal-math) → `isp-hilbert-spaces/` |
| 版本 | `6bb031d`（2026-12-05 浅克隆，与上游 HEAD 一致） |
| 论文 | *A counterexample to the invariant subspace problem on ℓ²*（`paper.tex`, 22 KB） |
| 规模 | `Statement.lean` 1.8 KB / `Minimal/` 11 文件 3,640 行 / `DEVIATIONS.md` 11.7 KB |
| 审计日期 | 2026-12-05 |
| 上游性质 | research artifact，明示 *not accepting contributions*；本目录是独立审计记录，不是 PR |

## 为什么选这个项目

六个 Palomar 项目里，它是唯一一个**由作者自己点明「人工环节在哪」**的：

> Lean checks the proofs, but no machine checks that `Statement.lean` says what the paper
> says; the file is short so that a reader can check this. — `README.md:15`

`Statement.lean` 只有 1.8 KB，三个 `def … : Prop`。这意味着审计的第一步（读陈述）成本极低，
而第一步恰恰是内核管不到的地方。

## 判定矩阵

| # | 论文主张（出处） | 被检查的陈述 | 判定 |
|---|---|---|---|
| 1 | Thm 1.1：ℓ² 上存在有界算子，闭不变子空间只有 `{0}` 与 `ℓ²`（`paper.tex:32-34`） | `Statement.OnL2`（`Statement.lean:21`）→ `Solution.onL2`（`Solution.lean:18`） | **PASS** 逻辑等价 |
| 2 | 散文：*The operator … has `‖T‖ ≤ 1`*（`paper.tex:36`） | 无。证明内部有（`Minimal/Limit.lean:271`，`norm_le` @ `:342`），但不在 `comparator.json` 的任何 `theorem_names` 里 | **PASS\*** 事实为真，但不被检查 |
| 3 | ISP 的通常表述（`paper.tex:29` 散文）；§7 展示 `theorem not_ISP`（`paper.tex:125`） | `Statement.ISP`（`Statement.lean:27`）→ `Solution.not_ISP`（`Solution.lean:22`） | **PASS** 量化域逐项对应 |
| 4 | **论文中不存在**（`grep` = 0 次） | `Statement.HilbertSpaceForm`（`Statement.lean:32`）→ `Solution.hilbert_space_form`（`Solution.lean:32`） | **FAIL**（审计口径：检查集 ⊋ 主张集） |
| 5 | §7：*two external checkers, con-leche and its Rust port con-ron, accepted the export*（`paper.tex:115`） | CI 只跑 `nanoda`；`con-leche`/`con-ron` 全仓仅此一处 | **UNDETERMINED** |
| 6 | §7：无 `sorry`、无 `axiom`、三公理（`paper.tex:115`） | `#print axioms` × 3 条定理 | **PASS** 实测一致 |
| 7 | §7：Lean 4.34.1 + Mathlib `d13f23b7`（`paper.tex:115`） | `lean-toolchain` / `lake-manifest.json` | **PASS** 逐字符一致 |
| 8 | 完整 comparator（双内核 + `permitted_axioms` 硬门禁） | WSL2 重跑，项目自带 pin | **PASS**（附三条限定，见 `evidence.md`） |

`PASS\*`（**修饰符，非第四态**）：开发内部证了，但没进被检查的陈述。这不是错误——论文定理 1.1 本身就不含该条件
（`paper.tex:32-34` 只有「存在有界算子」）——而是「陈述可以免费加强却选择不加强」。

## 三条硬结论

1. **Theorem 1.1 的忠实性站得住。** 唯一差异是「只有 `{0}` 与 `ℓ²`」写成
   `∀ M, IsClosed M → T '' M ⊆ M → M = ⊥ ∨ M = ⊤`，逻辑等价，无隐藏假设、无量化域收紧。

2. **「comparator 通过」不等于「论文被检查」。** 检查 3 条，论文的编号定理只有 1 条，
   `hilbert_space_form` 在论文里出现 0 次。外部人看到绿标无法反推被检查的是什么，
   必须自己打开 `comparator.json`——这正是这类项目最该被外部看的地方。

3. **论文 §7 的「两个外部检查器」无法用仓库复现，而且在 pin 的工具链上根本不成立。**
   不只是「CI 少跑了一个」：`con-leche` / `con-ron` 是 Lean 4.35.0 起随发行版提供的内核，
   项目 pin 在 `v4.34.1`，该版本的 `lake` **没有 `check` 子命令**（实测
   `error: unknown command 'check'`）。在任何 Lean 版本上第三方都跑不出这句话。
   这是全案唯一一条 `UNDETERMINED`，也是唯一一条需要作者信息才能归档的。

## 成本

| 环节 | 耗时 | 备注 |
|---|---|---|
| 静态对照（陈述 / 检查集 / DEVIATIONS） | ~40 分钟 | 不用编译，`grep` + 读类型签名 |
| 源码构建（Windows，无 cache） | 3 h 08 m | 8941 目标，四轮重试收敛（随机文件锁） |
| comparator 重跑（WSL2，有 cache） | ~3 分钟构建 + ~12 分钟工具链 | 需 `ulimit -s 262144`，否则 139 |

静态部分占了全部发现的 80%，编译只是为了确认「证明本身真的过」。

## 文档

- [`statement-map.md`](statement-map.md) — 8 行逐条对照，含判定理由与出处行号
- [`findings.md`](findings.md) — 5 条发现，按严重度排序；含对上游 `DEVIATIONS.md` 的覆盖边界分析
- [`evidence.md`](evidence.md) — 全部命令与真实输出，含 4 次失败与 139 崩溃的排障链
