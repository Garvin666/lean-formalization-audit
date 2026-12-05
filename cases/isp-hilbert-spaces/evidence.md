# 证据 — `isp-hilbert-spaces@6bb031d`

本文件的原则：**每条结论下面必须有一条命令，和这条命令真实吐出的东西。**
没跑过的写「未跑」，跑失败的照样贴。

时限：2026-12-05，GMT+8。对象 commit `6bb031d`。

---

## 0. 环境指纹

| | |
|---|---|
| Windows | Lean 4.34.1（`elan` 4.5.0，`ELAN_HOME=D:/LeanTools/elan`），Lake `5.0.0-src+5045d00` |
| WSL2 | Ubuntu 22.04.5，内核 `6.18.58.1`，32 核 / 47.6 GB |
| WSL 工具 | comparator `d03acab`、lean4export `076e8e5`、nanoda_bin `0da9f98`(v0.4.32)、landrun `811cfff` |
| Mathlib | `d13f23b723b8a846827a245b89c10fc7d3f11612`（与 `paper.tex:115` 一致） |

```bash
$ cat lean-toolchain
leanprover/lean4:v4.34.1

$ jq -r '.packages[] | select(.name=="mathlib") | .rev' lake-manifest.json
d13f23b723b8a846827a245b89c10fc7d3f11612
```

---

## 1. 静态对照（不编译，40 分钟出全部主要发现）

```bash
# 检查集 vs 论文陈述集
$ jq -r '.theorem_names[]' comparator.json
Solution.onL2
Solution.not_ISP
Solution.hilbert_space_form

$ grep -c "HilbertSpaceForm\|hilbert_space_form" paper.tex
0

# 两个外部检查器在哪
$ grep -rn "con-leche\|con-ron" --include=*.tex --include=*.lean --include=*.sh --include=*.yml .
./paper.tex:115:... two external checkers of Lean kernel exports, con-leche and its Rust port con-ron, ...

# CI 实际拉几个内核
$ grep -n "NANODA_REPO\|checkout_at" ../.github/scripts/comparator-check.sh | head -4
31:NANODA_REPO="${NANODA_REPO:-https://github.com/robsimmons/nanoda_lib.git}"
86:checkout_at https://github.com/leanprover/comparator.git "$TOOLS_DIR/comparator" "$COMPARATOR_COMMIT"
103:checkout_at "$NANODA_REPO" "$TOOLS_DIR/nanoda" "$NANODA_COMMIT"
# → 外部内核只有一个：nanoda

# sorry / axiom
$ grep -rn "sorry" --include=*.lean . | grep -v "^./.lake"
./Challenge.lean:16:  sorry
./Challenge.lean:19:  sorry
./Challenge.lean:22:  sorry
$ grep -rnE "^\s*axiom\s" --include=*.lean Minimal/
(空)
```

`Challenge.lean` 的三处 `sorry` 是 comparator 的设计要求（挑战文件只留声明），
不是开发里有 `sorry`。论文用 *development* 一词指 `Minimal/`，措辞准确。

---

## 2. 声称的两个检查器在 pin 的工具链上不存在

```bash
$ cat lean-toolchain
leanprover/lean4:v4.34.1

$ lake check --help
error: unknown command 'check'

$ lake --help | grep -i "check"
  check-build           check if any default build targets are configured
  check-test            check if there is a properly configured test driver
  check-lint            check if there is a properly configured lint driver
```

`con-leche` / `con-ron` 是 Lean 4.35.0 起随发行版提供的内核，入口 `lake check --paranoid`。
`v4.34.1` 的 Lake 里没有这个子命令——**不是 CI 少跑一步，是这句话在 pin 的工具链上没有执行路径。**

---

## 3. 公理检查（Windows，源码构建后）

```bash
$ lean scripts/PrintAxioms.lean
'Solution.onL2' depends on axioms: [propext, Classical.choice, Quot.sound]
'Solution.not_ISP' depends on axioms: [propext, Classical.choice, Quot.sound]
'Solution.hilbert_space_form' depends on axioms: [propext, Classical.choice, Quot.sound]
```

与 `comparator.json` 的 `permitted_axioms` **完全相等**：无 `sorryAx`、无 `Lean.ofReduceBool`、
无自定义 `axiom`。

坑：本机 `lake env` 给出**空 `LEAN_PATH`**（Lake 5 的 Windows 路径问题），必须手工拼
`LEAN_PATH`（项目 `.lake/build/lib/lean` + 9 个依赖包 + 工具链 `lib`，分号分隔）后直接调
`lean.exe`，否则报 `unknown module prefix 'Solution'`。

---

## 4. 类型同一（不是「等价」，是同一个类型）

