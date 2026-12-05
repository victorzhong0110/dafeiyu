# 验证入口

## 现有灰盒冒烟检查

目标工程为仓库根下的 `dafeiyu/`。基线 `5554df6` 的 [project.godot](../dafeiyu/project.godot) 声明 Godot 4.7 Compatibility。使用相应 Godot 可执行文件，在仓库根运行：

```sh
godot --headless --path dafeiyu --import
DAFEIYU_SMOKE=1 godot --headless --path dafeiyu
```

[灰盒场景脚本](../dafeiyu/src/world/graybox_room.gd)按环境变量调用[既有检查](../dafeiyu/src/world/smoke_check.gd)。同时核对进程退出码 0 和日志中的 `SMOKE_OK`；保留失败输出及版本。本轮只核对源码入口，未运行游戏。

## 新增证据

- 工程回归：注明目标工程、提交、引擎版本、输入和结果。
- 独立 QA：注明被测构建、复现步骤、预期与实际结果、未覆盖路径。
- 真人试玩：记录获准使用的录像引用、时间点、可观察行为及卡点。Agent 整理提纲与复盘。自动运行不登记为真人试玩。
- 文档微调：核对受影响的文字、路径和链接；提交说明即可记录结果。
