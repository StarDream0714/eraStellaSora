# eraStellaSora

基于《星塔旅人》同人世界观打造的策略爬塔 × 战术规则 × Galgame 视觉小说演出游戏，使用 **Godot 4.7.2 Mono** 与强类型 GDScript 开发。

## 核心玩法与特色（v0.9.5）

- **5 位星塔搭档**：菈露（光）、焦糖（暗）、千都世（水）、夏花（风）、小禾（地），每位搭档拥有独立技能组、核心机制、12 项专属核心潜能、立绘/表情差分、专属 BGM 与 10 章 Dialogic 2 视觉小说演出剧情。
- **4 位同行星塔员工**：贝缇丽、波西亚、珀尔娜、维嘉尔，各自提供独特常驻潜能、三章剧情与第 3 章解锁绝技。
- **20 层三幕星塔与多变体首领**：三幕共 9 位机制各异的首领变体，涵盖常规战、精英战、商店、营火、随机事件、白色房间「记忆馈赠」与多结局分支。
- **六属性协同 & 战术规则系统**：光 / 暗 / 水 / 火 / 地 / 风六属性弱点削韧、破韧共鸣与魔王指令属性协同；8 槽位可视化战术规则编辑器，支持响应条件触发、14 枚秘纹与 14 个额外技能自由构筑。
- **完整系统**：图鉴与全结局条件速查、羁绊里程碑、画廊回看、交互教程、多槽位 JSON 存档。

## 快速游玩

前往 [Releases](https://github.com/StarDream0714/eraStellaSora/releases) 下载对应版本的 Windows 压缩包，解压后运行 `eraStellaSora.exe` 即可游玩。

## 从源码运行

1. 安装 **Godot 4.7.2 Mono**（或同版本标准版）
2. 克隆本仓库并在 Godot 中打开 `project.godot`，或通过命令行启动：

```powershell
godot --path .
```

主场景：`res://src/scenes/main.tscn`

## 自动化测试

```powershell
godot --headless --path . -s res://tests/test_battle.gd
godot --headless --path . -s res://tests/test_partners_mechanics.gd
godot --headless --path . -s res://tests/test_elements_expansion.gd
godot --headless --path . -s res://tests/test_ui_tower_flow.gd
```

## 目录结构

- `src/`：核心数据模型、战斗引擎、爬塔系统、UI 场景与控制器
- `data/`：搭档、技能、潜能、秘纹、敌人、事件、商店、教程等数据表
- `story/`：Dialogic 2 角色卡（`.dch`）、剧情时间轴（`.dtl`）与演出样式
- `assets/`：立绘、差分、背景、图标、音频与主题资源
- `theme_assist/`：全局 UI 主题资源
- `addons/`：运行依赖插件（Dialogic、Sound Manager、Icons Fonts、Theme Assist）
- `tests/`：无头自动化回归测试脚本
