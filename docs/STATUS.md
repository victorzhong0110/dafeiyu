# 当前状态

## 下一步 · 阶段②玩法验证

**按 [0007](decisions/0007-gameplay-and-reuse.md) 和 [T-002 开发计划](tasks/T-002-gameplay-validation.md) 接手。** 先复验 E-001，再按「停止生成 → 清洗反例 → 自主求助」的顺序做同场对照。新增通用功能先查[开源复用清单](REUSE.md)，可接入就复用。首个实验只需同一间机房和两种信息来源。

| 工作 | 当前进度 | 接手动作 |
| --- | --- | --- |
| 内核与修复 | [PR #3](https://github.com/victorzhong0110/dafeiyu/pull/3) 提供完整实验内核，[PR #4](https://github.com/victorzhong0110/dafeiyu/pull/4) 补齐引导与整备反馈 | 用 [修复版实验说明](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/README.md) 复验 A/B/C、D/E 与主线。机器结果和作者手感分开登记 |
| 下一批实验 | 计划已排入 T-002，尚未实现 | 先核对复用范围和基线。按 [0005 第 7 项](decisions/0005-growth-death-and-playtest.md) 在作者看过 M1/M2 并确认 M3 后实施。阶段③及正式采纳另议 |

## T-001 内核交付原计划

下面保留内核任务的交付范围。分支交付进度以上表和各 PR 交接为准，后续玩法与复用要求以 0007 为准。

| 项目 | 当前值 |
| --- | --- |
| 投资阶段 | ② 产品定义与预制作 |
| 当前授权 | 由 **Astra** 在 `experiments/E-001/` 按彻底解耦架构一次性交付完整核心内核（实体弹丸 + 四维词条状态机 + CoT + RSI + 0005/0006 存档），见 [T-001](tasks/T-001-astra-core-kernel.md) |
| 后续阶段 | ③ 代表性片段验证 → ④ 量产与发行。每次转换由作者裁决 |
| 在岗 | 作者；制作人兼主设（日常入口）；Astra（Godot 内核开发） |
| 生效决定 | [0001](decisions/0001-collaboration.md) · [0002](decisions/0002-repository-layout.md) · [0003](decisions/0003-stage2-core-loop-and-factions.md) · [0004](decisions/0004-seamless-arpg-and-home-base.md) · [0005](decisions/0005-growth-death-and-playtest.md) · [0006](decisions/0006-boss-retry-and-world-progress.md) |
| 设计状态 | [一页产品定义](PRODUCT.md)与[玩法核心与世界公理](../01_玩法核心与世界公理.md)已锁定双轨成长与无缝 ARPG 架构；[梗与小巧思灵感库](IDEA_BACKLOG.md)已建立；[正式采纳索引](../game/README.md)初始为空 |
| 灰盒参照 | `5554df64a7655b1833a52196a1e7a7592cfcbb2e` 的 `dafeiyu/`（Grok Build 历史参照，只读保全） |
| 在办任务／交接 | [T-001 · Astra 完整解耦内核（E-001）](tasks/T-001-astra-core-kernel.md) — 负责人：Astra，状态：待办（从 M1 脚手架升级为完整内核一次交付） |
| 下一次作者决定 | 验收 `experiments/E-001/` 完整核心内核的实机手感（实体子弹、CoT 半暂停、RSI 重分配及 M1 路线），之后进入四章机制接入或阶段③ |

制作人维护当前进度。历史理由记入决定，分支、已验证提交与复现方式记入任务卡。
