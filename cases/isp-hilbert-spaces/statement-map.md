# 陈述对照表 — `isp-hilbert-spaces@6bb031d`

论文原文 → Lean 陈述 → 判定。全部行号为本地实测（`grep -n`），非转述。

判定口径：

- **等价** — 可在不改变数学内容的前提下互译，量化域、假设集、结论强度均一致
- **弱于 / 强于** — 量化域或结论强度不同
- **超出** — 该陈述在论文中不存在
- **未被捕获** — 论文有这句话，但没有任何被检查的陈述与它对应

---

## 1. Theorem 1.1

| | |
|---|---|
| 论文 | *There is a bounded operator $T$ on $\ell^2$ whose only closed invariant subspaces are $\{0\}$ and $\ell^2$.*（`paper.tex:32-34`） |
| Lean | `def OnL2 : Prop := ∃ T : L2 →L[ℂ] L2, ∀ M : Submodule ℂ L2, IsClosed (M : Set L2) → (∀ x ∈ M, T x ∈ M) → M = ⊥ ∨ M = ⊤`（`Statement.lean:21`） |
| 检查点 | `Solution.onL2`（`Solution.lean:18`）＝ `IspMinimal.exists_no_invariant_subspace`（`Minimal/Main.lean:30`） |
| 判定 | **等价** |

理由：`L2 := ↥(lp (fun _ : ℕ => ℂ) 2)`（`Statement.lean:17`）就是 ℓ²(ℕ,ℂ)；有界性由
`→L[ℂ]`（连续线性映射）携带；`⊥`/`⊤` 恒闭，故「只有这两个」与全称形式同一命题。
无隐含弱化假设。实测 `example : Statement.L2 = IspMinimal.ℓ2 := rfl` 通过——两者是**同一个类型**，
不是「等价但不同」。

---

## 2. 散文：`‖T‖ ≤ 1`

| | |
|---|---|
| 论文 | *The operator is constructed in Section 4 and has $\|T\| \le 1$*（`paper.tex:36`，紧跟 Theorem 1.1 的说明段） |
| Lean 陈述 | **无**。`OnL2` 不含该合取项 |
| Lean 证明内部 | 有：`Minimal/Limit.lean:271` 的 `∃ T, ‖T‖ ≤ 1 ∧ …`，`norm_le` 字段在 `:342` |
| 判定 | **未被捕获**（事实为真，但不进检查集） |

要点：论文的**编号定理本身不含**这个条件（`paper.tex:32-34` 只有「存在有界算子」），
所以 Lean 陈述没有弱化定理。这是「散文里的一句附加性质」：证明里证了，
`DEVIATIONS.md` F1 也记了（*with `‖T‖ ≤ 1`*），但没有升格成被 comparator 检查的陈述。

代价：若有人引用「存在范数 ≤ 1 的 ℓ² 反例」，形式化检查不为这句话背书——尽管它在证明里是真的。
升格成本：`OnL2` 加一个合取项，一行；按 F1 应仍通过。

---

## 3. ISP 的通常表述

| | |
|---|---|
| 论文 | *… whether every bounded linear operator on a separable infinite-dimensional complex Hilbert space has a closed invariant subspace other than {0} and the whole space*（`paper.tex:29` 散文）；§7 展示块 `theorem not_ISP : ¬ ISP`（`paper.tex:125`） |
| Lean | `def ISP : Prop := ∀ (H : Type) [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] [TopologicalSpace.SeparableSpace H], ¬ FiniteDimensional ℂ H → ∀ T : H →L[ℂ] H, ∃ M : Submodule ℂ H, IsClosed (M : Set H) ∧ M ≠ ⊥ ∧ M ≠ ⊤ ∧ ∀ x ∈ M, T x ∈ M`（`Statement.lean:27`） |
| 检查点 | `Solution.not_ISP`（`Solution.lean:22`） |
| 判定 | **等价**（属推论层，非编号定理） |

理由：四项假设 = 可分 + 无限维 + 复 + 完备内积；结论 = 非平凡 + 闭 + 不变，逐项对应。
论文只把 Theorem 1.1 编号，`¬ ISP` 放在「形式化」一节展示——作者自己没把它当主定理。

证明路径是「最小充分路径」：`ISP` 全称量化，取 `H = ℓ²` 即得反例，只需自证两件事，
仓库都做了（`ℓ2_separable` @ `Main.lean:45`，`ℓ2_not_finiteDimensional` @ `:59`），
**没有**借道「所有可分无限维复 Hilbert 空间同构于 ℓ²」的酉等价。这是加分项：
少证一个同构，少一处风险。

副作用：这两条引理不在论文里。若它们错，`¬ ISP` 错而 Theorem 1.1 仍对。
`DEVIATIONS.md` 不登记这类「为推论新引入的辅助定理」。

---

## 4. `HilbertSpaceForm`

| | |
|---|---|
| 论文 | **不存在**。`grep -c "HilbertSpaceForm\|hilbert_space_form" paper.tex` → `0` |
| Lean | `def HilbertSpaceForm : Prop := ∃ (H : Type) …, SeparableSpace H ∧ ¬ FiniteDimensional ℂ H ∧ ∃ T, ∀ M, IsClosed (M : Set H) → … → M = ⊥ ∨ M = ⊤`（`Statement.lean:32`） |
| 检查点 | `Solution.hilbert_space_form`（`Solution.lean:32`）＝ `IspMinimal.theorem`（`Minimal/Main.lean:70`） |
| 判定 | **超出论文** |

