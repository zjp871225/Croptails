# 🌱 CropTails（作物尾巴农场）

> 一款使用 **Godot 4.7** 开发的治愈系 2D 像素风**农场模拟游戏**。
> 翻地、播种、每日浇灌、砍树、敲石、照料动物——在 Sprout Lands 素材构建的手绘世界中经营你的农场。

> 📖 English version: [README.md](README.md)

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript-100%25-478CBF)
![License](https://img.shields.io/badge/License-MIT-green)
![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Android-lightgrey)

| | |
| --- | --- |
| **引擎** | Godot 4.7（Forward+） |
| **语言** | GDScript |
| **视口** | 640 × 360，整数缩放（像素完美） |
| **输入** | 键盘 + 触屏（虚拟摇杆） |
| **状态** | 原型阶段 — 见[开发路线图](#-开发路线图) |

---

## ✨ 已实现功能（当前原型）

| 系统 | 说明 |
| --- | --- |
| 🪓 **资源采集** | 砍树掉落木头（log）、敲石掉落石头（stone），带受击抖动 shader 与伤害累计 |
| 🌽 **作物生长** | 浇水后按游戏天数经历 6 个生长阶段，成熟后收获 |
| 🧰 **工具系统** | 斧头 / 锄头 / 水壶（+种子栏），四方向动作动画 |
| 🌗 **昼夜循环** | 游戏时钟（天/时/分 tick）、CanvasModulate 渐变成色、可调倍速 |
| 🎒 **背包系统** | 收集并计数木头、石头、作物、鸡蛋、牛奶 |
| 🐔 **动物 NPC** | 鸡与牛基于导航网格随机漫步 |
| 🚪 **交互门** | 玩家靠近自动开关门，碰撞层动态切换 |
| 📱 **双输入** | 完整键盘支持 + 触屏方案（拖拽摇杆 / 方向按钮） |

> ⚠️ 当前主场景为触屏**测试地图**（`test_scene_joy2_tilemap.tscn`）。播种、动物产出、存档系统正在路线图中——进度详见 [docs/PROCESS.md](docs/PROCESS.md)。

## 🎮 操作说明

### 键盘

| 按键 | 功能 |
| --- | --- |
| `WASD` / 方向键 | 移动（四方向） |
| `J` | 使用斧头（砍伐） |
| `K` | 使用锄头（翻地） |
| `L` | 使用水壶（浇水） |
| 鼠标右键 | 收起当前工具 |

### 触屏

| 控件 | 功能 |
| --- | --- |
| 虚拟摇杆（左下） | 移动 |
| 攻击按钮（右下） | 执行当前工具动作 |
| 工具栏按钮 | 选择 / 切换工具 |

## 🚀 快速开始

### 环境要求

- [Godot 4.7](https://godotengine.org/download) 及以上（标准版即可，无需 .NET）

### 运行项目

```bash
git clone https://github.com/<your-name>/Croptails.git
# 打开 Godot → 导入 → 选择 Croptails/project.godot → 按 F5 运行
```

> **提示**：当前配置的主场景是 `scenes/test/test_scene_joy2_tilemap.tscn`（触屏测试地图）。
> 各子系统可通过 `scenes/test/` 下的 18 个专项测试场景分别体验
> （玩家、作物、树木、岩石、收集物、NPC、昼夜、UI、TileMap……）。


## 🏗 架构设计

### Autoload 单例

| 单例 | 脚本 | 职责 |
| --- | --- | --- |
| `ToolManager` | `scripts/globals/tool_manager.gd` | 当前工具状态与 `tool_selected` 广播 |
| `InventoryManager` | `scripts/globals/inventory_manager.gd` | 物品字典 + `inventory_changed` 信号 |
| `DayAndNightCycleManager` | `scripts/globals/day_and_night_cycle_manager.gd` | 游戏时间推进（`game_time` / `time_tick` / `time_tick_day`） |

共享类型定义在 `scripts/globals/data_types.gd`（`DataTypes.Tools`、`DataTypes.GrowthStates`）。

### 节点状态机框架

所有角色行为均由可复用状态机框架驱动（`scripts/state_machine/`）：

- `NodeStateMachine` 自动收集 `NodeState` 子节点，驱动 enter / exit / process 钩子
- 状态通过发射 `transition` 信号请求切换
- 玩家状态：`Idle → Walk / Chopping / Tilling / Watering`；NPC 状态：`Idle ⇄ Walk`（导航漫步）

### 「场景即组件」模式

`scenes/components/` 下的可复用游戏构件：

| 组件 | 作用 |
| --- | --- |
| `HitComponent`（Area2D） | 攻击来源，携带当前工具与伤害值 |
| `HurtComponent`（Area2D） | 被匹配工具命中时发出 `hurt` 信号 |
| `DamageComponent` | 累计伤害，达到上限发出 `max_damaged_reached` |
| `CollectableComponent` | 玩家触碰 → 进入背包 → 自毁 |
| `InteractableComponent` | 进入/离开激活信号（门使用） |
| `DayNightCycleComponent` | CanvasModulate 昼夜着色 |

**流程示例（砍树）**：`Chopping` 状态启用 `HitComponent` → 树的 `HurtComponent` 匹配到斧头 → `DamageComponent` 累计伤害 → 树自毁并在原位掉落可拾取的木头（log）。

## 📁 项目结构

```
Croptails/
├── scenes/
│   ├── characters/      # 玩家（键盘 + 2 个触屏版本）、动物、状态节点
│   ├── components/      # 可复用组件场景（命中/受击/伤害/收集/摇杆）
│   ├── houses/          # 大中小房屋 + 自动门
│   ├── objects/         # 植物（玉米 + 生长周期）、岩石、树木、掉落物
│   ├── test/            # 18 个专项测试场景
│   └── ui/              # HUD：工具栏、背包、昼夜面板
├── scripts/
│   ├── globals/         # Autoload 单例 + DataTypes
│   ├── state_machine/   # 通用节点状态机框架
│   └── game_input_events.gd
├── assets/              # Sprout Lands 素材包、字体、游戏资源
├── Tilesets/            # game_tile_set.tres / house_tile_set.tres
├── docs/                # 设计与流程文档（见下文）
└── addons/              # 编辑器插件
```

## 🗺 开发路线图

完整计划（**89 个任务 / 232 个执行步骤**）见 **[docs/PROCESS.md](docs/PROCESS.md)**：

| 里程碑 | 版本 | 主题 |
| --- | --- | --- |
| M0 | v0.1.1 | 缺陷修复与健壮性基础 |
| M1 | v0.2 | 完整农耕循环（翻地→播种→浇水→收获） |
| M2 | v0.3 | 动物产出（鸡蛋、牛奶、喂食） |
| M3 | v0.4 | 主场景与世界整合 |
| M4 | v0.5 | 存档 / 读档系统 |
| M5 | v0.6 | 架构重构与技术债 |
| M6 | v0.7 | 菜单、暂停、音频、睡觉机制 |
| M7 | v0.8 | 经济系统与深度玩法 |
| M8 | v1.0 | 平台发布与打磨 |

已知缺陷见 **[docs/BUGLIST.md](docs/BUGLIST.md)**；功能需求池见 **[docs/TODO.md](docs/TODO.md)**。

## 📚 项目文档

| 文档 | 内容 |
| --- | --- |
| [docs/项目代码结构.md](docs/项目代码结构.md) | 完整代码结构与系统详解 |
| [docs/PROCESS.md](docs/PROCESS.md) | 里程碑计划（任务/步骤级拆分） |
| [docs/TODO.md](docs/TODO.md) | 按优先级排序的功能与重构需求 |
| [docs/BUGLIST.md](docs/BUGLIST.md) | 缺陷跟踪（模板 + 已知问题） |
| [docs/资源说明.md](docs/资源说明.md) | Sprout Lands 素材全量盘点与使用状态 |
| [docs/世界观设定.md](docs/世界观设定.md) | 游戏世界观与设定集 |

## 🧩 插件

| 插件 | 用途 |
| --- | --- |
| [Todo_Manager](https://github.com/OrigamiDev-Pete/TODO_Manager) | 编辑器内 TODO 跟踪 |
| SignalVisualizer | 信号图可视化与调试 |
| DragNDropNodes | 拖拽排序节点 |
| simple_gdscript_formatter | GDScript 格式化 |
| godot_ai | AI 辅助开发（MCP） |

## 🙏 致谢

- **美术素材** — *Sprout Lands*，作者 **Cup Nooble**（Premium 素材包）。
  素材按 Sprout Lands 许可条款使用（详见 `assets/SproutLandsPack/read_me.txt`），
  素材包本身不可再分发。
- **引擎** — [Godot Engine](https://godotengine.org) 及 Godot 社区

## 📄 许可

- **代码**：MIT 许可 — 见 [LICENSE](LICENSE)
- **素材**：*Sprout Lands* 素材版权归 Cup Nooble 所有，受其独立许可条款约束
  （允许商用、要求署名、禁止再分发素材包本身）

