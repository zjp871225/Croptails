# CropTails TODO 清单

> **说明**：当前代码中没有任何显式的 `TODO` / `FIXME` 注释标记。
> 本清单由对项目代码的静态分析自动推导得出，按「未完成功能 → 潜在缺陷 → 重构建议 → 体验增强」分类，
> 每项尽量标注相关源文件。项目已启用 **Todo_Manager** 插件，落实某项时可在代码中添加 `# TODO:` 注释进行跟踪。
>
> 配套文档：[项目代码结构.md](./项目代码结构.md) ｜ [PROCESS.md](./PROCESS.md)（里程碑排期） ｜ [BUGLIST.md](./BUGLIST.md) ｜ [世界观设定.md](./世界观设定.md)

## 🔴 P0 · 核心玩法缺口（功能未完成）

- [ ] **种植系统未实现**：`DataTypes.Tools.PlantCorn / PlantTomato` 已定义，`tools_panel.gd` 已有对应按钮，但没有任何种植状态与播种逻辑，翻过的土地也没有农田 Tile 表现。
  - 相关文件：`scripts/globals/data_types.gd`、`scenes/ui/tools_panel.gd`、`scenes/characters/player/idle_state.gd`
- [ ] **番茄作物缺失**：只有 `tomato_harvest.tscn` 收获物，没有番茄植株场景/脚本（玉米已有完整实现可参照）。
  - 相关文件：`scenes/objects/plants/`
- [ ] **翻地无实际效果**：`Tilling` 状态只播放动画，未修改 TileMap（无耕地层切换/土地状态记录）。
  - 相关文件：`scenes/characters/player/tilling_state.gd`
- [ ] **动物产物无来源**：`egg.tscn` / `milk.tscn` 场景存在，`inventory_panel.gd` 也预留了 Egg/Milk 显示行，但鸡不下蛋、牛不产奶，也没有喂食/互动逻辑。
  - 相关文件：`scenes/characters/chicken/chicken.gd`、`scenes/characters/cow/cow.gd`、`scenes/objects/egg.tscn`、`scenes/objects/milk.tscn`
- [ ] **主场景仍是测试场景**：`run/main_scene` 指向 `scenes/test/test_scene_joy2_tilemap.tscn`，缺少正式的游戏主场景（整合农田、房屋、动物、全部 UI）。
  - 相关文件：`project.godot`
- [ ] **无存档/读档系统**：背包、游戏时间、作物生长状态、树木岩石破坏状态全部随退出丢失。
  - 相关文件：`scripts/globals/inventory_manager.gd`、`scripts/globals/day_and_night_cycle_manager.gd`
- [ ] **无主菜单 / 暂停 / 设置界面**：当前只有游戏内 HUD。
- [ ] **无音效与音乐**。

## 🟠 P1 · 潜在缺陷与健壮性

- [ ] **HurtComponent 空引用风险**：`_on_area_entered` 直接访问 `hit_component.current_tool`，若进入的 Area2D 不是 HitComponent 会崩溃，需要空值/类型判断。
  - 相关文件：`scenes/components/hurt_component.gd:12`
- [ ] **ToolManager 信号时序问题**：`select_tool()` 先 emit 信号后赋值 `selected_tool`，监听方若读取 `selected_tool` 会拿到旧值。
  - 相关文件：`scripts/globals/tool_manager.gd:7`
- [ ] **InventoryManager 实现晦涩且无消耗接口**：`add_collectable()` 用 `get_or_add` 不带默认值再判 null；缺少移除/消耗物品方法（种植、食用、出售都会用到）。
  - 相关文件：`scripts/globals/inventory_manager.gd:8`
- [ ] **生长逻辑疑似 Bug**：
  - `growth_states()` 中 `% num_states` 使用两次，状态推进计算可疑；
  - `is_watered` 不会按天重置 —— 浇一次水后作物永远生长，缺少"每日浇水"玩法；
  - 信号名拼写错误 `crop_marurity`（应为 `crop_maturity`），重命名前需谨慎全局替换；
  - `days_until_harvest` 不影响生长阶段推进，只决定收获日。
  - 相关文件：`scenes/objects/plants/growth_cycle_component.gd`