理由：它是 Theorem 1.1 的存在形式重述，取 `H = ℓ²` 即得，信息量更少（一步构造，
`Main.lean:70` 的证明就是 `⟨ℓ2, …, exists_no_invariant_subspace⟩`）。检查它不增加风险，
也不带来额外保证。但它**在 `comparator.json` 的 `theorem_names` 里**（第 3 条），
于是被检查的集合比论文主张的集合大一条。

这条不是错误，是**口径问题**：「comparator 通过 3 条」≠「论文 3 条定理通过」。

---

## 5. §7 的两个外部检查器

| | |
|---|---|
| 论文 | *Besides Lean's own kernel, two external checkers of Lean kernel exports, con-leche and its Rust port con-ron, accepted the export of the main theorems.*（`paper.tex:115`） |
| 仓库 | `comparator.json` 只有 `"enable_nanoda": true`；`README.md:25` 说 *a second, independently written kernel, nanoda*；`comparator-check.sh` 拉 `robsimmons/nanoda_lib`（被项目 pin 改为 `ammkrn/nanoda_lib@0da9f98`） |
| 判定 | **UNDETERMINED** |

三层事实：

1. `con-leche`、`con-ron` 在全仓库（六个项目、CI、脚本、配置）**仅出现一次**——就是这句论文。
2. 二者是 Lean **4.35.0**（2026-10-12 发布）起随发行版提供的内核，入口是 `lake check --paranoid`。
3. 项目 `lean-toolchain` = `leanprover/lean4:v4.34.1`；实测该版本 `lake` 无 `check` 子命令。

所以不是「CI 少跑一个」，是**在 pin 的工具链上这句话没有执行路径**。作者是否另行用 4.35
或 Kernel Arena 跑过，仓库内无任何记录，第三方无法判定 → `UNDETERMINED`，fail closed。

---

## 6. 三公理

| | |
|---|---|
| 论文 | *It contains no sorry, declares no axioms, and its theorems depend on no axioms other than propext, Classical.choice and Quot.sound.*（`paper.tex:115`） |
| 实测 | `#print axioms` 三条定理均 `[propext, Classical.choice, Quot.sound]`；`Minimal/` 无 `axiom` 声明；`grep sorry` 仅命中 `Challenge.lean:16/19/22`（comparator 设计要求） |
| 判定 | **PASS** |

措辞准确：论文说的是 *development*（即 `Minimal/`），不是「全仓无 sorry」。
`comparator.json` 的 `permitted_axioms` 恰为这三条，且 `comparator-check.sh` 用 `jq` 强制校验，
超出即 `die`——这条门禁可以放心引用。

---

## 7. 版本 pin

| | |
|---|---|
| 论文 | *uses Lean 4.34.1 and Mathlib at commit `d13f23b7`*（`paper.tex:115`） |
| 实测 | `lean-toolchain` = `leanprover/lean4:v4.34.1`；`lake-manifest.json` mathlib `rev` = `d13f23b723b8a846827a245b89c10fc7d3f11612` |
| 判定 | **PASS** |

八项里唯一完全无歧义的一条：前 8 位逐字符相同。

---

## 8. 完整 comparator 重跑

| | |
|---|---|
| 主张 | CI 通过 = 双内核 + 三公理强制 |
| 实测 | WSL2 内 `bash .github/scripts/comparator-check.sh` → `nanoda kernel accepts the solution` / `Lean default kernel accepts the solution` / `Your solution is okay!` / `PASS comparator.json` / `COMPARATOR_EXIT=0` |
| 判定 | **PASS**，但必须连带三条限定 |

三条限定：

1. `ulimit -s 262144` —— 默认 8 MB 栈会在处理 376 MB 导出时打穿（`dmesg` 证实 comparator 自己 segfault）。
2. landrun 是**降级**运行：`811cfff` 要求 Landlock ABI v9，本机内核只有 v7，
   靠 comparator 的 `--best-effort` 才跑起来（`landlock_restrict_self` 返回 0，strace 证实）。
3. 用的是**项目自带 pin**（comparator `d03acab`、nanoda `ammkrn@0da9f98`），
   与注册表默认（`5756749` / `robsimmons@68d5ca9`）不同。第三方按默认 pins 复跑，
   结论可能不同且无法归因。

---

## 附：同一条定理的四个名字

| 名字 | 位置 | 角色 |
|---|---|---|
| `IspMinimal.exists_no_invariant_subspace` | `Minimal/Main.lean:30` | 真正的证明；论文定理标题点的就是它（`paper.tex:32`，转义写作 `exists\_no\_invariant\_subspace`） |
| `Statement.OnL2` | `Statement.lean:21` | 被比较的**命题**（`def`，非 `theorem`） |
| `Solution.onL2` | `Solution.lean:18` | comparator 实际检查的**声明名**（`theorem_names[0]`） |
| `theorem onL2 : ∃ T : L2 →L[ℂ] L2, …` | `paper.tex:119`（§7 展示块） | **仓库里不存在的写法**：真实代码是 `def OnL2 : Prop` + `theorem onL2 : OnL2` 两步 |

一条命题、四个名字、一处非逐字展示。不熟悉仓库的审计者第一步就会走错门——
这不是作者的错，但它是可复现审计的一处摩擦，值得在 §7 补一句「展示为示意」。
