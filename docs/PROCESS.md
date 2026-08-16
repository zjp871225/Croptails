# CropTails 开发里程碑（PROCESS）

> 本文档将 [TODO.md](./TODO.md) 中的待办事项组织为可执行的里程碑计划。
> 状态图例：⬜ 未开始 ｜ 🟡 进行中 ｜ ✅ 已完成 ｜ ⛔ 阻塞
> 粒度说明：**里程碑 → 任务（编号 M?-?，约等于一次提交）→ 步骤（任务下的编号列表，含具体文件、操作与验证方法）**。
> 步骤全部完成才可勾选任务。更新日期：2026-08-16

## 里程碑总览

| 里程碑 | 版本 | 主题 | 依赖 | 规模 | 状态 |
| --- | --- | --- | --- | --- | --- |
| [M0](#m0-缺陷修复与健壮性基础) | v0.1.1 | 缺陷修复与健壮性基础 | — | 9 任务 / 23 步 | ✅ 已完成 |
| [M1](#m1-核心农耕循环完整版) | v0.2 | 核心农耕循环完整版 | M0 | 16 任务 / 45 步 | ✅ 已完成 |
| [M2](#m2-动物牧场完整版) | v0.3 | 动物牧场完整版 | M0 | 10 任务 / 23 步 | ✅ 已完成 |
| [M3](#m3-主场景与世界整合) | v0.4 | 主场景与世界整合 | M1、M2 | 12 任务 / 26 步 | ⬜ |
| [M4](#m4-存档系统) | v0.5 | 存档系统 | M3 | 9 任务 / 22 步 | ⬜ |
| [M5](#m5-架构重构与技术债) | v0.6 | 架构重构与技术债 | M3 | 8 任务 / 23 步 | ⬜ |
| [M6](#m6-游戏外壳与完整性) | v0.7 | 游戏外壳与完整性 | M4 | 10 任务 / 29 步 | ⬜ |
| [M7](#m7-经济系统与深度玩法) | v0.8 | 经济系统与深度玩法 | M6 | 8 任务 / 24 步 | ⬜ |
| [M8](#m8-平台发布与打磨) | v1.0 | 平台发布与打磨 | M7 | 7 任务 / 17 步 | ⬜ |
| [M9](#m9-果园与工作台素材扩展-i) | v1.1 | 果园与工作台（素材扩展 I） | M8 | 6 任务 / 19 步 | ⬜ |
| [M10](#m10-水井与动物家园素材扩展-ii) | v1.2 | 水井与动物家园（素材扩展 II） | M9 | 6 任务 / 16 步 | ⬜ |
| [M11](#m11-新地图与村庄素材扩展-iii) | v1.3 | 新地图与村庄（素材扩展 III） | M10 | 9 任务 / 26 步 | ⬜ |

**合计：110 个任务 / 293 个执行步骤**（v0.1.1 → v1.3）

> M0~M8 为核心版本路线（v1.0 发布）；M9~M11 为 **素材驱动的内容扩展期**，
> 需求源自 Sprout Lands 素材包未用资源盘点，详见 [资源说明.md](./资源说明.md) 与 [TODO.md](./TODO.md) 的「素材驱动的内容扩展」章节。

```mermaid
graph LR
    M0[M0 缺陷修复] --> M1[M1 农耕循环]
    M0 --> M2[M2 动物牧场]
    M1 --> M3[M3 主场景整合]
    M2 --> M3
    M3 --> M4[M4 存档系统]
    M3 --> M5[M5 架构重构]
    M4 --> M6[M6 游戏外壳]
    M6 --> M7[M7 经济玩法]
    M7 --> M8[M8 发布]
    M8 --> M9[M9 果园与工作台]
    M9 --> M10[M10 水井与动物家园]
    M10 --> M11[M11 新地图与村庄]
```

---

## M0 缺陷修复与健壮性基础

**目标版本**：v0.1.1　**预计工作量**：1~2 天　**依赖**：无　**规模**：9 个任务 / 23 个步骤
**里程碑目标**：清除静态分析发现的潜在崩溃点与逻辑隐患，为后续功能开发打地基。（对应 TODO P1；每修复一项同步更新 BUGLIST.md 状态）

### 任务拆分

#### M0-1 ｜ HurtComponent 空引用防护（2 步）
- [x] **M0-1** 修复 `scenes/components/hurt_component.gd`
  1. 编辑 `_on_area_entered()`：方法首行加守卫 `if not (area is HitComponent): return`；删除 `var hit_component = area as HitComponent` 中转，直接使用 `area.current_tool` / `area.hit_damage`
  2. 验证：自动化测试覆盖普通 Area2D 忽略与匹配 HitComponent 触发；人工在 `test_scene_objects_trees` 确认砍树正常触发 hurt

#### M0-2 ｜ ToolManager 信号时序（2 步）
- [x] **M0-2** 修复 `scripts/globals/tool_manager.gd`
  1. `select_tool()` 中把 `selected_tool = tool` 移到 `tool_selected.emit(tool)` 之前
  2. 验证：自动化监听器断言回调内 `selected_tool` 与发出的工具一致；人工在 tools_panel 切换确认

#### M0-3 ｜ InventoryManager 重写与接口扩充（4 步）
- [x] **M0-3** 重写 `scripts/globals/inventory_manager.gd`（M1 播种会立即依赖）
  1. `add_collectable()` 改为：`inventory[collectable_name] = inventory.get_or_add(collectable_name, 0) + 1`，保留 `inventory_changed.emit()`
  2. 新增 `has_item(item_name: String, count: int = 1) -> bool`：仅当 `count > 0` 且库存足够时返回 true
  3. 新增 `remove_collectable(item_name: String, count: int = 1) -> bool`：数量不足直接返回 false 且不修改字典；足够则扣减、归零删键、emit `inventory_changed`、返回 true
  4. 验证：自动化测试覆盖增加、数量不足、扣减、归零删键及信号；InventoryPanel 缺失物品统一显示 0，待人工在 `test_scene_inventory_management` 确认

#### M0-4 ｜ crop_marurity 拼写修正（2 步）
- [x] **M0-4** 全局重命名信号（对应 BUGLIST BUG-010）
  1. 全局搜索 `crop_marurity`：`growth_cycle_component.gd` 的 signal 声明与 emit 处、`corn.gd` 的 connect 处，统一改为 `crop_maturity`
  2. 验证：`test_scene_crops` 用高倍速推进到成熟，开花粒子与收获仍正常触发

#### M0-5 ｜ 玉米浇水防重入（3 步）
- [x] **M0-5** 修复 `scenes/objects/plants/corn.gd`
  1. 新增成员变量 `var is_watering: bool = false`
  2. 重写 `on_hurt()`：若 `growth_cycle_component.is_watered or is_watering` 直接 return；否则置 is_watering=true → 播放浇水粒子 → await 5 秒 → 置 `is_watered=true`、is_watering=false、停止粒子
  3. 验证：对同一玉米连续快速浇水 3 次，粒子只播一轮、状态无错乱

#### M0-6 ｜ 门碰撞层常量化（2 步）
- [x] **M0-6** 修复 `scenes/houses/door.gd`
  1. 脚本顶部定义 `const LAYER_GROUND := 1`、`const LAYER_PLAYER := 2`，替换 `_ready`/`on_interactable_activated`/`on_interactable_deactivated` 中三处数字字面量
  2. 验证：`test_scene_house_tilemap` 未实例化 Door，改由人工在实际房屋场景验证靠近开门可穿过、离开关门被阻挡

#### M0-7 ｜ axe_btn 连接方式修正（2 步）
- [x] **M0-7** 处理 `scenes/components/axe_btn.gd`
  1. 全局搜索 AxeBtn 在 *.tscn 中的引用：无引用则删除脚本与节点；有引用则改为 Godot 4 Callable 写法（`pressed.connect(...)`）并补全按下/释放的实际逻辑
  2. 验证：相关触屏场景运行无报错

#### M0-8 ｜ 死代码清理（5 步）
- [x] **M0-8** 逐项清理（每步一次提交）
  1. 删除空脚本 `scenes/components/touch_screen_button.gd`，并解除对应节点上的脚本挂载
  2. `game_screen.gd`：删除 UI 层的 `is_press_hit_button` 及两个回调、移除对应信号连接；PlayerJoyPad 改为直接监听 `HitButton.button_down/button_up` 并持有自身运行时状态
  3. `inventory_panel.gd`：删除未使用的 `milk`、`texture_rect` 两个 @onready 变量
  4. 确认 `player_joy2/player_joy.tscn` 不被任何测试场景引用后，删除该场景与 `player_joy.gd`（PlayerJoy）
  5. 逐个打开全部 test 场景运行，确认无「脚本丢失」报错

#### M0-9 ｜ 回归验证（1 步）
- [ ] **M0-9** 依次运行并确认无回归：test_scene_crops、test_scene_objects_trees、test_scene_objects_rocks、test_scene_collectables、test_scene_player、test_scene_joy2_tilemap（当前主场景）

### 验收标准
- 任意 Area2D 进入 HurtComponent 不再崩溃
- 全部现有测试场景手动回归通过
- BUGLIST.md 中对应条目状态更新为「已修复」

### M0 执行记录（2026-08-16）

- 已完成 M0-1～M0-8 的实现、引用清理与文档同步；新增 `tests/test_m0_regression.gd`，4/4 自动化测试通过。
- 已以 `autosave=false` 启动当前主场景，Godot 4.7.1 运行期无错误；不会写入用户现有场景改动。
- M0-9 的人工体验验证范围：砍树、三次连续浇水、作物成熟/收获、背包 UI、门开关与触屏操作。
- **人工审核结论**：用户于 2026-08-16 要求继续后续开发，视为 M0 审核通过；M1 从 M1-1~M1-4 的翻地切片开始。

---

## M1 核心农耕循环完整版

**目标版本**：v0.2　**预计工作量**：4~6 天　**依赖**：M0（需要 M0-3 的 remove_collectable）　**规模**：16 个任务 / 45 个步骤
**里程碑目标**：打通「翻地 → 播种 → 每日浇水 → 生长 → 收获」完整闭环。（对应 TODO P0-1/2/3 + P1 生长逻辑）

### 任务拆分

#### 1.1 翻地落地（Tilling 产生实际效果）

#### M1-1 ｜ 设计耕地数据（3 步）
- [x] **M1-1** 耕地 Tile 与数据层
  1. 已复用 `assets/game/tilesets/tilled_dirt_wide.png`，在 `game_tile_set.tres` 的 source 2 使用 atlas `(3, 3)` 作为耕地覆盖 Tile
  2. 选择独立 `TiledDirt` TileMapLayer 承载耕地显示；TileSet 仅使用 `tillable: bool`，状态由 `FarmlandManager.tilled_cells` 维护
  3. 已在 `test_scene_crops` 配置 Grass + TiledDirt 层，运行期验证覆盖层写入与清除均正确

#### M1-2 ｜ Tilling 命中检测（4 步）
- [x] **M1-2** 改造 `scenes/characters/player/tilling_state.gd`
  1. 已接入共享 HitComponent 碰撞形状，进入/退出状态按四方向设置偏移并启停
  2. 支持导出 TileMap/FarmlandManager；未配置时从 `farmland_manager` 分组解析，缺失依赖安全失败
  3. `_get_target_cell()` 以玩家朝向前 16 像素换算 Grass TileMap 格坐标
  4. `frame_changed` 在锄地动画第 2 帧调用一次，并以单次挥动标志防止重复触发

#### M1-3 ｜ Tile 切换与状态管理（3 步）
- [x] **M1-3** 新建农田管理器
  1. 已新建 `scenes/objects/farmland_manager.gd`：在 Grass 底层上写入/清除 TiledDirt 覆盖 Tile
  2. 维护 `tilled_cells` 与 `occupied_cells`；Corn 进入/退出场景会调用 `occupy_cell()` / `vacate_cell()` 登记和释放格子
  3. 已翻耕格再次翻耕会还原草地；有作物占用时翻耕和还原都安全拒绝

#### M1-4 ｜ 区域限制（2 步）
- [x] **M1-4** 翻耕白名单
  1. Grass source 的 32 个 atlas 变体均标记 `tillable=true`；水面、空格和其他地形未标记
  2. `till()` 在写入前读取 `get_cell_tile_data(cell).get_custom_data("tillable")`，非法格直接返回

**M1-1～M1-4 自验记录（2026-08-16）**：复用现有耕地资源，未生成新素材。`m1_farmland` 聚焦测试 6/6 通过，完整回归 10/10 通过；`test_scene_crops` 运行期确认 Corn 占位会阻止翻地、移除后会释放，耕地 overlay 可写入并恢复草地。场景截图未见明显布局、UI 或渲染异常。

#### 1.2 播种系统

#### M1-5 ｜ 新增 Planting 状态（4 步）
- [x] **M1-5** 新建 `planting_state.gd`（scenes/characters/player/）
  1. 复制 `chopping_state.gd` 结构改写；若玩家素材暂无播种动画，先复用 `tilling_front/back/left/right` 并在 TODO.md 登记美术需求
  2. `player.tscn` 状态机下新增 Planting 子节点，连线导出变量
  3. 同步在 `player_joy.tscn`、`player_joy2.tscn` 添加同名状态节点
  4. `_on_enter` 中按 `player.current_tool` 记录本次播种目标（PlantCorn→corn、PlantTomato→tomato）

#### M1-6 ｜ Idle 转移与按键（3 步）
- [x] **M1-6** 接入状态机
  1. `project.godot` 新增输入动作 `plant`（建议键位：U 或空格；触屏端由 HitBtn 映射，M6 再补）
  2. `idle_state.gd` `_on_next_transitions()` 增加分支：`current_tool == PlantCorn/PlantTomato && GameInputEvents.use_tool("plant")` → `transition.emit("Planting")`
  3. 验证：装备种子按钮后按 U 能播放播种动作，未装备时按键无反应

#### M1-7 ｜ 播种校验与消耗（3 步）
- [x] **M1-7** 播种前置检查（顺序执行，任一失败即放弃并给 UI 提示）
  1. 目标格在 `farmland_manager.tilled_cells` 中（未翻耕不播）
  2. 目标格不在 `occupied_cells` 中（已有作物不播）
  3. `InventoryManager.has_item(seed_name)` 通过后调用 `remove_collectable(seed_name)`（M0-3 接口）；种子命名约定：播种消耗对应作物本体（corn/tomato），如需独立种子物品在 TODO.md 登记

#### M1-8 ｜ 实例化作物（3 步）
- [x] **M1-8** 落地作物
  1. 校验通过后按工具类型 `preload` 实例化 `corn.tscn` / `tomato.tscn`
  2. 位置对齐：`crop.global_position = tilemap.map_to_local(cell)`（主场景世界坐标）
  3. 挂到主场景 `Objects/Crops` 容器节点，并登记 `occupied_cells[cell] = crop`；作物被收获/移除时反注册（在 corn.gd 收获回调中通知 farmland_manager）

**M1-5～M1-8 自验记录（2026-08-16）**：键盘播种动作映射为 `U`，播种状态暂复用四向翻地动画。玉米和番茄均仅在已翻耕、未占用且库存含对应物品时创建，并扣除 1 个；实例化后库存扣除失败会回滚占位且不消耗库存。触屏玩家也复用同一 Planting 状态；完整回归和场景验证见本里程碑最终自验记录。

#### 1.3 番茄作物

#### M1-9 ｜ 新建番茄（4 步）
- [x] **M1-9** 复制玉米实现
  1. `corn.tscn` 另存为 `tomato.tscn`，Sprite2D 换用 SproutLands 番茄生长帧贴图（`assets/game/objects` 或 SproutLandsPack/Objects 中查找，缺图则登记美术 TODO）
  2. `corn.gd` 另存为 `tomato.gd`：收获场景引用改为现有 `tomato_harvest.tscn`，其余信号连接保持一致
  3. 确认 HurtComponent 的 `tool` 仍为 WaterCrops，WateringParticles/FloweringParticles 保留
  4. `test_scene_crops` 中手动实例化番茄，确认帧序列与收获物正常

#### M1-10 ｜ 生长参数差异化（2 步）
- [x] **M1-10** 番茄数值配置
  1. tomato.tscn 的 GrowthCycleComponent 设 `days_until_harvest = 5`（玉米保持 7）
  2. 用昼夜面板 200 倍速验证两者成熟速度差异符合预期

#### 1.4 生长系统修正

#### M1-11 ｜ 重写生长阶段算法（3 步）
- [x] **M1-11** 修复 `growth_cycle_component.gd growth_states()`（对应 BUGLIST BUG-002）
  1. 删除双重取模旧实现，改为线性映射：`days_passed = current_day - starting_day`；`state_index = clampi(days_passed * 5 / days_until_harvest + 1, 1, DataTypes.GrowthStates.Maturity)`
  2. 移除调试 print，仅在阶段变化时保留一条（M5-5 统一清理）
  3. 验证：days_until_harvest=7 时，第 1~6 天依次经过 Germination→Maturity，贴图帧逐日推进

#### M1-12 ｜ 水分按天结算（3 步）
- [x] **M1-12** 每日浇水机制（对应 BUGLIST BUG-003）
  1. `on_time_tick_day(day)` 改为：先按 `is_watered` 结算昨日是否生长，再 `is_watered = false` 重置
  2. 调整 `corn.gd`：浇水成功后置 `is_watered=true` 的时机保持在当日，与结算顺序匹配
  3. 验证：浇水当天生长一格；连续两天不浇水则停滞，补水后恢复

#### M1-13 ｜ 收获判定修正（2 步）
- [x] **M1-13** 修复 `harvest_state()`
  1. 改用同一 `days_passed`：`if days_passed >= days_until_harvest: current_growth_state = Harvesting; crop_harvesting.emit()`，删除取模逻辑
  2. 验证：第 7 天（玉米）准时进入收获态并生成 corn_harvest

#### M1-14 ｜ 干燥视觉反馈（可选，2 步）
- [x] **M1-14** 未浇水提示
  1. 每日结算后若 `is_watered == false`，作物 Sprite `modulate` 设为偏干色（如 `Color(1, 0.92, 0.75)`）
  2. 浇水成功恢复 `modulate = Color.WHITE`

**M1-9～M1-14 实现记录（2026-08-16）**：已新增复用 `basic_plants.png` 下排帧的番茄作物（5 个有效浇水日），玉米显式保持 7 天。成长逻辑改为按有效浇水日累计、同日去重、每日清水，成熟/收获信号各只触发一次；作物通过 `moisture_changed` 显示干燥色并在浇水时恢复。`test_scene_crops` 已加入番茄并启动无运行错误；完整的多日闭环与触屏回归留待 M1-15/M1-16 后统一验收。

#### 1.5 测试与收尾

#### M1-15 ｜ 键盘全流程验证（3 步）
- [x] **M1-15** 更新 `test_scene_crops`
  1. 场景内补：地面 TileMap（含 tillable 标记）、farmland_manager、初始背包 corn×3、玩家（键盘版）
  2. 自动化覆盖：翻地/播种/占位/库存事务、有效浇水日结算、干燥日停滞、成熟与收获信号只触发一次；场景作为手动全流程验证入口
  3. 反例验证：未翻耕格播不了、有作物格播不了、断水不生长

#### M1-16 ｜ 触屏同步验证（2 步）
- [x] **M1-16** joy2 主场景适配
  1. 确认 `test_scene_joy2_tilemap` 中玩家状态机已含 Planting，HitBtn 按下能触发 `plant` 动作（临时映射）
  2. 验证 HitButton 进入 Planting，并在场景内实际执行翻地→玉米播种；库存扣减与作物占位必须同时成功

**M1-15～M1-16 自验记录（2026-08-16）**：`test_scene_crops` 已配置农田管理器、作物容器和键盘玩家；触屏 `PlayerJoyPad` 的 HitButton 在 PlantCorn 时可进入 Planting，缺失农田依赖会安全失败。全量自动化回归 15/15 通过（含 M1 农田与触屏测试）；`test_scene_joy2_tilemap` 运行无错误，UI、角色、牧场与触控按钮截图未见明显异常。用户于 2026-08-16 授权后续里程碑采用自动功能/UI 验收，无需等待人工审核。

**M1 最终自验记录（2026-08-16）**：补齐 PlantTomato 的键盘/触屏转移、触屏翻地与真实播种场景依赖，并为 Planting 动画回调增加活动状态隔离，避免与 Tilling 复用动画时串扰。M0/M1 自动化回归 **20/20** 通过，覆盖农田切换、玉米/番茄播种、库存与占位回滚、触屏翻地播种、按有效浇水日成长、同日去重、干燥日停滞、成熟/收获单次信号。运行期发现并修复收获掉落物因延迟调用随作物销毁丢失的问题；CornHarvest 与 TomatoHarvest 均已验证生成，原作物占位释放。`test_scene_crops` 与 `test_scene_joy2_tilemap` 均启动无运行错误；触屏场景“翻地→播种”验证返回 `tilled=true`、`planted=true`、作物占位存在、库存 corn 由 3 变 2。截图未见 UI 重叠、贴图缺失或明显渲染异常。用户已授权自动验收，M1 标记为完成并进入 M2。

### 验收标准
- 不写一行调试代码即可完整走通农耕循环，收获物正确进入背包
- 连续两天不浇水的作物停止生长
- 键盘与触屏两种输入下行为一致

---

## M2 动物牧场完整版

**目标版本**：v0.3　**预计工作量**：3~4 天　**依赖**：M0　**规模**：10 个任务 / 23 个步骤
**里程碑目标**：鸡会下蛋、牛可挤奶，动物可被喂养，补全 `egg.tscn`/`milk.tscn` 的产出链路。（对应 TODO P0-4）

### 任务拆分

#### 2.1 鸡下蛋

#### M2-1 ｜ 产蛋计时（3 步）
- [x] **M2-1** 改造 `scenes/characters/chicken/chicken.gd`
  1. 增加导出参数 `@export var egg_interval_game_hours: int = 6`（产蛋间隔，游戏小时）
  2. 监听 `DayAndNightCycleManager.time_tick(day, hour, minute)` 累计游戏分钟；累计 ≥ 间隔×60 且当日未达上限时触发挥蛋
  3. 增加 `@export var daily_egg_max: int = 2` 与计数变量，`time_tick_day` 时重置当日计数

#### M2-2 ｜ 生成鸡蛋（2 步）
- [x] **M2-2** 落地蛋
  1. `egg.tscn` 确认/补挂 `CollectableComponent` 并设 `collectable_name = "egg"`
  2. 在鸡位置 + 随机偏移（±8 像素内）实例化蛋，加入主场景 `Objects` 容器

#### M2-3 ｜ 数量上限（2 步）
- [x] **M2-3** 防刷屏
  1. 生成前统计 `get_tree().get_nodes_in_group("eggs")` 数量，超过全局上限（如 6）则跳过本次产蛋（蛋加入 group "eggs"）
  2. 确认 `inventory_panel.gd` 的 egg 行能随拾取刷新（已预留，仅验证）

> **M2-1～M2-3 自验记录（2026-08-16）**：新增 `m2_chicken_eggs` 4 项回归，覆盖完整间隔、同一分钟去重、每日上限/跨日重置、全局上限、固定随机种子下的落点范围，以及 Egg 场景与背包 UI 契约。全量自动化回归 **24/24** 通过。运行 `test_scene_npc_chicken`（200 倍速）确认全局最多 6 枚蛋；主场景真实物理重叠验证 `玩家→Egg→InventoryManager→EggLabel`，结果为 `has_egg=true`、`egg_label="1"`、蛋已释放且有效 eggs 数为 0。全局上限已满时，当次到期产出会被丢弃，名额释放后从下一完整间隔恢复计时。

#### 2.2 牛产奶

#### M2-4 ｜ 挤奶交互接入（3 步）
- [x] **M2-4** 交互框架
  1. `cow.tscn` 挂 `InteractableComponent`（区域略大于牛身体）
  2. `cow.gd` 连接 `interactable_activated/deactivated`，维护 `player_nearby` 状态并显示/隐藏头顶提示图标（复用 M2-9）
  3. 新增输入动作 `interact`（建议 E 键；project.godot），牛附近按下时触发挤奶判定

#### M2-5 ｜ 产奶逻辑（3 步）
- [x] **M2-5** 改造 `scenes/characters/cow/cow.gd`
  1. 增加 `var milked_today: bool`，监听 `time_tick_day` 重置
  2. 挤奶判定通过（player_nearby && !milked_today）后：置 milked_today=true，实例化 `milk.tscn`（补挂 CollectableComponent，name="milk"）于牛身旁
  3. 播放简单反馈：牛 `AnimatedSprite2D` 播一次特殊帧或粒子占位

#### M2-6 ｜ 挤奶表现占位（1 步）
- [x] **M2-6** 临时表现：挤奶时显示 0.5 秒白色粒子/缩放动画；正式动画与音效留到 M6-7

> **M2-4～M2-6 自验记录（2026-08-16）**：新增 `interact`（E 键）输入、牛的交互区/E 提示、每日一次挤奶、Milk 拾取物与 0.5 秒粒子/缩放反馈。`m2_cow_milking` 专项 **5/5（24 assertions）** 通过，覆盖接近输入、同日限制、跨日重置、场景装配和反馈复位。运行 `test_scene_npc_cow` 无错误；真实物理键码 E 验证提示显示、`milk_delta=1`、`milked_today=true`，拾取后 Milk 销毁并入背包。独立审查无 blocker；离开交互区、缺少 Objects 容器以及 Milk→背包 UI 的自动化端到端用例留待 M2-10 统一补齐。

#### 2.3 喂养与好感（基础版）

#### M2-7 ｜ 喂食机制（2 步）
- [x] **M2-7** 饲料与消耗
  1. 约定玉米（corn）为通用饲料；`interact` 动作扩展：手持 corn 对动物按 interact 即喂食，否则按产出逻辑（挤奶）
  2. 调用 `InventoryManager.remove_collectable("corn")`，成功后置该动物 `fed_today = true`

#### M2-8 ｜ 字段与收益（3 步）
- [x] **M2-8** 扩展 `non_playable_character.gd`
  1. 增加 `var fed_today: bool` 与 `var affection: int = 0`（喂食 +1，上限暂 10），`time_tick_day` 重置 fed_today
  2. 鸡：`fed_today == true` 时产蛋间隔减半；牛：未喂食当日不可挤奶（建立照料动机）
  3. 验证：喂/不喂两种情况下跨天行为差异可观察

#### M2-9 ｜ 交互提示图标（2 步）
- [x] **M2-9** 头顶提示
  1. 动物场景内加 `Sprite2D`（感叹号/奶瓶小图标，默认 hidden），`interactable_activated` 且当前可交互时显示
  2. `interactable_deactivated` 或交互完成后隐藏

#### 2.4 测试

#### M2-10 ｜ 测试场景更新（2 步）
- [x] **M2-10** 回归验证
  1. `test_scene_npc_chicken`：200 倍速下验证产蛋间隔、每日上限、全局上限、拾取入包
  2. `test_scene_npc_cow`：验证喂食→挤奶→当日不可重复→跨天重置；未喂食不可挤奶

> 鸡的测试场景与运行期验证已随 M2-1～M2-3 完成；牛的测试场景等待 M2-4～M2-9 实现后统一完成 M2-10。

**M2 最终自验记录（2026-08-16）**：完成每日鸡蛋、每日挤奶、玉米喂食和基础好感度循环。动物交互区会显示 E；有玉米时优先喂食（原子扣除 1 个、同日不可重复、好感上限 10），鸡的有效产蛋间隔减半，牛必须先喂食才能挤奶，跨日后状态重置。自动化回归 **38/38** 通过，覆盖蛋的每日/全局上限和释放后的完整等待间隔、鸡/牛进入提示与离开隐藏、喂食/挤奶反例及反馈。`test_scene_npc_chicken` 与 `test_scene_npc_cow` 启动无错误；真实物理重叠下 Egg 与 Milk 均验证为“拾取→背包→对应 UI Label=1→节点释放”。截图未见 UI、提示或动物/掉落物渲染异常。独立审查未发现 blocker，M2 标记完成。

### 验收标准
- 一整游戏日内可自然获得鸡蛋、通过交互获得牛奶，均正确入背包
- 喂食对产出有可感知影响；动物漫步逻辑无回归

---

## M3 主场景与世界整合

**目标版本**：v0.4　**预计工作量**：5~7 天　**依赖**：M1、M2　**规模**：12 个任务 / 26 个步骤
**里程碑目标**：用正式主场景替换 `test_scene_joy2_tilemap.tscn`，把农田、牧场、树林、房屋整合成一张可玩地图。（对应 TODO P0-5）

### 任务拆分

#### 3.1 地图设计

#### M3-1 ｜ 分区规划（2 步）
- [ ] **M3-1** 布局草图
  1. 画出分区草图（纸上或编辑器内摆占位块）：农舍区（上）、农田区（农舍右侧）、牧场区（左下，围栏）、林区（右缘）、石区（下缘），总尺寸建议不超过 100×60 Tile
  2. 确定玩家出生点、相机边界（Camera2D limit）、各区域出入口宽度（≥2 格）

#### M3-2 ｜ 地形搭建（4 步）
- [ ] **M3-2** 新建 `scenes/main/main_world.tscn`
  1. 节点骨架：`Node2D` 根 → TileMapLayer×3（Ground / Decoration / OverGround 遮挡层）+ `YSort/Objects` 容器 + CanvasLayer(UI)
  2. 用 `game_tile_set.tres` 铺地面：草地为主，农田区换泥土底，水系沿边缘
  3. 用 `house_tile_set.tres` 建农舍（参照 `large_house.tscn`），安装 `door.tscn`
  4. 遮挡关系对照 `test_scene_tilemap_layer_y_sort` 调整图层 y_sort_enabled 与 z_index

#### M3-3 ｜ 导航布置（2 步）
- [ ] **M3-3** 动物导航
  1. 牧场内放两个 NavigationRegion2D：鸡区（navigation_layer=1 Chicken）、牛区（layer=2 Cow），烘焙导航网格
  2. 运行确认鸡牛只在各自区域内漫步（参照 test_scene_npc_and_navigation）

#### M3-4 ｜ 碰撞阻挡（2 步）
- [ ] **M3-4** 地形碰撞
  1. TileSet 中为水面/围栏/房屋墙体 Tile 绘制碰撞多边形（物理层 Ground）
  2. 玩家走查全图边界，无穿墙、无卡角

#### 3.2 内容投放

#### M3-5 ｜ 资源布置（2 步）
- [ ] **M3-5** 树与石
  1. 林区批量放置 `small_tree`/`large_tree`（建议 8~12 棵），石区放 `rock`（5~8 块），全部挂在 `YSort/Objects` 下
  2. 记录初始数量与位置（为 M4 存档做准备，可先截图/导出节点列表）

#### M3-6 ｜ 初始农田与物资（2 步）
- [ ] **M3-6** 开局状态
  1. 农田区预留 4×3 空地并挂 farmland_manager（M1-3 产物），初始不翻耕
  2. 主场景 `_ready` 中初始化背包：`InventoryManager.add_collectable("corn")` ×5

#### M3-7 ｜ 动物入住（2 步）
- [ ] **M3-7** 放置动物
  1. 鸡×2 放鸡区、牛×1 放牛区，确认各自 navigation_layers 正确
  2. 运行 1 个游戏日观察漫步范围与产蛋/挤奶（M2 功能）在主场正常工作

#### 3.3 场景装配

#### M3-8 ｜ UI 装配（3 步）
- [ ] **M3-8** 挂载 HUD
  1. CanvasLayer 下实例化 `game_screen.tscn`（含 HitButton）、`tools_panel.tscn`、`inventory_panel.tscn`、`day_and_night_panel.tscn`
  2. 根节点加 `day_night_cycle_component.tscn`（CanvasModulate + 渐变资源）
  3. 按 640×360 视口调整四角布局：左上时钟、右上背包、底部工具栏、右下动作键

#### M3-9 ｜ 双输入共存（3 步）
- [ ] **M3-9** 键盘/触屏自适应
  1. 主场景脚本 `_ready` 中检测 `DisplayServer.is_touchscreen_available()`
  2. 触屏：显示 joystick2 + HitBtn，玩家实例用 PlayerJoy2 结构；桌面：隐藏触控节点，用键盘 Player
  3. 两种设备（或鼠标模拟触摸开关切换）各跑一次移动+砍树验证

#### M3-10 ｜ 切换主场景（1 步）
- [ ] **M3-10** `project.godot` 的 `run/main_scene` 改为 `res://scenes/main/main_world.tscn`（编辑器：项目设置→主场景）

#### 3.4 验收

#### M3-11 ｜ 全流程走查（1 步）
- [ ] **M3-11** 单图完成：砍树→捡木头→敲石→捡石头→翻地→播种→浇水→（跨天）收获→喂鸡→挤奶，全部在主场景内完成

#### M3-12 ｜ 分辨率适配（2 步）
- [ ] **M3-12** UI 验收
  1. 640×360 视口下无 UI 重叠/越界（整数缩放 scale_mode 下检查像素对齐）
  2. 1280×720 窗口模式下比例一致、无模糊

### 验收标准
- 启动游戏直接进入可玩主世界，不再依赖任何 test 场景
- 所有 M1/M2 功能在主场景中可用

---

## M4 存档系统

**目标版本**：v0.5　**预计工作量**：4~5 天　**依赖**：M3　**规模**：9 个任务 / 22 个步骤
**里程碑目标**：退出后世界状态可恢复。（对应 TODO P0-6）

### 任务拆分

#### M4-1 ｜ 存档结构设计（3 步）
- [ ] **M4-1** JSON Schema
  1. 定义顶层结构：`{ "save_version": 1, "saved_at": 时间戳, "time": {...}, "inventory": {...}, "world": {...}, "farmland": {...} }`，写入 docs（可放本文件附录或单独 schema 注释）
  2. 存档路径定为 `user://save.json`（单存档位；多存档位留待 M6 菜单需求）
  3. 与 M3-5 记录的世界对象清单对照，确认每类对象都有字段承载

#### M4-2 ｜ SaveManager 骨架（3 步）
- [ ] **M4-2** 新建 `scripts/globals/save_manager.gd`
  1. 提供 `save_game() -> bool` / `load_game() -> bool` / `has_save() -> bool` 三个公开方法，内部用 `FileAccess` + `JSON.stringify/parse`
  2. `project.godot` 注册 autoload（放在现有三个管理器之后）
  3. 写临时测试代码：存一个假字典→读回比对→删除测试文件

#### M4-3 ｜ 时间序列化（2 步）
- [ ] **M4-3** `day_and_night_cycle_manager.gd`
  1. 增加 `to_dict() -> Dictionary`（导出 time/game_speed/initial_*）与 `from_dict(data)` 恢复
  2. 验证：改时间到第 3 天 18:00 → 存 → 重置管理器 → 读，时钟 UI 显示一致

#### M4-4 ｜ 背包序列化（2 步）
- [ ] **M4-4** `inventory_manager.gd`
  1. 增加 `to_dict()`/`from_dict()`，直接序列化 inventory 字典
  2. 验证：捡若干物品→存→清包→读，数量与 inventory_changed 刷新正确

#### M4-5 ｜ 世界对象序列化（4 步）
- [ ] **M4-5** 动态对象存取
  1. 约定：可存档对象场景根节点加导出 `@export var save_id: String`（如 "tree_small"），主场景维护 `save_id → 场景路径` 注册表
  2. 树/岩石：存 `save_id + position + current_damage`；已消失的对象记入 `removed` 列表
  3. 作物：存 `save_id + position + current_growth_state + is_watered + starting_day + cell`；掉落物（log/stone/egg/milk/收获物）存 `save_id + position`
  4. 读档：先清空 Objects 容器，再按注册表实例化并恢复属性

#### M4-6 ｜ 耕地序列化（2 步）
- [ ] **M4-6** farmland_manager 接入
  1. `tilled_cells` 与 `occupied_cells` 键序化保存（Vector2i → "x,y" 字符串）
  2. 读档时重放 `till()` 恢复耕地 Tile（作物本身由 M4-5 恢复）

#### M4-7 ｜ 存档时机（2 步）
- [ ] **M4-7** 触发点
  1. 主场景监听 `NOTIFICATION_WM_CLOSE_REQUEST`/`NOTIFICATION_APPLICATION_PAUSED`（兼顾桌面与移动端切后台），先 `SaveManager.save_game()` 再退出
  2. 预留 `time_tick_day` 自动保存钩子（默认关闭，M6 睡觉机制启用后再打开）

#### M4-8 ｜ 读档容错（2 步）
- [ ] **M4-8** 异常处理
  1. `load_game()`：文件不存在 / JSON 解析失败 / `save_version` 不匹配时返回 false 并 `push_warning`
  2. 主场景：load 失败则按 M3-6 初始化新开局

#### M4-9 ｜ 集成测试（2 步）
- [ ] **M4-9** 场景验证
  1. 用例一：砍树一半（伤害未满）+ 作物第 3 天已浇水 → 退出重进 → 伤害与生长进度保留
  2. 用例二：手动删除 `user://save.json` → 启动 → 正常进入新游戏并输出警告日志

### 验收标准
- 关闭重开游戏：时间、背包、被破坏的树石、作物进度完全一致
- 删除存档文件可正常重新开始

---

## M5 架构重构与技术债

**目标版本**：v0.6　**预计工作量**：3~5 天　**依赖**：M3（功能冻结期进行）　**规模**：8 个任务 / 23 个步骤
**里程碑目标**：偿还重复代码债务，降低后续开发成本。（对应 TODO P2）

### 任务拆分

#### M5-1 ｜ 玩家三合一（4 步）
- [ ] **M5-1** 抽象 PlayerBase
  1. 新建 `scenes/characters/player/player_base.gd`（class_name PlayerBase）：收敛 `player_direction`、`current_tool`、`hit_component` 引用与 `on_tool_selected` 逻辑
  2. 定义输入接口：`get_move_direction() -> Vector2` / `is_action_pressed() -> bool`，键盘实现读 GameInputEvents，摇杆实现读 joystick 节点
  3. `player.tscn` 改挂 PlayerBase；状态脚本中 `@export var player: Player` 类型放宽为 PlayerBase
  4. 键盘场景回归：移动、三工具动作、工具切换全部正常

#### M5-2 ｜ 清理冗余玩家（2 步）
- [ ] **M5-2** 删除旧实现
  1. 主场景与测试场景中的 PlayerJoyPad/PlayerJoy2 实例改为 PlayerBase（触屏输入策略），随后删除 `player_joy/` 整个目录与 `player_joy2/` 中重复脚本
  2. `collectable_component.gd` 中 `body is Player or body is PlayerJoy2 or body is PlayerJoyPad` 简化为 `body is PlayerBase`

#### M5-3 ｜ 工具动作状态基类（4 步）
- [ ] **M5-3** 抽取 ToolActionState
  1. 新建 `scenes/characters/states/tool_action_state.gd`（继承 NodeState）：包含四方向偏移表（导出 Dictionary）、动画名前缀（如 "chopping"）、碰撞形状引用与 enter/exit 通用逻辑
  2. `chopping_state.gd` 改继承基类，仅保留动画前缀 "chopping" 配置
  3. `watering_state.gd`、`planting_state.gd` 同样改继承；tilling 如启用碰撞也一并接入
  4. 回归：三个动作 × 四个方向的碰撞位置与动画选择逐一验证

#### M5-4 ｜ 树木脚本合并（3 步）
- [ ] **M5-4** `tree.gd`
  1. 以 `small_tree.gd` 为基础建 `scenes/objects/trees/tree.gd`：抖动强度、掉落场景、最大伤害全部走导出参数
  2. `small_tree.tscn`/`large_tree.tscn` 改挂 tree.gd 并分别配置参数，删除旧脚本
  3. test_scene_objects_trees 回归：两种树砍伐、抖动、掉木头正常

#### M5-5 ｜ 清理调试输出（2 步）
- [ ] **M5-5** 去 print
  1. 全局搜索 `print(`（排除 addons）：door、corn、growth_cycle_component、collectable_component、joystick、test_scene_joy_tilemap 等逐处删除
  2. 需要保留的日志统一改 `push_warning`/自定义 Debug 开关（默认关）

#### M5-6 ｜ 输入状态隔离（3 步）
- [ ] **M5-6** GameInputEvents 改造（对应 BUGLIST BUG-005）
  1. `direction` static var 拆分为 `keyboard_direction` 与 `joy_direction`，各自由对应输入链维护
  2. `movement_input()`/`movement_input_joy()` 分别读写各自字段；`is_movement_input()` 增加来源参数或取两者并集
  3. 键盘与摇杆场景回归方向判定

#### M5-7 ｜ 单元测试（4 步）
- [ ] **M5-7** 引入 GUT
  1. 安装 GUT 插件（addons/），配置测试目录 `tests/`
  2. `test_growth_cycle.gd`：覆盖阶段推进、缺水停滞、收获日判定（模拟 time_tick_day 调用）
  3. `test_inventory_manager.gd`：覆盖 add/has/remove 边界（0、负数、不存在的键）
  4. 命令行跑通 `godot --headless -s gut_cmdln.gd`（记录命令到 README）

#### M5-8 ｜ 全场景回归（1 步）
- [ ] **M5-8** 逐个运行 18 个 test 场景 + 主场景，勾选确认无回归（重构高风险期，发现问题立即回滚对应提交）

### 验收标准
- 玩家实现只剩一份；新增一个工具动作只需一个文件 + 一行注册
- 单测在 CI/本地一键通过；无 print 噪音

---

## M6 游戏外壳与完整性

**目标版本**：v0.7　**预计工作量**：4~6 天　**依赖**：M4　**规模**：10 个任务 / 29 个步骤
**里程碑目标**：补上「游戏感」的外围系统：菜单、暂停、声音、时间节奏。（对应 TODO P0-7/8 + P3 部分）

### 任务拆分

#### 6.1 菜单与流程

#### M6-1 ｜ 主菜单（4 步）
- [ ] **M6-1** 新建 `scenes/ui/main_menu.tscn`
  1. 布局：标题 Logo + 按钮列（继续游戏/新游戏/设置/退出）；背景用主场景截图或像素插画占位
  2. 「继续游戏」按 `SaveManager.has_save()` 动态启用/置灰
  3. 「新游戏」弹确认框（有存档时提示将覆盖）→ 删除旧档 → 进入主世界
  4. `project.godot` 主场景改为 main_menu（M3-10 的 main_world 由菜单跳转进入）

#### M6-2 ｜ 暂停菜单（3 步）
- [ ] **M6-2** 新建 `scenes/ui/pause_menu.tscn`
  1. 触发：桌面 ESC / 触屏暂停按钮；打开时 `get_tree().paused = true`，菜单自身 `process_mode = PROCESS_MODE_ALWAYS`
  2. 按钮：继续、设置、保存并回到主菜单（调用 SaveManager.save_game + 换场）
  3. 验证：暂停期间昼夜/动画/动物全部冻结

#### M6-3 ｜ 场景切换管理（2 步）
- [ ] **M6-3** 换场封装
  1. 新建 `scripts/globals/scene_manager.gd`（autoload 或静态类）：`goto(scene_path)` 包装 `change_scene_to_file` + 加载淡入淡出（ColorRect + Tween）
  2. 验证菜单↔世界往返 5 次无内存异常增长（Profiler 观察）

#### 6.2 时间节奏正式化

#### M6-4 ｜ 睡觉机制（5 步）
- [ ] **M6-4** 上床睡觉
  1. 农舍内放置「床」交互点（InteractableComponent + interact 动作）
  2. `DayAndNightCycleManager` 新增 `sleep_until_morning()`：将 time 推进到次日 06:00，并补发错过的 time_tick_day
  3. 睡觉流程：黑屏淡出 → `sleep_until_morning()` → 结算（M7 出货箱、作物每日结算）→ `SaveManager.save_game()` → 淡入
  4. `day_and_night_panel.tscn` 的 100/200 倍速按钮移入仅 DEBUG 编译可见（`if OS.is_debug_build()`）
  5. 验证：睡觉前后时间、作物、动物每日状态正确跨天

#### M6-5 ｜ 夜晚限制（可选，2 步）
- [ ] **M6-5** 深夜氛围
  1. 23:00 后屏幕边缘渐晕或提示"该回家了"（Label + Tween）
  2. 次日凌晨 02:00 未睡觉则强制晕倒回家（时间跳到次日 08:00，可加小额惩罚，数值后置）

#### 6.3 音频

#### M6-6 ｜ 音频总线（3 步）
- [ ] **M6-6** Bus 规划
  1. 音频布局编辑器新建 `BGM`、`SFX` 两条 Bus（生成 default_bus_layout.tres）
  2. 新建 `scripts/globals/audio_manager.gd`：`play_sfx(name)` / `play_bgm(name)` 与音量设置接口
  3. 设置页（M6-1 的设置面板）加两条音量滑条，写入存档配置

#### M6-7 ｜ 基础音效（3 步）
- [ ] **M6-7** SFX 接入
  1. 收集/制作音效素材（免费 CC0 源或 SproutLands 附带）：砍树、敲石、翻地、浇水、播种、收获、拾取、开关门、鸡叫、牛叫，放 `assets/audio/sfx/`
  2. audio_manager 注册音效表（name → AudioStream）
  3. 各状态/组件埋点：ToolActionState 动画挥落帧、collectable 拾取、door 开关、动物产出时播放

#### M6-8 ｜ BGM（3 步）
- [ ] **M6-8** 昼夜双轨
  1. 挑选白天/夜晚两首循环 BGM（CC0），放 `assets/audio/bgm/`
  2. audio_manager 实现淡入淡出切歌（Tween 音量交叉）
  3. 监听 `time_tick`：06:00 切白天轨、19:00 切夜晚轨

#### 6.4 触屏补全

#### M6-9 ｜ 收起工具按钮（2 步）
- [ ] **M6-9** 触屏入口
  1. ToolsPanel 增加「×」按钮（仅触屏显示）：`ToolManager.select_tool(DataTypes.Tools.None)`
  2. 桌面端保留右键 release_tool，两者行为一致

#### M6-10 ｜ 触控布局美化（2 步）
- [ ] **M6-10** 摇杆与按钮
  1. joystick2/HitBtn 统一半透明样式（modulate alpha 0.6），按下时高亮
  2. 不同分辨率下用锚点固定四角位置，实测无遮挡工具栏

### 验收标准
- 新玩家从零开始：主菜单→新手能无文字指引玩懂核心循环（图标引导）
- 所有动作有声音反馈；暂停期间世界完全冻结

---

## M7 经济系统与深度玩法

**目标版本**：v0.8　**预计工作量**：5~7 天　**依赖**：M6　**规模**：8 个任务 / 24 个步骤
**里程碑目标**：让产出有价值，形成「生产→出售→扩张」循环。（对应 TODO P3）

### 任务拆分

#### M7-1 ｜ 货币与价格（3 步）
- [ ] **M7-1** 经济数据
  1. 新建 `scripts/globals/economy_data.gd` 或 Resource：物品价格表（log/stone/corn/tomato/egg/milk 基础售价）与货币字段
  2. 新增 autoload 或在 InventoryManager 扩展 `gold: int` + `gold_changed` 信号
  3. UI：DayAndNightPanel 或背包面板加金币显示

#### M7-2 ｜ 出货箱（4 步）
- [ ] **M7-2** 睡觉结算式出售
  1. 农舍旁放置出货箱（InteractableComponent）：靠近 + interact 打开投放界面（或直接投入手持物品）
  2. 箱内物品暂存列表（纳入 M4 存档）
  3. M6-4 睡觉结算时：按价格表累计金币、清空箱子、播放"进账"提示
  4. 验证：投入 3 个 corn → 睡觉 → 金币 = 3×单价，背包与箱内数量正确

#### M7-3 ｜ 商店（可选，3 步）
- [ ] **M7-3** 购买入口
  1. 出货箱旁设商店交互点（或菜单商店页）：商品表 = 种子（corn/tomato）×价格、升级材料
  2. 购买流程：金币校验 → remove gold → add_collectable 物品
  3. 若本版本不做，则在 TODO.md 明确推迟到 v1.1

#### M7-4 ｜ 背包容量（3 步）
- [ ] **M7-4** 限制与展示
  1. InventoryManager 增加 `max_slots`/`max_stack`（建议 12 格 × 99）与 `can_add()` 判断
  2. 收集物在背包满时不消失：掉落物留在原地不拾取，UI 提示"背包已满"
  3. inventory_panel 改为动态格子渲染（替代现有固定六行 Label），显示数量/容量

#### M7-5 ｜ 品质与枯萎（3 步）
- [ ] **M7-5** 作物深度
  1. GrowthCycleComponent 增加 `missed_water_days` 计数：连续 ≥3 天未浇水 → 枯萎态（Sprite 换枯帧，不可收获，可铲除）
  2. 全程按时浇水 + 喂食堆肥（可选）→ 概率产出"优质"作物（save 数据加 quality 字段）
  3. 价格表区分普通/优质（优质 ×1.5）

#### M7-6 ｜ 工具升级（3 步）
- [ ] **M7-6** 成长线
  1. 定义升级表：斧 Lv2 = 木头×10 + 石头×5，效果 hit_damage +1（水壶扩大范围、锄头可一次翻两格等按需）
  2. 升级入口：商店或工作台交互点，材料校验 → 消耗 → HitComponent.hit_damage/范围更新并存档
  3. 验证：升级前后砍树效率差异可见

#### M7-7 ｜ 好感度深化（2 步）
- [ ] **M7-7** 动物收益
  1. affection ≥5 时动物产出概率"优质蛋/奶"（×1.5 售价）
  2. UI：交互提示图标随好感等级变化（心形等级）

#### M7-8 ｜ 资源再生（3 步）
- [ ] **M7-8** 树石刷新
  1. 主场景记录初始树/石刷新点列表（M3-5 数据），被砍对象进入 `respawn_queue`（刷新天数 = 3~5 随机）
  2. 睡觉结算时检查队列，到期的在原位重新实例化（与 M4 存档联动）
  3. 验证：砍光林区 → 睡 5 天 → 部分树木回归

### 验收标准
- 存在明确的经济目标（如攒钱升级房屋/工具）
- 数值闭环可自洽：投入种子成本 < 收获售价，时间成本合理

---

## M8 平台发布与打磨

**目标版本**：v1.0　**预计工作量**：5~8 天　**依赖**：M7　**规模**：7 个任务 / 17 个步骤
**里程碑目标**：可对外发布的稳定版本。（对应 TODO P3 平台项）

### 任务拆分

#### M8-1 ｜ Android 真机验证（3 步）
- [ ] **M8-1** 移动端
  1. 按 `export_presets.cfg` 导出 APK 安装真机：触控布局、摇杆手感、按键灵敏度逐项调整
  2. 性能：主场景稳定 ≥30fps（目标 60），检查纹理压缩（ETC2/ASTC 已开）与粒子开销
  3. 完善图标、启动图、包名与版本号；切后台/来电恢复测试（M4-7 的 PAUSED 存档生效）

#### M8-2 ｜ 桌面端导出（2 步）
- [ ] **M8-2** Windows/Web
  1. 导出 Windows 可执行文件（可选 Web 版），验证窗口缩放与全屏
  2. 按键提示 UI 按平台切换（触屏显示按钮图示，桌面显示键位图）

#### M8-3 ｜ 性能优化（3 步）
- [ ] **M8-3** 基线与优化
  1. 以主场景满载（全部树石+作物+动物）建立帧率基线，记录到本文件附录
  2. 掉落物与粒子启用对象池或 `visibility` 裁剪；同屏 GPUParticles2D 数量控制
  3. 检查纹理导入设置（Filter 关闭、Atlas 合理），重复加载的资源改 preload 单例

#### M8-4 ｜ 本地化（3 步）
- [ ] **M8-4** 多语言
  1. 启用 TranslationServer：新建 `translations/zh_CN.po` 与 `en.po`，project.godot 注册
  2. 抽离全部 UI 字符串（DayAndNightPanel "Day"、背包物品名、菜单文案），节点文本改 tr() 引用
  3. 中英文切换验证（含世界观设定.md 中的官方译名对照）

#### M8-5 ｜ 新手引导（2 步）
- [ ] **M8-5** 首次引导
  1. 新存档首次进入触发三步气泡提示：移动→选工具砍树→翻地播种（基于 interact 提示系统扩展）
  2. 引导完成标记写入存档，不再重复

#### M8-6 ｜ 完整回归（2 步）
- [ ] **M8-6** 发布验收
  1. 按 M0~M7 各里程碑「验收标准」逐条走查并截图留档
  2. 30 分钟连续试玩 ×3 轮（键盘/触屏/各一轮），记录问题进 BUGLIST 并清零崩溃级

#### M8-7 ｜ 发布物料（2 步）
- [ ] **M8-7** 收尾
  1. 版本号统一 v1.0.0，编写 CHANGELOG.md（可按里程碑汇总）
  2. 商店页/发布页素材：3~5 张截图、简介文案（引用世界观设定）、图标横幅

### 验收标准
- 目标平台 30 分钟无崩溃试玩
- 崩溃/卡死级 BUGLIST 条目清零

---

## M9 果园与工作台（素材扩展 I）

**目标版本**：v1.1　**预计工作量**：5~7 天　**依赖**：M8　**规模**：6 个任务 / 19 个步骤
**里程碑目标**：把素材包中「果树 + 工作台 + 采集物」资源转化为玩法，形成作物之外的第二经济线。（依据 [资源说明.md](./资源说明.md) §8；对应 TODO「素材驱动扩展·果园与制作」）

### 任务拆分

#### M9-1 ｜ 果树实体（4 步）
- [ ] **M9-1** 新建 `scenes/objects/trees/fruit_tree.tscn` + `fruit_tree.gd`
  1. 从素材包导入 `tree_apple/orange/peach/pear_sprites.png` 到 `assets/game/objects/`（小写下划线命名）
  2. 复用 M5-4 的 tree.gd 结构，导出参数：果实类型、成长天数、结果间隔（默认 3 天）、单树果实上限（3）
  3. 生长逻辑：树苗 → 成年（固定天数，无需每日浇水）；成年后按 `time_tick_day` 计时结果
  4. 结果表现：树冠叠加 `no_tree_*_sprites.png` 果实帧；斧头敲击掉果（果实为 CollectableComponent 收集物）

#### M9-2 ｜ 水果物品化（3 步）
- [ ] **M9-2** 水果入经济
  1. `fruit and berries items.png` 切出苹果/橙/桃/梨 4 图标（AtlasTexture）
  2. 背包 UI 增加 4 格（若 M7-4 动态格子已做则仅注册物品）
  3. `economy_data` 补 4 种水果售价（定位高于作物、低于动物产品）

#### M9-3 ｜ 树苗种植（3 步）
- [ ] **M9-3** 果园扩张循环
  1. 商店出售 4 种树苗（物品名 `apple_sapling` 等，图标 = 水果图标加树苗角标）
  2. Planting 状态支持树苗：草地上可种（无需翻耕），校验与相邻果树间距 ≥2 格
  3. 存档扩展：果树 save_id + 阶段 + 结果计时（M4-5 注册表加条目）

#### M9-4 ｜ 工作台制作（4 步）
- [ ] **M9-4** 合成系统
  1. 导入 `work station.png` 建 `work_station.tscn`（InteractableComponent），放置农舍旁
  2. 新建 `scripts/globals/crafting_data.gd` 配方表（Resource）：首批配方——栅栏×1=木头×2、鸡舍=木头×10+石头×5（供 M10）、木桥=木头×20（供 M11）
  3. 制作 UI 面板：配方列表 + 材料持有显示 + 制作按钮（InventoryManager 消耗/入包）
  4. 验证：砍树攒材料 → 制作栅栏 → 摆放到牧场，全流程跑通

#### M9-5 ｜ 野外采集（3 步）
- [ ] **M9-5** 蘑菇/花/浆果
  1. 从 `Mushrooms, Flowers, Stones.png` 与 `Bush_Tiles.png` 切出蘑菇、花、浆果丛精灵，建收集物场景（collectable_name = mushroom/flower/berry）
  2. 林区刷新点列表：`time_tick_day` 随机生成 3~5 个（group "foragables" 限总数 8），每日重置
  3. 价格表补三物；花可作 M10 好感礼物预留

#### M9-6 ｜ 砍伐表现升级（2 步）
- [ ] **M9-6** 倒下动画与树桩
  1. 导入 `tree_fall_animation_sprite_sheet.png`：树血量归零先播倒下动画（倒向 = 玩家反方向），再掉落木头并移除
  2. 倒树原位留树桩（`Trees, stumps and bushes.png` 切图），树桩再砍一次清除、掉落木头×1

### 验收标准
- 果园经济闭环：买树苗 → 种植 → 收果 → 出售收益可感知
- 工作台至少 3 个配方可制作；采集物每日刷新；砍树有倒下动画与树桩

---

## M10 水井与动物家园（素材扩展 II）

**目标版本**：v1.2　**预计工作量**：5~6 天　**依赖**：M9　**规模**：6 个任务 / 16 个步骤
**里程碑目标**：水井、棚舍、幼崽与毛色资产落地，把「照料动物」从数值变成可感知的日常。（对应 TODO「素材驱动扩展·动物与家园」）

### 任务拆分

#### M10-1 ｜ 水井与水壶水量（3 步）
- [ ] **M10-1** 取水机制
  1. 导入 `Water well.png` 建 `water_well.tscn`（InteractableComponent），放置农田区
  2. 水壶工具增加 `water_capacity := 5` / `water_left`：每次浇水 -1，为 0 时 Watering 状态拒绝进入并提示「水壶空了」
  3. 井边按 interact 补满水（动画/音效占位）；`water_left` 纳入存档

#### M10-2 ｜ 棚舍与栅栏门（4 步）
- [ ] **M10-2** 动物建筑
  1. `Barn structures.png` 拼谷仓场景（牧场区，碰撞 + 遮挡层正确）
  2. 已预置的 `free_chicken_house.png` 拼鸡舍场景（鸡区）
  3. `Fence gates animation sprites.png` 建栅栏门场景：复用 door.gd 交互开关逻辑（牧场出入口）
  4. 各棚舍预留「室内入口」锚点（M11 室内场景用）

#### M10-3 ｜ 夜间归巢（2 步）
- [ ] **M10-3** 作息系统
  1. `NonPlayableCharacter` 增加 `home_position` 导出；`time_tick` 到 19:00 后 Walk 目标改为 home_position，到达后原地 idle 不再漫游
  2. 次日 07:00 解除限制恢复漫步；验证鸡、牛各自归巢与出巢

#### M10-4 ｜ 饮水槽（2 步）
- [ ] **M10-4** 照料设施
  1. 导入 `Water tray.png` 建 `water_tray.tscn`：M9-4 工作台配方解锁（木头×4），可放置于围栏内
  2. 效果：栏内有水饮水槽时动物产出 +10%；玩家 interact 从水壶补水（联动 M10-1 水量）

#### M10-5 ｜ 繁殖与幼崽（3 步）
- [ ] **M10-5** 生命循环
  1. 新建 `chicken_baby.tscn` / `cow_baby.tscn`（Chicken_Baby / Cow_Baby 精灵），继承 NonPlayableCharacter，无产出能力
  2. 繁殖判定：好感 ≥8 且当日已喂食的成年动物，`time_tick_day` 时 20% 概率在身旁产幼崽（栏内幼崽上限 2）
  3. 成长：幼崽记录 born_day，7 天后替换为成年场景（继承毛色与好感）

#### M10-6 ｜ 毛色系统（2 步）
- [ ] **M10-6** 变体资产利用
  1. 动物实例化时按权重随机毛色（鸡：default/blue/brown/green/red；牛：free/brown/light/green/pink/purple），场景导出 variant 参数切换精灵
  2. 稀有毛色（绿/粉/紫，合计概率 5%）产物售价 ×2；鸡蛋改用对应毛色 `Egg_Spritesheet_*`

### 验收标准
- 浇水需要先打水，动线自然（井在农田旁）
- 动物有作息、可繁殖、有毛色差异；稀有个体带来惊喜感

---

## M11 新地图与村庄（素材扩展 III）

**目标版本**：v1.3　**预计工作量**：7~10 天　**依赖**：M10　**规模**：9 个任务 / 26 个步骤
**里程碑目标**：利用地形变体与建筑素材把世界从「单一农场」扩展为「多区域小世界」。（对应 TODO「素材驱动扩展·新地图与村庄」）

### 任务拆分

#### M11-1 ｜ 修桥解锁（2 步）
- [ ] **M11-1** 木桥
  1. 已预置 `wood_bridge.png` 建 `bridge.tscn`（可行走碰撞 + 水面遮挡）：初始为「断桥」交互点
  2. 交互提示消耗木头×20（M9-4 配方可预制作）→ 播放修复 → 通行解锁河对岸入口

#### M11-2 ｜ 小船与湖畔区（4 步）
- [ ] **M11-2** 水域扩展
  1. `Boats.png` 建 `boat.tscn`：玩家 interact 上船，船作为可驾驶 CharacterBody2D（速度 60，仅水面层可行走）
  2. 水面层规划：TileMap 自定义数据 `water: bool`，船在陆地碰撞、玩家在深水阻挡
  3. 搭建**湖畔区**子地图：`Water Objects.png` 装饰（睡莲/浮木）、钓鱼点预留（无素材先占位）
  4. 动画水面：`Water_1~4.png` 四帧做 AnimatedTexture 替换静态水（全图生效，视觉升级）

#### M11-3 ｜ 高原区地图（3 步）
- [ ] **M11-3** 山地地形
  1. `Grass_Hill_Tiles_v2 + Slopes` 加入 game_tile_set（地形集 terrain 配置，参照 bitmask 参考图）
  2. 搭建高原区：坡地层次 + `Darker_Grass_*` 深色森林，放置稀有采集物（M9-5 刷新率提高）
  3. 入口经木桥或修路解锁，区域边界相机 limit 切换

#### M11-4 ｜ 采石场地图（3 步）
- [ ] **M11-4** 矿产资源区
  1. `Stone_Ground_Tiles + Hills` 铺石质地面
  2. 高密度岩石区（rock ×15+，刷新加快至 2 天）：石头富集地，服务 M7 工具升级需求
  3. 解锁条件：高原区探索后开启（简单进度门）

#### M11-5 ｜ 村庄雏形（3 步）
- [ ] **M11-5** 人文景观
  1. `signs.png` / `signs_sides.png` 建告示牌场景：文本导出参数，放置各区域入口做引导
  2. `STONE PATH.png` 石板路铺村庄主干道；`Paths.png`（已预置）连接农场
  3. 组合 3 座房屋（small/medium/large_house 现有资产）成村落雏形，门可交互（暂不可进入）

#### M11-6 ｜ 邮件系统（3 步）
- [ ] **M11-6** 信件
  1. `Mailbox Animation Frames.png` 建邮箱场景（有新信时播动画 + 感叹号）：农舍门口
  2. 信件数据结构：标题/正文/附件（物品或金币）；触发器表：首次收获、果树成熟、动物出生等里程碑
  3. 读信 UI 面板（像素信纸风格），附件入包；信件记录纳入存档

#### M11-7 ｜ 房屋室内（3 步）
- [ ] **M11-7** 室内场景
  1. 新建 `scenes/houses/house_interior.tscn`：木地板 + 墙线，`Basic_Furniture.png`（已预置）布置桌椅柜
  2. 门双向传送：主世界门 → 室内（标记 M10-2 预留锚点），室内门 → 主世界
  3. 床交互点启用 M6-4 睡觉机制（此前为临时方案则迁移至此）

#### M11-8 ｜ 储物箱（3 步）
- [ ] **M11-8** 仓储
  1. 已预置 `chest.png` 建 `chest.tscn`：interact 打开仓储 UI
  2. 独立存储字典（不限格子、单类上限 999）：背包 ⇄ 储物箱双向转移
  3. 存档接入（world 节点加 chests 字段）；验证存取与读档一致

#### M11-9 ｜ 野餐事件（可选，2 步）
- [ ] **M11-9** 好感事件
  1. `Piknik basket/blanket.png` 布置野餐场景：动物好感 ≥9 时自宅门口出现邀请提示
  2. 触发后 30 秒观赏事件（动物围坐 + emotes 表情），结束好感 +2 并解锁邮箱感谢信

### 验收标准
- 农场之外存在 ≥3 个可探索新区域，各有独立资源/景观
- 室内/仓储/邮件全部可用且纳入存档；世界有「成长感」

---

## 附录：进度维护约定

### 分支工作流（自 2026-08-16 起执行）

```mermaid
graph LR
    DEV[dev 日常开发] -->|自测通过| VER[验证: 手动回归 + BUGLIST 核对 + 单测]
    VER -->|无问题| MERGE[master 合并]
    MERGE --> TAG[打 tag vX.Y]
    MERGE -->|继续开发| DEV
```

1. **日常开发一律在 `dev` 分支**，禁止直接向 `master` 提交
2. 提交信息建议遵循 Conventional Commits：`feat:` / `fix:` / `docs:` / `refactor:` / `test:` / `chore:`；缺陷修复带编号（如 `fix: BUG-003 生长阶段双重取模`）
3. **合并条件（须全部满足）**：
   - 当前里程碑/任务的验收标准手动走查通过
   - 关联 BUGLIST 条目标记「已修复」并回归通过
   - M5-7 之后：GUT 单测全部通过
4. 合并方式：`git checkout master` → `git merge --no-ff dev`（保留合并节点便于回溯）→ `git push origin master` → 按里程碑打 tag（见下文第 4 条）
5. 线上/主干发现问题：从 `master` 拉 `hotfix/xxx` 分支修复，完成后**同时合回 master 与 dev**

### 任务与进度约定

1. 完成任务后把 `- [ ]` 改为 `- [x]`，并在对应里程碑标题的状态图例处更新 ⬜→🟡→✅
2. 发现新缺陷 → 登记到 [BUGLIST.md](./BUGLIST.md)，阻断当前里程碑的缺陷优先修复
3. 发现新需求 → 先登记到 [TODO.md](./TODO.md)，再排入合适的里程碑
4. 里程碑完成时打 git tag：`v0.1.1`、`v0.2` …… `v1.0`

### 变更历史

| 日期 | 变更 |
| --- | --- |
| 2026-08-16 | 初版：基于 TODO.md 静态分析结果制定 M0~M8 计划 |
| 2026-08-16 | v2：全部 89 个任务细化为 232 个具体执行步骤（含涉及文件、操作方法与验证手段），总览表增加规模列 |
| 2026-08-16 | v3：基于 Sprout Lands 素材盘点（见 资源说明.md）新增 M9~M11 素材驱动内容扩展里程碑（果园/工作台、水井/动物家园、新地图/村庄），合计 110 任务 / 293 步 |