- [ ] **玉米 on_hurt 未校验伤害来源**：`hit_damage` 参数未使用；`await 5.0s` 期间玩家重复命中会重复排队浇水粒子。
  - 相关文件：`scenes/objects/plants/corn.gd:28`
- [ ] **移动不支持斜向**：`walk_state.gd` 用 `direction == Vector2.UP` 严格相等比较，且 `GameInputEvents.direction` 是 static var，键盘与摇杆共用会互相污染。
  - 相关文件：`scenes/characters/player/walk_state.gd`、`scripts/game_input_events.gd`
- [ ] **门使用魔法数字**：`collision_layer = 1 / 2` 硬编码，应改用命名层常量或导出配置。
  - 相关文件：`scenes/houses/door.gd`
- [ ] **axe_btn 使用 Godot 3 风格字符串信号连接**：`self.connect("pressed", btn, "方法名")` 在 Godot 4 中不推荐且目标方法并未实现实际逻辑。
  - 相关文件：`scenes/components/axe_btn.gd`
- [ ] **死代码 / 无消费者状态**：
  - `touch_screen_button.gd` 是空脚本；
  - `game_screen.gd` 的 `is_press_hit_button` 无人消费；
  - `inventory_panel.gd` 的 `texture_rect`、`milk` @onready 引用未使用；
  - `player_joy2/player_joy.gd`（PlayerJoy）疑似被 player_joy2.gd 取代。

## 🟡 P2 · 重构与技术债

- [ ] **合并三个玩家实现**：`Player` / `PlayerJoyPad` / `PlayerJoy2` 重复度高，建议抽象统一玩家基类 + 输入策略（键盘 / 摇杆）注入。
  - 相关文件：`scenes/characters/player/`、`scenes/characters/player_joy/`、`scenes/characters/player_joy2/`
- [ ] **抽取工具动作状态基类**：`chopping_state.gd` / `watering_state.gd`（乃至 `tilling_state.gd`）的朝向判定与碰撞偏移（±9、±18、+3 像素硬编码）几乎逐行重复。
- [ ] **合并 small_tree / large_tree**：两脚本除抖动参数外完全一致，可参数化合并为 `tree.gd`。
  - 相关文件：`scenes/objects/trees/small_tree.gd`、`scenes/objects/trees/large_tree.gd`
- [ ] **清理调试 print()**：散布于 `door.gd`、`corn.gd`、`growth_cycle_component.gd`、`collectable_component.gd`、`joystick.gd`、`axe_btn.gd`、`node_state_machine.gd`（已注释）等处，建议移除或统一走日志开关。
- [ ] **引入自动化测试**：当前依赖 18 个手动 test 场景验证功能，可引入 GUT / GdUnit4 覆盖状态机与生长/背包等纯逻辑。

## 🟢 P3 · 玩法与体验增强

- [ ] 背包加入容量/格子限制与选中交互
- [ ] 经济循环：出售收获物 / 商店购买种子
- [ ] 触屏端缺少"收起工具"入口（目前只有鼠标右键 `release_tool`）
- [ ] 昼夜面板的 5/100/200 三档变速属调试性质，需设计正式的时间节奏（如睡觉跳天）
- [ ] 作物缺水枯萎/品质系统
- [ ] 玩家与动物互动（抚摸、喂食、好感度）
- [ ] Android 导出验证与真机性能优化（已存在 `apk/` 目录与 `export_presets.cfg`）
- [ ] 本地化框架（当前 UI 文本中英混排："Day 1" 等）

---

## 🔵 素材驱动的内容扩展（Sprout Lands 未用资源）

> 本组需求由 [资源说明.md](./资源说明.md) 的未用素材盘点推导而来（素材利用率仅约 25%），
> 已在 PROCESS.md 中排期为 **M9~M11** 内容扩展里程碑（v1.1~v1.3，1.0 发布后推进）。

