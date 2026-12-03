# eraStellaSora

《星塔旅人》eraBasic 原作迁移到 **Godot 4.7.2 Mono** 的同人重制工程。

## 当前状态

- 主流程：标题 → 20 层星塔 → 路线 → 战斗准备 → 战斗 → 战利品 → 白色房间 → 结局
- 系统：战术规则、技能/潜能/秘纹、羁绊、员工事件、商店、图鉴、教程、存档
- 数据驱动：`data/*.json`，由 `EraDataRegistry` 统一加载
- 全业务使用强类型 GDScript；战斗/逻辑层不依赖 UI 节点或 `await`
- 自动化测试：`tests/*.gd`（SceneTree 脚本）

## 运行

1. 安装 Godot 4.7.2 Mono（.NET 版）
2. 用编辑器打开本目录，或：

```powershell
godot --path . 
```

主场景：`res://src/scenes/main.tscn`

## 测试

```powershell
python tools/validate_import.py
godot --headless --path . --script res://tests/test_battle.gd
godot --headless --path . --script res://tests/test_ui_tower_flow.gd
```

## 目录

- `src/`：核心逻辑、战斗、塔、UI
- `data/`：技能、潜能、敌人、事件、商店等 JSON
- `assets/`：主题与美术资源
- `tests/`：无头自动化测试
- `docs/`：迁移清单与设计记录
- `addons/`：Dialogic / LimboAI 保留但禁用

## 说明

- 原作 eraBasic 源码仅作只读参考，不包含在本仓库中
- 第三方插件 Dialogic / LimboAI 保持禁用；LimboAI 原生二进制不纳入版本库
