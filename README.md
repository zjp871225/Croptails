# 🌱 CropTails

> A cozy 2D pixel-art **farming simulation game** built with **Godot 4.7**.
> Till the soil, plant seeds, water your crops day by day, chop trees, break rocks and look after your animals — set in a hand-crafted world powered by the *Sprout Lands* asset pack.

![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript-100%25-478CBF)
![License](https://img.shields.io/badge/License-MIT-green)
![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Android-lightgrey)

| | |
| --- | --- |
| **Engine** | Godot 4.7 (Forward+) |
| **Language** | GDScript |
| **Viewport** | 640 × 360, integer scaling (pixel-perfect) |
| **Input** | Keyboard & Touch (virtual joystick) |
| **Status** | Prototype — see [Roadmap](#-roadmap) |

---

## ✨ Features (Current Prototype)

| System | Description |
| --- | --- |
| 🪓 **Resource gathering** | Chop trees → `log`, break rocks → `stone`; per-hit shake shader & damage accumulation |
| 🌽 **Crop growth** | Water crops and watch them advance through 6 growth stages across in-game days, then harvest |
| 🧰 **Tool system** | Axe / Hoe / Watering can (+ seed slots), direction-aware action animations |
| 🌗 **Day & night cycle** | Game clock (day/hour/minute ticks), CanvasModulate gradient tinting, adjustable speed |
| 🎒 **Inventory** | Collect and count logs, stones, crops, eggs and milk |
| 🐔 **Animal NPCs** | Chickens & cows roam freely using navigation-based random wandering |
| 🚪 **Interactive doors** | Auto open/close on player proximity with collision-layer switching |
| 📱 **Dual input** | Full keyboard support plus touch variants (drag joystick / d-pad buttons) |

> ⚠️ The current main scene is a touch-input **test map** (`test_scene_joy2_tilemap.tscn`). Planting, animal produce and save system are on the roadmap — track progress in [docs/PROCESS.md](docs/PROCESS.md).

## 🎮 Controls

### Keyboard

| Key | Action |
| --- | --- |
| `WASD` / Arrow keys | Move (4-directional) |
| `J` | Use Axe (chop) |
| `K` | Use Hoe (till) |
| `L` | Use Canteen (water) |
| Right click | Release current tool |

### Touch

| Control | Action |
| --- | --- |
| Virtual joystick (bottom-left) | Move |
| Hit button (bottom-right) | Perform current tool action |
| Tool bar buttons | Select / toggle tool |

## 🚀 Getting Started

### Prerequisites

- [Godot Engine 4.7](https://godotengine.org/download) or later (standard build; no .NET required)

### Run the project

```bash
git clone https://github.com/<your-name>/Croptails.git
# Open Godot → Import → select Croptails/project.godot → press F5
```

> **Note:** the configured main scene is `scenes/test/test_scene_joy2_tilemap.tscn` (touch test map).
> Individual systems can be explored through the 18 focused test scenes under `scenes/test/`
> (player, crops, trees, rocks, collectables, NPCs, day/night, UI, tilemaps …).

## 🏗 Architecture

### Autoload singletons

| Singleton | Script | Responsibility |
| --- | --- | --- |
| `ToolManager` | `scripts/globals/tool_manager.gd` | Selected tool state & `tool_selected` broadcast |
| `InventoryManager` | `scripts/globals/inventory_manager.gd` | Item dictionary + `inventory_changed` signal |
| `DayAndNightCycleManager` | `scripts/globals/day_and_night_cycle_manager.gd` | Game time progression (`game_time` / `time_tick` / `time_tick_day`) |

Shared types live in `scripts/globals/data_types.gd` (`DataTypes.Tools`, `DataTypes.GrowthStates`).

### Node-based state machine

All character behaviour runs through a reusable state machine framework (`scripts/state_machine/`):

- `NodeStateMachine` collects its `NodeState` children and drives enter / exit / process hooks
- States request transitions by emitting their `transition` signal
- Player states: `Idle → Walk / Chopping / Tilling / Watering`; NPC states: `Idle ⇄ Walk` (navigation wander)

### Scene-as-component pattern

Reusable gameplay building blocks under `scenes/components/`:

| Component | Role |
| --- | --- |
| `HitComponent` (Area2D) | Attack source carrying current tool & damage |
| `HurtComponent` (Area2D) | Emits `hurt` when hit by a matching tool |
| `DamageComponent` | Accumulates damage, emits `max_damaged_reached` |
| `CollectableComponent` | Player touch → into inventory → self-destruct |
| `InteractableComponent` | Enter/exit activation signals (used by doors) |
| `DayNightCycleComponent` | CanvasModulate day/night tinting |

**Flow example (chopping):** `Chopping` state enables `HitComponent` → the tree's `HurtComponent` matches the Axe tool → `DamageComponent` counts hits → the tree frees itself and drops a collectable `log`.

## 📁 Project Structure

```
Croptails/
├── scenes/
│   ├── characters/      # Player (keyboard + 2 touch variants), animals, state nodes
│   ├── components/      # Reusable component scenes (hit/hurt/damage/collectable/joysticks)
│   ├── houses/          # Small/medium/large houses + auto door
│   ├── objects/         # Plants (corn + growth cycle), rocks, trees, pickups
│   ├── test/            # 18 focused test scenes
│   └── ui/              # HUD: tools panel, inventory, day/night panel
├── scripts/
│   ├── globals/         # Autoload singletons + DataTypes
│   ├── state_machine/   # Generic node state machine framework
│   └── game_input_events.gd
├── assets/              # Sprout Lands pack, fonts, game assets
├── Tilesets/            # game_tile_set.tres / house_tile_set.tres
├── docs/                # Design & process documentation (see below)
└── addons/              # Editor plugins
```

## 🗺 Roadmap

The full plan (**89 tasks / 232 steps**) lives in **[docs/PROCESS.md](docs/PROCESS.md)**:

| Milestone | Version | Theme |
| --- | --- | --- |
| M0 | v0.1.1 | Bug fixes & robustness |
| M1 | v0.2 | Full farming loop (till → plant → water → harvest) |
| M2 | v0.3 | Animal produce (eggs, milk, feeding) |
| M3 | v0.4 | Main world scene integration |
| M4 | v0.5 | Save / load system |
| M5 | v0.6 | Architecture refactor & tech debt |
| M6 | v0.7 | Menus, pause, audio, sleeping |
| M7 | v0.8 | Economy & deeper gameplay |
| M8 | v1.0 | Platform release & polish |

Known issues are tracked in **[docs/BUGLIST.md](docs/BUGLIST.md)**; open feature requests in **[docs/TODO.md](docs/TODO.md)**.

## 📚 Documentation

| Document | Content |
| --- | --- |
| [docs/项目代码结构.md](docs/项目代码结构.md) | Full code structure & system walkthrough (zh-CN) |
| [docs/PROCESS.md](docs/PROCESS.md) | Milestone plan with task/step breakdown |
| [docs/TODO.md](docs/TODO.md) | Prioritized feature & refactor backlog |
| [docs/BUGLIST.md](docs/BUGLIST.md) | Defect tracking (template + known issues) |
| [docs/资源说明.md](docs/资源说明.md) | Sprout Lands asset inventory & usage status (zh-CN) |
| [docs/世界观设定.md](docs/世界观设定.md) | World-building / lore bible (zh-CN) |

## 🧩 Addons

| Plugin | Purpose |
| --- | --- |
| [Todo_Manager](https://github.com/OrigamiDev-Pete/TODO_Manager) | In-editor TODO tracking |
| SignalVisualizer | Signal graph visualization & debugger |
| DragNDropNodes | Drag-and-drop node reordering |
| simple_gdscript_formatter | GDScript formatting |
| godot_ai | AI-assisted development (MCP) |

## 🙏 Credits

- **Art assets** — *Sprout Lands* by **Cup Nooble** (Premium pack).
  Assets are made by Cup Nooble and used under the Sprout Lands license terms
  (see `assets/SproutLandsPack/read_me.txt`). The asset pack itself may not be redistributed.
- **Engine** — [Godot Engine](https://godotengine.org) by the Godot community

## 📄 License

- **Code:** MIT — see [LICENSE](LICENSE)
- **Assets:** *Sprout Lands* assets are © Cup Nooble and governed by their own license
  (commercial use allowed, credit required, redistribution of the pack prohibited)