### 果园与制作（→ M9，v1.1）
- [ ] **果树系统**：苹果/橙/桃/梨 4 种果树（`Tree animations/tree_*_sprites.png`），种树苗→成长→结果→收获，果实按天再生
- [ ] **水果物品**：`Items/fruit and berries items.png` 图标入背包与价格表
- [ ] **工作台制作系统**：`Objects/work station.png` 为交互载体，木头+石头合成栅栏/材料/升级件（配方表驱动）
- [ ] **野外采集**：蘑菇与花（`Mushrooms, Flowers, Stones.png`）、灌木浆果（`Bush_Tiles.png`）林区随机刷新，徒手可采，每日重置
- [ ] **树桩机制**：砍树后留树桩（`Trees, stumps and bushes.png`），再砍一次清除（可选掉落木头×1）
- [ ] **砍树倒下动画**：`tree_fall_animation_sprite_sheet.png`，按玩家朝向定向倒伏替代瞬间消失

### 动物与家园（→ M10，v1.2）
- [ ] **水井取水**：`Water well.png` 交互点；水壶增加水量属性（浇 N 次耗尽），井边补水
- [ ] **谷仓与鸡舍**：`Barn structures.png` / `Chikcen_Houses.png`（已预置 free_chicken_house），动物夜间自动归巢
- [ ] **饮水槽**：`Water tray.png` 牧场照料设施，放置并补水后动物产出加成
- [ ] **繁殖系统**：好感≥阈值的成年动物概率产幼崽（`Chicken_Baby/`、`Cow_Baby/`），幼崽 N 天长成
- [ ] **毛色系统**：动物生成时随机毛色（鸡 5 色 / 牛 6 色），稀有毛色产物加价；蛋颜色随母鸡
- [ ] **牧场栅栏门**：`Fence gates animation sprites.png`，可开关大门（复用 door 交互逻辑）

### 新地图与村庄（→ M11，v1.3）
- [ ] **修桥**：`Wooden_Bridge.png`（已预置），消耗木头×N 建桥，解锁河对岸区域
- [ ] **小船渡湖**：`Boats.png`，乘船渡湖解锁**湖畔区**新地图
- [ ] **湖畔区地图**：`Water Objects.png` 水边装饰 + 动画水面（`Water_1~4.png` 四帧）
- [ ] **高原区地图**：`Grass_Hill_Tiles + Slopes` 丘陵坡地，`Darker_Grass_*` 深色森林
- [ ] **采石场地图**：`Stone_Ground_Tiles` 石质地面，高密度岩石区（资源富集）
- [ ] **村庄雏形**：告示牌（`signs.png`）引导 + 石板路（`STONE PATH.png`）+ **邮件系统**（`Mailbox Animation Frames.png`：里程碑触发信件/订单）
- [ ] **房屋室内**：`Basic_Furniture.png`（已预置）室内场景与家具；床作为睡觉交互点（配合 M6-4）
- [ ] **储物箱**：`Chest.png`（已预置）家中仓储，独立于背包容量，纳入存档
- [ ] **野餐事件**：`Piknik basket/blanket.png`，好感达标触发观赏事件，好感大增
- [ ] （远期 v1.4+）角色皮肤与更多动作帧：`Premium Charakter Spritesheet.png`

---

## 建议的落地顺序

1. **P0-种植系统**（翻地落 Tile → PlantCorn 播种状态 → 种子消耗）— 这是农场玩法闭环的最后一块；
2. **P1 中 HurtComponent / ToolManager / InventoryManager** 三个全局性修复（改动小、收益大）；
3. **P0-存档系统**（先存背包与时间，再扩展到世界状态）；
4. **P2-玩家三合一重构**（在加新功能前偿还，避免三份代码同步维护）；
5. 其余按兴趣推进；
6. v1.0 发布后进入素材驱动的内容扩展期：M9（果园/制作）→ M10（水井/繁殖）→ M11（新地图/村庄），依据见 [资源说明.md](./资源说明.md)。
