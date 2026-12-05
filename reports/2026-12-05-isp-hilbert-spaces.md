# 2026-12-05 — 首轮运行报告：`isp-hilbert-spaces`

一天内从零到「静态对照 + 编译 + 双内核重放」全部跑通，并记录每一处失败。
本报告是运行日志，判定结论见 [`../cases/isp-hilbert-spaces/`](../cases/isp-hilbert-spaces/)。

**对象**：`anthropics/formal-math@6bb031d` → `isp-hilbert-spaces/`
**机器**：Windows 11 / 32 核 / 47.6 GB，WSL2 Ubuntu 22.04.5（内核 6.18.58.1）

---

## 时间线

| 时刻 | 事件 | 结果 |
|---|---|---|
| 11:20–11:35 | 静态对照：读 `paper.tex` / `Statement.lean` / `comparator.json` / `DEVIATIONS.md` | 8 行对照表 + 发现 A/B/C/D/E，**不用编译** |
| 12:10 | 开始源码构建（`lake build`，无 cache） | — |
| 12:25 | 第 1 轮复查 | 17 个新失败，与首轮 44 个**零重叠** |
| 13:20 | 第 2 轮结束 | EXIT=1，32 个新失败，仍零重叠 |
| 14:42 | 第 3 轮结束 | EXIT=1，22 个新失败，仍零重叠；已到 99.8% |
| 15:18:54 | 第 4 轮 | **`Build completed successfully (8941 jobs)`**，总墙钟 3 h 08 m |
| 15:20 | 类型同一 + 公理检查 | `Statement.L2 = IspMinimal.ℓ2 := rfl` 通过；三定理公理恰为三条 |
| 16:11 | WSL2 首次 comparator | **`PASS` / `COMPARATOR_EXIT=0`** |
| 16:13 | WSL 重启后复跑 | **连续三次 `exit 139`**，与 16:11 矛盾 |
| 16:30 | 排除链（6 步） | `dmesg` 定位为 comparator 自己 segfault |
| 16:39 | `ulimit -s 262144` 后连跑两次 | **两次 PASS**，根因确认 |
| 16:41 | 收尾复核 | 撤回一条过强判断（见下） |

---

## 什么坏了，为什么

### 1. 随机文件锁（93 次失败，零重复）

四轮构建合计 93 个目标失败，错误码全是 5（`failed to open *.olean`）或 13（写 `.ilean`
时 permission denied），**跨轮零重复**（`sort | uniq -d` 为空），被点名的文件事后
均存在且可读。判定：杀毒实时扫描造成的瞬时文件锁。重试必然收敛，实测 4 次收敛。

### 2. comparator 的 139（最有价值的一次故障）

同一份代码，16:11 PASS，16:13 起连续三次 `exit 139`。排除链：

```
/bin/true 顶替 nanoda → PASS           （假内核秒退，不触发回收 → 问题不在前置步骤）
nanoda 单跑 376 MB 导出 → exit 0        （nanoda 无辜）
nanoda 在 landrun 内 → exit 0           （沙箱无辜）
Go 探针读临时文件 → 尾部完整             （导出文件没截断）
dmesg → comparator[...]: segfault       （是 comparator 自己崩）
ulimit -s 262144 → PASS ×2              （根因：默认 8 MB 栈不够）
```

机制：comparator 把 376 MB 导出读成 String 并解析成深层表达式树，Lean 的 RC 回收是递归的；
nanoda 运行数十秒，comparator 在 `wait` 期间回收 → 深递归打穿默认 8 MB 栈。

**这条故障的价值**：它证明「一次 PASS」不足以支撑结论。同一天、同一台机器、同一份代码，
第一次 PASS、第二次崩——如果不是复跑，这个 8 MB 栈的依赖会一直藏着，被下一个人当成
「环境问题」放弃。

### 3. landrun 的 ABI 错位

`811cfff` 要求 Landlock ABI **v9**，本机内核只有 **v7**。能跑是靠 comparator 自带的
`--best-effort` 降级（`strace` 证实 `landlock_restrict_self` 返回 0）。**沙箱是降级生效，
非满配**——说「通过 sandboxed comparator」时必须带这句。

### 4. 一条过强判断，当天撤回

11:35 的初版结论里有一条：「`‖T‖ ≤ 1` 只在证明内部，未进陈述，属 DEVIATIONS 漏记」。
16:41 回到 `paper.tex:32-34` 核字后撤回：

- Theorem 1.1 的**正式陈述**只有「存在有界算子」，**不含** `‖T‖ ≤ 1`；该条件在紧邻正文
  `paper.tex:36` 描述构造性质。
- `Statement.OnL2` 与定理正文逐字对齐，无弱化。
- `DEVIATIONS.md` **F1** 已记录 Lean 里 `with ‖T‖ ≤ 1`。

结论降级为 INFO（「证了但没进检查集」），不是缺陷。**教训**：涉及「论文某句话」的判断
必须回到 `theorem` 环境核原文，不能凭散文印象。

---

## 数字

| 项 | 值 |
|---|---|
| 静态对照 → 全部主要发现 | ~40 分钟 |
| Windows 源码构建 | 3 h 08 m（8941 目标，4 轮） |
| WSL cache + 构建 | ~3 分钟 |
| WSL comparator（四工具编译 + 验收） | ~12 分钟 |
| `.lake` 磁盘占用 | ≈ 15 GB |
| 构建失败 / 无重复 | 93 / 93 |

静态 40 分钟拿到全部主要发现，编译 3 小时只确认了「证明真的过」。
**审计的杠杆在读陈述，不在跑构建。**

---

## 未决

| # | 事项 | 需要什么 |
|---|---|---|
| 1 | `paper.tex:115` 所称 con-leche / con-ron 的检查记录 | 作者的 CI 日志或导出产物；本机任何复跑都无法替代 |
| 2 | `‖T‖ ≤ 1` 是否值得升格进 `OnL2` | 属改陈述，上游 *not accepting contributions*；只作记录 |
| 3 | 其余五个 Palomar 项目的同款对照 | 下一个案例（`eth` 最小，14 文件） |