```lean
import Solution
import Minimal.Limit
example : Statement.L2 = IspMinimal.ℓ2 := rfl
example (x : Statement.L2) : IspMinimal.ℓ2 := x
example (x : IspMinimal.ℓ2) : Statement.L2 := x
```

三条全部通过。`L2 := ↥(lp …)`，而 `lp` 已返回 `Type`，`↥` 对它是恒等映射——
`Statement` 与 `Minimal` 之间**没有类型断层**。

---

## 5. 构建（Windows 源码构建，3 h 08 m）

```bash
$ lake build
...
Build completed successfully (8941 jobs).
```

| attempt | 结束时间 | 结果 | 失败数 |
|---|---|---|---|
| 1（首轮） | 12:10 → 失败 | EXIT=1 | 44（停在 6976/8944） |
| 1（重试循环内） | 12:25 复查 | 进行中 | 17 |
| 2 | 13:20:36 | EXIT=1 | 32 |
| 3 | 14:42:11 | EXIT=1 | 22 |
| 4 | 15:18:54 | **EXIT=0** | 0 |

四轮合计 93 次失败，**跨轮零重复**（`uniq -d` 为空），错误码全是 5（打开被拒）；
被点名的 `.olean` 事后均存在且可读 → 判定为**随机瞬时文件锁**（杀毒实时扫描特征），
不是依赖链或磁盘问题。6 次重试策略必然收敛，实测 4 次收敛。

`Mathlib` 缓存：WSL 侧 `lake exe cache get` 正常（8908 olean / 7.2 G，`lake build` 3 分钟）；
Windows 侧 cache 失效（Lake 5 路径 bug，`unknown module prefix`），故走了 3 小时源码构建。

---

## 6. comparator 重跑（WSL2）

```bash
$ ulimit -s 262144 && bash .github/scripts/comparator-check.sh
...
Running nanoda kernel on solution
nanoda kernel accepts the solution
Running Lean default kernel on solution.
Lean default kernel accepts the solution
Your solution is okay!
PASS comparator.json
All 1 comparator configuration(s) accepted.
COMPARATOR_EXIT=0
```

**PASS 必须连带三条限定：**

1. **`ulimit -s 262144`** 必须加。默认 8 MB 栈下，comparator 处理 376 MB 导出时
   Lean 的递归 RC 回收打穿栈 → 段错误。`dmesg` 原文：
   `comparator[6412]: segfault at 0 ip ... sp 000077dbbfffb020 error 4`
   ——崩的是 comparator 自己，不是 nanoda。
2. **landrun 是降级运行**。`811cfff` 要求 Landlock ABI **v9**，本机内核只有 v7；
   靠 comparator 自带的 `--best-effort` 降级才跑起来（strace 证实 `landlock_restrict_self` 返回 0）。
   沙箱是**降级生效，非满配**。
3. **用的是项目自带 pin**：comparator `d03acab`、nanoda `ammkrn/nanoda_lib@0da9f98`，
   与脚本默认（`5756749` / `robsimmons@68d5ca9`）不同。

---

## 7. 139 崩溃的排除链（可复用）

复跑时连续三次 `exit status 139`，与首次 PASS 矛盾。排除顺序：

| 步骤 | 操作 | 结果 |
|---|---|---|
| 1 | `/bin/true` 顶替 nanoda | **PASS** → 假内核秒退不触发回收，隔离出问题不在 comparator 前置步骤 |
| 2 | nanoda 单跑 376 MB 导出 | `exit 0` → nanoda 本身没问题 |
| 3 | nanoda 在 landrun 内跑 | `exit 0` → 沙箱不是原因 |
| 4 | Go 探针读临时文件 | `SPY_SIZE=394516172`，尾部完整 → 导出文件没截断 |
| 5 | `dmesg` | `comparator[...]: segfault` → **是 comparator 自己崩** |
| 6 | `ulimit -s 262144` 后连跑两次 | `COMPARATOR_EXIT=0` / `PASS` → 根因确认：**栈不够** |

机制：comparator 把 376 MB 导出读成 String 并解析成深层表达式树，Lean 的 RC 回收是递归的；
nanoda 运行数十秒，comparator 在 `wait` 期间回收 → 深递归打穿默认 8 MB 栈。

---

## 8. 成本

| 项 | 数值 |
|---|---|
| 静态对照 | ~40 分钟（全部主要发现的 80%） |
| Windows 源码构建 | 3 h 08 m（8941 目标，四轮重试） |
| WSL 侧 cache + 构建 | ~3 分钟 |
| WSL 侧 comparator（四工具编译 + 验收） | ~12 分钟 |
| 磁盘 | `isp-hilbert-spaces/.lake` ≈ 15 G；elan ≈ 3.0 G |

静态对照与编译的性价比差距是 8 倍以上——这是本仓把重点放在「读陈述」而不是「跑构建」的原因。
