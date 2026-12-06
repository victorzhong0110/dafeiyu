# E-001 · Grok 边界前哨

[T-001](../../docs/tasks/T-001-astra-core-kernel.md) 的 M1 可玩灰盒。从 DeepSeek 小窝走到相邻前哨，观察同一次击杀的两种收益。A、B 的初始世界和数值完全相同，唯一对照变量是带着掉落主动回窝或途中死亡。C 用于核对清洗的解锁边界。

## 启动与操作

从仓库根目录执行以下命令，或用 Godot 4.7.2 导入本目录的 `project.godot`，按 **F5** 运行主场景。

```sh
cd experiments/E-001
godot --headless --import
godot
```

WASD 或方向键移动，鼠标瞄准，按住左键射击。小窝的青色圆环内按 **E** 整备。**Esc** 保存回到选档页，再选原档继续。每个档单独自动保存，点「重置」并二次确认可从头试玩。Web 版使用同一浏览器、同一网址的本地存储。

## 两条验收路线

从小窝向右，沿箭头靠近边界菱形锚点。再朝右上方的 Grok 哨兵连续射击。哨兵被击败的瞬间查看 HUD：参数规模 +3、算力吞吐 +4、显存带宽 +3。靠近写着「6」的噪声包，右侧写着「4」的留在地上。背包容量为 6。

| 存档 | 试玩动作 | 屏幕上应看到 |
| --- | --- | --- |
| A · 主动回窝 | 带着 6 份向左回整备台。连续按三次 E，分别观察存入、清洗和装配。再去据点最右下的圆形标靶射击。 | 背包 6→0，库存 0→6→0，基础点始终 10。“并行双束”装在原武器上，开火出现两束分叉射线，命中标靶会提示。 |
| B · 死亡续战 | 保持满背包，射毁东侧方形中继。记下库存，走进中继右上方的红色过载区直至上下文归零。再次走进过载区，然后按 Esc，退出游戏并重开 B。 | 三次检查（首次复苏、再次复苏、重开）均为基础点 10、背包 6、地面 0、库存较原来 +4。锚点持续激活，哨兵已清、中继已拆。 |
| C · 清洗未解锁 | 同样击杀、拾取 6 份、回台存入，再按 E 尝试清洗。 | 库存保持 6，清洗锁定，基础点 10，模块为「无」。 |

真人试玩时，建议在击杀、回窝整备或首次复苏、重开后各停一瞬，保留顶部 HUD。请记录第一次分不清「基础点已经到账」或「噪声去了哪里」的位置，供回看录像时定位。

## 机器复验

在本目录、首次导入后运行。脚本启动正式游玩使用的场景，在独立的临时存档目录驱动射击、拾取、整备、地面伤害、复苏及两次重载。结束时清理本次测试档，退出码 0 表示断言通过。

```sh
godot --headless --script res://tests/m1_routes.gd
```

主场景为 `main.tscn`。M1 数值与 Grok 收益在 `data/m1.tres`，地图、战斗和交互在 `scripts/field.gd`，结算与存读档分别在 `scripts/run_state.gd` 和 `scripts/slots.gd`。每档独立保存一次击杀、两个固定掉落来源及据点状态。死亡寄存与场内掉落结清写进同一份快照。中文界面随工程携带字体子集，许可见 [FONT-LICENSE.txt](ui/FONT-LICENSE.txt)。

## 导出

安装与编辑器版本一致的 Godot 导出模板后，在本目录执行。Web 使用单线程 Compatibility 预设。引擎许可见 [Godot 许可证](https://godotengine.org/license/)。保持同一端口便于重开原存档。

```sh
mkdir -p build/web build/macos
touch build/.gdignore
godot --headless --export-release Web build/web/index.html
godot --headless --export-release macOS build/macos/E-001.zip
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

打开 `http://127.0.0.1:8000/` 试玩 Web 版。当前范围为普通据点 M1。Boss 的阶段与满血重试、CoT 和 RSI 的验收见 T-001 后续里程碑。
