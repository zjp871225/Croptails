# CropTails 缺陷清单（BUGLIST）

> 用于记录游戏开发与测试中发现的缺陷及其修复过程。
> **首批条目（BUG-001 ~ BUG-010）由代码静态分析自动登记**，尚未经运行时复现，状态均为「待验证」，修复前请先复现确认。
> 配套文档：[TODO.md](./TODO.md) ｜ [PROCESS.md](./PROCESS.md)

## 使用规范

1. **新缺陷**：复制文末「缺陷登记模板」，编号递增（BUG-0XX），同步加入汇总表
2. **修复后**：状态改「已修复」，填写「修复记录」，并在对应 commit 信息中带上编号（如 `fix: BUG-003 ...`）
3. **回归通过**后状态改「已关闭」；决定不修的写「搁置」并注明原因
4. **优先级约定**：严重度为「崩溃/高」的缺陷应阻断当前里程碑（见 PROCESS.md 附录）

### 状态定义
`待验证` → `已确认` → `修复中` → `已修复` → `已关闭`（另有 `搁置`）

### 严重度定义
| 严重度 | 含义 |
| --- | --- |
| 崩溃 | 游戏崩溃、卡死、存档损坏 |
| 高 | 核心玩法错误（种不了地、收不了获、物品丢失） |
| 中 | 逻辑/数值错误但有绕过手段，或明显体验问题 |
| 低 | 代码坏味道、文案、视觉小瑕疵 |

## 汇总表

| 编号 | 标题 | 严重度 | 状态 | 相关文件 | 登记日期 | 修复版本 |
| --- | --- | --- | --- | --- | --- | --- |
| BUG-001 | HurtComponent 受击判定无类型检查，存在空引用崩溃风险 | 崩溃 | 已修复 | hurt_component.gd | 2026-08-16 | v0.1.1 |
| BUG-002 | GrowthCycleComponent 生长阶段双重取模，推进逻辑疑似错误 | 高 | 已关闭 | growth_cycle_component.gd | 2026-08-16 | v0.2 |
| BUG-003 | 作物 is_watered 不按天重置，浇一次水永久生长 | 中 | 已关闭 | growth_cycle_component.gd | 2026-08-16 | v0.2 |
| BUG-004 | ToolManager 先 emit 后赋值，监听方读到旧工具值 | 中 | 已修复 | tool_manager.gd | 2026-08-16 | v0.1.1 |
| BUG-005 | GameInputEvents 静态 direction 被键盘/摇杆共享污染，且不支持斜向移动 | 中 | 待验证 | game_input_events.gd / walk_state.gd | 2026-08-16 | — |
| BUG-006 | corn.gd 浇水 await 期间重复命中会重复排队粒子 | 低 | 已修复 | corn.gd | 2026-08-16 | v0.1.1 |
| BUG-007 | InventoryManager.add_collectable 用 get_or_add 无默认值依赖 null 判断 | 低 | 已修复 | inventory_manager.gd | 2026-08-16 | v0.1.1 |
| BUG-008 | axe_btn 使用 Godot 3 风格字符串信号连接 | 低 | 已修复 | axe_btn.gd | 2026-08-16 | v0.1.1 |
| BUG-009 | door.gd 碰撞层使用魔法数字 1/2 | 低 | 已修复 | door.gd | 2026-08-16 | v0.1.1 |
| BUG-010 | crop_marurity 信号名拼写错误（应为 crop_maturity） | 低 | 已修复 | growth_cycle_component.gd / corn.gd | 2026-08-16 | v0.1.1 |
| BUG-011 | 作物收获的延迟掉落物生成会在节点销毁后丢失 | 高 | 已关闭 | corn.gd、tomato.gd | 2026-08-16 | v0.2 |

---

## 缺陷详情

