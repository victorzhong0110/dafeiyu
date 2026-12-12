# 通用功能复用清单

适用 [0007](decisions/0007-gameplay-and-reuse.md) 与 [T-002](tasks/T-002-gameplay-validation.md)。核对日期 2026-12-12。Godot 4.7.2、GDScript、Compatibility，目标为桌面与 Web。下表固定到审阅的提交，**外部示例和插件尚未并入游戏**。

## 接手先查这里

| 需求 | 首选现成实现 | 本作只补什么 |
| --- | --- | --- |
| 移动、射击、在途弹丸 | E-001 的 [world.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/world/world.gd)、[weapon.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/combat/weapon.gd)、[flight.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/combat/flight.gd) | 在 [field.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/field.gd) 接入续写与停止。只停未发内容，不调用会清掉在途弹丸的 `flight.clear()` |
| 追踪来源、星座指向 | [map_view.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/map_view.gd) 和 Godot 4.7.2 的 [Line2D](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/scene/2d/line_2d.cpp)、[Tween](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/scene/animation/tween.cpp)（[引擎许可](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/LICENSE.txt)） | 沿已有绘制入口显示来源、下一跳、请求方向。直接调用引擎能力，不搬运 C++ 代码 |
| 机房刷怪 | Godot 官方 [Dodge the Creeps 的定时生成回调](https://github.com/godotengine/godot-demo-projects/blob/6ad6167e0577fe3622c18546138f456b107ce93c/2d/dodge_the_creeps/main.gd#L24-L47) | 复用 Path2D 取点与实例化。将生成结果转成当前敌人能接受的参数，固定实验种子，传入波次标识。保留本作命中判定、节点影响和奖励来源。不要移植 HUD、计分、素材与整套物理循环 |
| 清洗样本、选择与预览 | 先沿用 [home_base.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/world/home_base.gd) 与 [kernel_panels.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/ui/kernel_panels.gd)。需要拖放时复用 [Godot 官方拖放脚本](https://github.com/godotengine/godot-demo-projects/blob/6ad6167e0577fe3622c18546138f456b107ce93c/gui/drag_and_drop/drag_drop_script.gd) | 现有按钮和键盘优先。若需拖放，把演示的颜色值改为样本标识，验证来源和插槽，取消或预览不能扣库存 |
| 编排、分配、奖励与重开 | [cot_scheduler.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/combat/cot_scheduler.gd)、[rsi.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/stats/rsi.gd)、[run_state.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/run_state.gd)、[slots.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/slots.gd) | 传递候选结果、提供差异预览。保留 `settle_reward`、`craft` 与单一存档入口，不新增第二份资产或等级账本 |
| 托管、守门、风控 | [chapter_rules.gd](https://github.com/victorzhong0110/dafeiyu/blob/c95ebaffe254d3df692488553286e37ca13f7031/experiments/E-001/scripts/world/chapter_rules.gd) 现有 `delegate`、`personal_yield`、`cut_source`、`gate_result` 和 `scan` | 补请求来源和镜头反馈。只在确认托管后调用 `delegate`。切断来源不会退还已代清目标的收益 |

## 已隔离验证的外部脚本

官方示例取自 [Godot demo projects 4.7](https://github.com/godotengine/godot-demo-projects/blob/6ad6167e0577fe3622c18546138f456b107ce93c/2d/dodge_the_creeps/project.godot)，提交 `6ad6167e0577fe3622c18546138f456b107ce93c`。两段脚本均核对了[上游 MIT 许可](https://github.com/godotengine/godot-demo-projects/blob/6ad6167e0577fe3622c18546138f456b107ce93c/LICENSE.md)及 Git blob。以下为 Linux 无窗口隔离测试，使用原样脚本和最小测试场景。

- **生成回调**。在空 Node 上挂 `main.gd`，创建名为 `MobPath/MobSpawnLocation` 的 Path2D 与 PathFollow2D，直线从 (0, 0) 到 (500, 0)。用 RigidBody2D 空场景提供 `mob_scene`。每轮先设种子 628，调用 `_on_MobTimer_timeout()` 12 次。两轮共 24 个实例，每个位置与路径取点一致，速度大小在 150 至 250 之间，两轮位置和速度逐个相同。未测连续计时、密集负载及 E-001 实际敌人。
- **拖放回调**。把 `drag_drop_script.gd` 挂到 ColorPickerButton，调用 `_can_drop_data` 确认接受颜色、拒绝字符串，再用 `_drop_data` 赋红色并读回。通过。未测鼠标拖动、预览、样本数据和触屏。它只提供交互范例，不包含库存规则。

## 出现对应需求再接入

| 需求 | 核过的 GitHub 来源 | 采用边界 |
| --- | --- | --- |
| 大量对象的性能瓶颈 | [Bullet Shower](https://github.com/godotengine/godot-demo-projects/blob/6ad6167e0577fe3622c18546138f456b107ce93c/2d/bullet_shower/README.md) 与上表同一版本、同一许可 | 只有出现实测瓶颈才与现有飞行系统同负载对照。比较帧时间、漏判与清场残留，不提前维护两套弹丸 |
| 复杂并发或分层状态 | [Godot State Charts 0.22.5](https://github.com/derkork/godot-statecharts/blob/76d226a3efac66a72aea825382b320c94808f409/addons/godot_state_charts/plugin.cfg) · [4.7 兼容修正](https://github.com/derkork/godot-statecharts/blob/76d226a3efac66a72aea825382b320c94808f409/CHANGES.md) · [MIT](https://github.com/derkork/godot-statecharts/blob/76d226a3efac66a72aea825382b320c94808f409/LICENSE) | 简单计时及现有状态沿用 E-001。需要层级状态时先验证插件的暂停、退出与重入。规则和存档归现有模块 |
| 分支对白与本地化 | [Dialogue Manager 4.2.0](https://github.com/nathanhoad/godot_dialogue_manager/blob/cade9fe05256f593e0363e93650938f8f1c67964/addons/dialogue_manager/plugin.cfg) · [上游说明](https://github.com/nathanhoad/godot_dialogue_manager/blob/cade9fe05256f593e0363e93650938f8f1c67964/README.md) · [MIT](https://github.com/nathanhoad/godot_dialogue_manager/blob/cade9fe05256f593e0363e93650938f8f1c67964/LICENSE) | 短对白沿用现有 UI。出现可复用分支编辑需求时优先试用。只读剧情条件，奖励仍由游戏结算 |

以上备用项仅核对源码入口、上游说明与许可，未运行插件或验证导出。上游版本号不能代替集成测试。

## 每次接入的最小记录

1. 先写清需求和已查入口。能用现有模块或引擎就直接调用。缺口先查 GitHub，记录候选文件与固定提交。能复用的部分不再重写。没有合适候选时写明搜索范围、具体不兼容点或失败用例，仅补缺失部分。
2. 使用外部代码前核对所取文件、依赖和随附素材各自的许可。记录上游地址、提交、文件清单、本地改动、版权与许可文件位置。保留随附声明，核对导出包中的归属信息。查不清授权的文件先换有明确许可的来源。
3. 在实验中做最小接线，复验干净导入、现有测试、桌面与 Web 所需交互和导出。没有实测就标为未验证。核对移除新增依赖后旧预设仍能启动，按提交回退。正式纳入另走[采纳流程](../game/README.md)。

刷怪接入的回退点是原固定哨兵预设。正式复用前还需让 E-001 的目标列表识别新生成的敌人，并在 Web 端复验。
