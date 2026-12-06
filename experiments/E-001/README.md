# E-001 · 大肥鱼核心内核

用 Godot 4.7 的 Compatibility 渲染器打开本目录的 `project.godot`，按 **F5**。命令行也可以在本目录执行 `godot --headless --import` 后运行 `godot`。实验共用一套地图、武器和规则，每个入口独立存档。[T-001 任务卡](../../docs/tasks/T-001-astra-core-kernel.md)

## 从哪里开始

| 入口 | 怎么玩 | 验收时看什么 |
| --- | --- | --- |
| A · 主动回窝 | 向东激活锚点，击败哨兵，捡标「6」的噪声。回窝按三次 E，再去右下圆靶试射。 | 击杀当场增长 10 点（参数 +3、吞吐 +4、带宽 +3）。存入、清洗、装配有三个结果。两颗并行弹依次飞到靶前。 |
| B · 死亡续战 | 同样拾取 6 份，留下 4 份，打掉方形中继，进入右上红色过载区。复苏两次，再退出并重开 B。 | 始终是基础点 10、随身 6、地面 0、小窝库存较死亡前 +4。锚点、已清哨兵、已拆中继保持。 |
| C · 清洗未解锁 | 拾取后回小窝，先存，再试清洗。 | 库存保持 6，模块未发放。A/B 从完全相同的进度开始，C 专测锁定分支。 |
| D · CoT 编排 | 到标靶附近，鼠标指向靶心。按 Tab，用 **2、3、4** 排入并行、聚焦、检索，再按 Tab。也可用面板按钮。 | 编排时世界降至 15% 速度；解除后正常速度逐项发射。Backspace 撤回末项，Esc 取消。镜头中能看到飞行时间、弹道、命中闪烁和飘字。 |
| E · RSI 小窝 | 初始 100 点、自改 0。在小窝按 R，选移出／接收属性和数量，预览后提交。可另存未来蒸馏偏好。然后出门击杀并拆中继。 | 首轮最多累计搬 10 点，反向搬也扣余额。刷新、死亡不补额度。只预览不扣点；首次完成前哨后，下一轮才计入已投资的自改。 |
| 主线 · 新旅程 | 击败哨兵，回窝按 Q 交清洗支线。打掉中继、供电和散热，向东靠近 Grok 试验门按 E。看护盾消退再射击、躲开反击。首胜后再击破最东侧 Gemini 托管壳。 | 清洗、CoT、RSI 依次按事件解锁。Boss 临时护盾、阶段与血量随失败重置，场外设施持续停机。两处章节事件用灰盒验证。 |

WASD 或方向键移动，鼠标瞄准、左键连射。小窝按 **F** 选择词条，**E** 优先存包，其次清洗所选词条或装配／卸下。一次清洗消耗 6 份库存。按 **Esc** 保存回到选择页，在面板内先关闭面板。旧 M1 的 A/B/C 沿用原存档位置，首次载入时升级到版本 2；存档读取失败会显示错误，重新开始需要确认。

## 接手内核

| 模块 | 对外接口与持久化边界 |
| --- | --- |
| 发射与弹丸 | `scripts/combat/weapon.gd` 根据属性和攻击资源发出 `launched`。 `flight.gd` 推进 `projectile.gd` 的圆形实体，扫过本步经过的区域，按接触顺序回传命中。玩家与敌弹共用飞行层。 |
| 属性与 RSI | `scripts/stats/vector.gd` 计算威力、散射、射速、移动、容量和队列。 `rsi.gd` 管轮初快照、搬点、未来配比和小数收益，全部随存档恢复。小窝 UI 的预览和提交调用同一成本计算。 |
| 思考链 | `scripts/combat/cot_scheduler.gd` 管编排、时钟与队列，只接收发射回调；武器正在冷却时保留队首。死亡、切档和退出编排恢复原时间倍率。 |
| 四维词条与状态 | `data/affixes.tres` 列出六属性、五种攻击及敌我状态。 `scripts/affixes/status_system.gd` 提供施加、计时、移除、清空接口。聚焦弹使哨兵过热，幻觉改变瞄点，低容量高吞吐持续射击可触发 OOM。 |
| 世界与小窝 | `scripts/world/world.gd` 接入移动、锚点、伤害和命中；哨兵、Boss 尝试、小窝整备与反馈各有独立脚本。 `scripts/field.gd` 连接模块和输入。 |
| 存档与章规则 | `scripts/run_state.gd` 生成单份持久化快照，`slots.gd` 临时写入后替换。掉落按来源和包编号记录；首领噪声同样先落地。寄存未拾取噪声与场内结清同时保存。`boss_attempt.gd` 只持有本场数据，首胜、奖励与外围设施进入存档。 `chapter_rules.gd` 提供三节点、按源扩盘与托管标记、守门破绽、服务区／红灯检测及通关后的 Harness、dsh、压缩回调。 |

RSI 的首轮参数取自 0005。每轮冻结比例 `min(30%, 10% + 轮初自改 / 轮初总点)`，总点为零时自改占比为零。实际从各属性移出的量合计扣费。未设未来偏好时完全按老师分配，设置后仅后续新收益使用该轮份额。正常退出当前未完成的试验门也会结束本次尝试，重进时恢复全血。

## 复验与导出

在本目录执行以下命令。两套脚本使用临时存档，通过真实游玩场景驱动实体弹丸、整备、死亡与磁盘读写。

```sh
sh tests/verify.sh
```

也可依次执行 `godot --headless --import`、`godot --headless --script res://tests/m1_routes.gd` 和 `godot --headless --script res://tests/kernel_routes.gd`。前者验证 A/B/C，后者验证旧档迁移、CoT 队列、RSI 轮次、三次 Boss 重试与单次发奖、四章接口及无尽模式隔离。

安装相同版本的导出模板后，可构建 Web 单线程版与 macOS 通用版。

```sh
mkdir -p build/web build/macos
touch build/.gdignore
godot --headless --export-release Web build/web/index.html
godot --headless --export-release macOS build/macos/kernel.zip
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

浏览器打开 `http://127.0.0.1:8000/`。同一浏览器、网址与端口可继续原档。中文字体与引擎许可见 [FONT-LICENSE.txt](ui/FONT-LICENSE.txt) 和 [Godot License](https://godotengine.org/license/)。