### BUG-001 ｜ HurtComponent 受击判定无类型检查
- **严重度**：崩溃　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scenes/components/hurt_component.gd:9`
- **现象/分析**：`_on_area_entered(area)` 直接执行 `area as HitComponent` 后访问 `hit_component.current_tool`。任何非 HitComponent 的 Area2D（如 InteractableComponent、CollectableComponent 的碰撞区域）进入都会导致 null 属性 访问错误。
- **复现步骤（建议）**：在 HurtComponent 附近放置一个普通 Area2D 并使其重叠，观察控制台报错。
- **建议修复**：`if area is HitComponent and tool == area.current_tool: hurt.emit(area.hit_damage)`
- **修复记录**：M0-1 增加 `HitComponent` 类型守卫；自动化测试已覆盖非工具 Area2D 与匹配工具命中。

### BUG-002 ｜ 生长阶段双重取模逻辑疑似错误
- **严重度**：高　**状态**：已关闭　**登记日期**：2026-08-16
- **相关文件**：`scenes/objects/plants/growth_cycle_component.gd:25`
- **现象/分析**：`growth_states()` 中 `growth_days_passed = (current_day - starting_day) % num_states`，随后 `state_index = growth_days_passed % num_states + 1`，两次取模语义重复；且 `days_until_harvest` 未参与阶段推进，阶段每 5 天循环而非在收获日前达到 Maturity，可能出现"已可收获但贴图未成熟"的错位。
- **复现步骤（建议）**：test_scene_crops 中用 200 倍速跨多天观察 Sprite 帧与收获时机。
- **建议修复**：改为线性映射：`stage = clamp(days_passed * 阶段数 / days_until_harvest, 0, Maturity)`（见 PROCESS.md M1-11/M1-13）。
- **修复记录**：M1-11 改为按累计有效浇水日线性映射成长阶段，移除双重取模；首个有效浇水日保持 Germination，成熟与收获信号各增加单次发射保护。M1 最终回归已验证。

### BUG-003 ｜ is_watered 不按天重置
- **严重度**：中　**状态**：已关闭　**登记日期**：2026-08-16
- **相关文件**：`scenes/objects/plants/growth_cycle_component.gd`
- **现象/分析**：`is_watered` 置 true 后永不重置，作物只需浇水一次即可永久按天生长，与「每日浇水」的农场玩法预期不符。
- **复现步骤（建议）**：浇水一次后连续多日不浇水，作物仍继续生长。
- **建议修复**：`on_time_tick_day` 中先按"昨日是否浇水"结算生长，再重置 `is_watered = false`（PROCESS.md M1-12）。
- **修复记录**：M1-12 每日结算会先读取上一日浇水状态，再清除 `is_watered`；重复的同日事件被去重，缺水日不推进成长。M1 最终回归已验证。

### BUG-004 ｜ ToolManager 信号时序错误
- **严重度**：中　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scripts/globals/tool_manager.gd:7`
- **现象/分析**：`select_tool()` 先 `tool_selected.emit(tool)` 后 `selected_tool = tool`。监听方在回调中读取 `ToolManager.selected_tool` 时得到的是切换前的旧值（当前监听方都用回调参数规避了，但属于隐患）。
- **建议修复**：先赋值再 emit。
- **修复记录**：M0-2 先写入 `selected_tool` 再发射 `tool_selected`；自动化测试已验证回调可读取新值。

### BUG-005 ｜ 输入静态状态共享污染 / 无斜向移动
- **严重度**：中　**状态**：待验证　**登记日期**：2026-08-16
- **相关文件**：`scripts/game_input_events.gd:3`、`scenes/characters/player/walk_state.gd:14`
- **现象/分析**：① `GameInputEvents.direction` 为 static var，键盘与摇杆两条输入链读写同一变量，快速切换输入设备时可能残留旧方向；② walk_state 用 `direction == Vector2.UP` 严格相等判断，同时按两个方向键时动画选择由 if 优先级决定，且不支持八方向移动。
- **建议修复**：方向状态按输入来源隔离；方向判断改为角度区间或 `is_equal_approx`（PROCESS.md M5-6）。
- **修复记录**：—

### BUG-006 ｜ 浇水期间重复命中排队粒子
- **严重度**：低　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scenes/objects/plants/corn.gd:28`
- **现象/分析**：`on_hurt` 中 `await 5.0s` 期间 `is_watered` 尚未置位，玩家连续命中会多次进入该分支排队播放粒子；`hit_damage` 参数未使用。
- **建议修复**：进入时先判 `is_watered` 与"浇水中"标志位，立即置位、延后仅控制粒子停止（PROCESS.md M0-5）。
- **修复记录**：M0-5 添加 `is_watering` 互斥状态，浇水计时期间重复命中直接忽略。

### BUG-007 ｜ add_collectable 实现晦涩
- **严重度**：低　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scripts/globals/inventory_manager.gd:8`
- **现象/分析**：`inventory.get_or_add(collectable_name)` 未提供默认值，随后依赖 `== null` 判断初始化。功能正确但可读性差，且缺少物品移除接口。
- **建议修复**：`get_or_add(collectable_name, 0)` + `+= 1`；补充 `remove_collectable` / `has_item`（PROCESS.md M0-3）。
- **修复记录**：M0-3 明确初始数量为 0，并新增安全查询/扣除接口；归零时删键，UI 显示同步为 0。

### BUG-008 ｜ Godot 3 风格信号连接
- **严重度**：低　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scenes/components/axe_btn.gd:7`
- **现象/分析**：`self.connect("pressed", btn, "方法名")` 三参数字符串连接是 Godot 3 API 用法，Godot 4 中应使用 Callable；且连接目标方法只打印日志，无实际功能。
- **建议修复**：改 Callable 连接或直接移除半成品组件。
- **修复记录**：M0-7 确认无 `.tscn` 引用后删除孤立的 `axe_btn.gd`。

### BUG-009 ｜ 门碰撞层魔法数字
- **严重度**：低　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scenes/houses/door.gd:10`
- **现象/分析**：`collision_layer = 1 / 2` 硬编码，依赖"1=Ground、2=Player"的隐式约定，层序调整后门将静默失效。
- **建议修复**：定义命名常量（如 `const LAYER_GROUND = 1; const LAYER_PLAYER = 2`）或导出配置（PROCESS.md M0-6）。
- **修复记录**：M0-6 使用 `LAYER_GROUND` / `LAYER_PLAYER` 常量替换三个碰撞层字面量。

### BUG-010 ｜ 信号名拼写错误
- **严重度**：低　**状态**：已修复（待人工回归）　**登记日期**：2026-08-16
- **相关文件**：`scenes/objects/plants/growth_cycle_component.gd:7`、`scenes/objects/plants/corn.gd:19`
- **现象/分析**：信号 `crop_marurity` 应为 `crop_maturity`（maturity 拼写错误）。功能不受影响，属于命名缺陷。
- **建议修复**：全局替换重命名（PROCESS.md M0-4）。
- **修复记录**：M0-4 已将声明、发射与订阅统一重命名为 `crop_maturity`。

---

### BUG-011 ｜ 作物收获后不生成掉落物
- **严重度**：高　**状态**：已关闭　**登记日期**：2026-08-16
- **相关文件**：`scenes/objects/plants/corn.gd`、`scenes/objects/plants/tomato.gd`
- **现象/分析**：收获回调先通过 `call_deferred()` 安排生成掉落物，再立即 `queue_free()` 作物；延迟调用会随作物节点销毁而取消，导致成熟作物消失但没有可拾取收获物。
- **修复记录**：M1 将玉米/番茄掉落物实例化改为在 `queue_free()` 前同步执行。运行期验证 CornHarvest 与 TomatoHarvest 均生成，原作物占位释放。

## 缺陷登记模板（复制使用）

```markdown
### BUG-0XX ｜ （一句话标题）
- **严重度**：崩溃/高/中/低　**状态**：待验证　**登记日期**：YYYY-MM-DD
- **发现版本**：vX.X.X　**发现场景**：（测试场景/真机/玩家反馈）
- **相关文件**：`path/to/script.gd:行号`
- **现象**：（实际表现）
- **期望**：（正确行为）
- **复现步骤**：
  1. 
  2. 
  3. 
- **复现概率**：必现 / 偶现（约 X 次中 Y 次）
- **建议修复**：（可选）
- **修复记录**：—
```

登记后请同步在文首「汇总表」追加一行。

## 修复记录索引

| 编号 | 修复日期 | 修复版本 | Commit / 说明 | 回归结果 |
| --- | --- | --- | --- | --- |
| BUG-001 | 2026-08-16 | v0.1.1 | M0-1 类型守卫 | 自动化通过；待人工回归 |
| BUG-004 | 2026-08-16 | v0.1.1 | M0-2 信号时序 | 自动化通过；待人工回归 |
| BUG-006 | 2026-08-16 | v0.1.1 | M0-5 浇水互斥 | 待人工回归 |
| BUG-007 | 2026-08-16 | v0.1.1 | M0-3 背包接口 | 自动化通过；待人工回归 |
| BUG-008 | 2026-08-16 | v0.1.1 | M0-7 删除孤立脚本 | 主场景冒烟通过；待人工回归 |
| BUG-009 | 2026-08-16 | v0.1.1 | M0-6 命名碰撞层 | 待人工回归 |
| BUG-010 | 2026-08-16 | v0.1.1 | M0-4 信号重命名 | 自动化通过；待人工回归 |
| BUG-002 | 2026-08-16 | v0.2 | M1-11 有效浇水日线性成长 | `m1_growth` 与全量 20/20 回归通过 |
| BUG-003 | 2026-08-16 | v0.2 | M1-12 按日清水与同日去重 | `m1_growth` 与全量 20/20 回归通过 |

| BUG-011 | 2026-08-16 | v0.2 | M1 收获物销毁前同步生成 | 运行期验证玉米/番茄掉落物生成与占位释放 |

## 变更历史

| 日期 | 变更 |
| --- | --- |
| 2026-08-16 | 初版：静态分析登记 BUG-001 ~ BUG-010（全部待验证） |
| 2026-08-16 | M0 实现 BUG-001/004/006/007/008/009/010，等待人工回归后关闭 |
| 2026-08-16 | M1 完成 BUG-002/003 里程碑回归，状态关闭 |
| 2026-08-16 | M1 运行期发现并关闭 BUG-011：作物收获掉落物生成时序 |
| 2026-08-16 | M2-1～M2-3 完成鸡蛋产出链路自验；本次为功能交付，未新增或关闭 BUG 登记项 |
| 2026-08-16 | M2-4～M2-6 完成挤奶与 Milk 产出链路自验；本次为功能交付，未新增或关闭 BUG 登记项 |
| 2026-08-16 | M2 完成动物产出、喂食、提示与场景回归；本次为功能交付，未新增或关闭 BUG 登记项 |
