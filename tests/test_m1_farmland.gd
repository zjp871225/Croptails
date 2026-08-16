@tool
extends McpTestSuite

const FarmlandManagerScript = preload("res://scenes/objects/farmland_manager.gd")
const TillingStateScript = preload("res://scenes/characters/player/tilling_state.gd")
const TillingJoyStateScript = preload("res://scenes/characters/player_joy/tilling_joy_state.gd")
const PlantingStateScript = preload("res://scenes/characters/player/planting_state.gd")
const IdleJoyStateScript = preload("res://scenes/characters/player_joy/idle_joy_state.gd")
const PlayerJoyScript = preload("res://scenes/characters/player_joy/player_joy.gd")
const GAME_TILE_SET_PATH := "res://Tilesets/game_tile_set.tres"
const GRASS_SOURCE_ID := 1
const GRASS_ATLAS_COORDS := Vector2i(1, 1)
const WATER_SOURCE_ID := 0
const WATER_ATLAS_COORDS := Vector2i(0, 0)


class FakeInventoryService extends Node:
	var items: Dictionary = {}

	## 为播种测试提供与 InventoryManager 相同的库存查询契约。
	func has_item(item_name: String, count: int = 1) -> bool:
		return count > 0 and items.get(item_name, 0) >= count

	## 为播种测试提供可观察的扣除行为，并在数量归零时移除键。
	func remove_collectable(item_name: String, count: int = 1) -> bool:
		if not has_item(item_name, count):
			return false
		items[item_name] -= count
		if items[item_name] == 0:
			items.erase(item_name)
		return true


# 返回该聚焦测试套件的稳定名称。
func suite_name() -> String:
	return "m1_farmland"


# 验证带 tillable 标记的草地能够切换为耕地并登记运行时状态。
func test_tillable_grass_becomes_tilled() -> void:
	var manager := _make_manager()
	var cell := Vector2i(2, 3)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)

	assert_true(manager._is_tillable(cell), "Grass tile must expose tillable=true")
	assert_true(manager._tilled_tile_is_available(), "Configured tilled atlas tile must exist")
	assert_true(manager.till(cell), "A valid grass tile must be tillable")
	assert_true(manager.tilled_cells.has(cell))
	assert_eq(manager.tilled_layer.get_cell_source_id(cell), manager.TILLED_SOURCE_ID)


# 验证水面和不存在 TileData 的空格都不会被翻耕。
func test_non_tillable_and_empty_cells_are_rejected() -> void:
	var manager := _make_manager()
	var water_cell := Vector2i(1, 1)
	manager.ground_layer.set_cell(water_cell, WATER_SOURCE_ID, WATER_ATLAS_COORDS)

	assert_false(manager.till(water_cell))
	assert_false(manager.till(Vector2i(9, 9)))
	assert_true(manager.tilled_cells.is_empty())


# 验证同一格第二次翻耕会清除覆盖层并还原草地显示。
func test_second_till_restores_grass() -> void:
	var manager := _make_manager()
	var cell := Vector2i(4, 2)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)

	assert_true(manager.till(cell), "First till must create tilled ground")
	assert_true(manager.till(cell), "Second till must restore grass")
	assert_false(manager.tilled_cells.has(cell))
	assert_eq(manager.tilled_layer.get_cell_source_id(cell), -1)
	assert_eq(manager.ground_layer.get_cell_source_id(cell), GRASS_SOURCE_ID)


# 验证已有作物占位的格子既不能翻耕，也不能被二次翻耕清除。
func test_occupied_cell_rejects_tilling() -> void:
	var manager := _make_manager()
	var cell := Vector2i(3, 3)
	var crop := Node.new()
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	manager.occupied_cells[cell] = crop

	assert_false(manager.till(cell))
	assert_false(manager.tilled_cells.has(cell))
	manager.ground_layer.set_cell(Vector2i(4, 3), GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	assert_true(manager.till(Vector2i(4, 3)))
	manager.occupied_cells[Vector2i(4, 3)] = crop
	assert_false(manager.untill(Vector2i(4, 3)))
	manager.occupied_cells.erase(cell)
	assert_false(manager.occupied_cells.has(cell))
	crop.free()


# 验证草地图集的所有变体均显式标记为可翻耕，防止边缘草地出现视觉和行为不一致。
func test_all_grass_variants_are_tillable() -> void:
	var manager := _make_manager()
	var cell := Vector2i.ZERO
	for y in range(4):
		for x in range(8):
			manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, Vector2i(x, y))
			assert_true(manager._is_tillable(cell), "Grass atlas (%d, %d) must be tillable" % [x, y])


# 验证 Manager、TileMap 或 TileData 未就绪时均安全返回 false。
func test_missing_dependencies_fail_safely() -> void:
	var manager := track(FarmlandManagerScript.new()) as FarmlandManager
	assert_false(manager.till(Vector2i.ZERO))


## 验证已翻耕空格会消耗一个玉米，并在目标格中心生成和登记 Corn。
func test_plant_corn_consumes_item_and_occupies_exact_cell() -> void:
	var manager := _make_manager()
	var cell := Vector2i(2, 3)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	assert_true(manager.till(cell))

	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	inventory.items["corn"] = 1
	var planting_state := _make_planting_state(manager, inventory, cell)

	assert_true(planting_state._apply_planting_effect())
	assert_false(inventory.has_item("corn"))
	assert_true(manager.occupied_cells.has(cell))
	var crop := manager.occupied_cells[cell] as Node2D
	var expected_position := manager.ground_layer.to_global(manager.ground_layer.map_to_local(cell))
	assert_eq(crop.global_position, expected_position)


## 验证番茄沿用同一播种事务：只在有效耕地扣除番茄物品并生成 Tomato 场景。
func test_plant_tomato_consumes_item_and_occupies_exact_cell() -> void:
	var manager := _make_manager()
	var cell := Vector2i(5, 2)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	assert_true(manager.till(cell))

	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	inventory.items["tomato"] = 1
	var planting_state := _make_planting_state(manager, inventory, cell, DataTypes.Tools.PlantTomato)

	assert_true(planting_state._apply_planting_effect())
	assert_false(inventory.has_item("tomato"))
	assert_true(manager.occupied_cells.has(cell))
	assert_eq(manager.occupied_cells[cell].get_script().resource_path, "res://scenes/objects/plants/tomato.gd")


## 验证未翻耕或已占用的格子都不会消耗库存，也不会生成额外作物。
func test_plant_corn_rejections_have_no_side_effects() -> void:
	var manager := _make_manager()
	var cell := Vector2i(3, 2)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	inventory.items["corn"] = 2
	var planting_state := _make_planting_state(manager, inventory, cell)

	assert_false(planting_state._apply_planting_effect(), "Untilled grass must reject planting")
	assert_eq(inventory.items.get("corn", 0), 2)
	assert_eq(manager.crop_container.get_child_count(), 0)

	assert_true(manager.till(cell))
	var blocker := Node.new()
	manager.occupied_cells[cell] = blocker
	assert_false(planting_state._apply_planting_effect(), "Occupied ground must reject planting")
	assert_eq(inventory.items.get("corn", 0), 2)
	assert_eq(manager.crop_container.get_child_count(), 0)
	manager.occupied_cells.erase(cell)
	blocker.free()


## 验证没有玉米库存时即使耕地有效也不会实例化作物。
func test_plant_corn_requires_inventory() -> void:
	var manager := _make_manager()
	var cell := Vector2i(1, 2)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	assert_true(manager.till(cell))
	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	var planting_state := _make_planting_state(manager, inventory, cell)

	assert_false(planting_state._apply_planting_effect())
	assert_false(manager.occupied_cells.has(cell))
	assert_eq(manager.crop_container.get_child_count(), 0)

	var tilling_state := track(TillingStateScript.new())
	assert_false(tilling_state._apply_tilling_effect())

	manager.ground_layer = TileMapLayer.new()
	manager.tilled_layer = TileMapLayer.new()
	manager.add_child(manager.ground_layer)
	manager.add_child(manager.tilled_layer)
	assert_false(manager.till(Vector2i.ZERO))


## 验证触屏 HitButton 状态会把 PlantCorn 工具送入 Planting，且缺少农田依赖时安全失败。
func test_touch_planting_tools_transition_and_missing_dependencies_fail_safely() -> void:
	var joy_player := track(PlayerJoyScript.new()) as PlayerJoyPad
	joy_player.current_tool = DataTypes.Tools.PlantCorn
	joy_player.player_direction = Vector2.ZERO
	joy_player.is_press_hit_button = true
	var idle_state := track(ResourceLoader.load(
		"res://scenes/characters/player_joy/idle_joy_state.gd",
		"",
		ResourceLoader.CACHE_MODE_REPLACE
	).new())
	idle_state.player = joy_player
	var transitions: Array[String] = []
	idle_state.transition.connect(func(state_name: String) -> void: transitions.append(state_name))

	idle_state._on_next_transitions()
	assert_true(transitions.has("Planting"), "HitButton + PlantCorn must request Planting")

	var planting_state := track(PlantingStateScript.new())
	planting_state.player = joy_player
	planting_state._select_crop_for_current_tool()
	assert_false(planting_state._apply_planting_effect(), "Missing farmland dependencies must fail safely")


## 验证触屏玩家可在已翻耕格完成玉米播种，且触屏翻地状态会提交到同一农田管理器。
func test_touch_player_tills_and_plants_on_farmland() -> void:
	var manager := _make_manager()
	var cell := Vector2i(6, 4)
	manager.ground_layer.set_cell(cell, GRASS_SOURCE_ID, GRASS_ATLAS_COORDS)
	var joy_player := track(PlayerJoyScript.new()) as PlayerJoyPad
	joy_player.player_direction = Vector2.RIGHT
	joy_player.global_position = manager.ground_layer.to_global(manager.ground_layer.map_to_local(cell)) - Vector2.RIGHT * 16.0

	var tilling_state := track(TillingJoyStateScript.new())
	tilling_state.player = joy_player
	tilling_state.tilemap = manager.ground_layer
	tilling_state.farmland_manager = manager
	assert_true(tilling_state._apply_tilling_effect())

	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	inventory.items["corn"] = 1
	joy_player.current_tool = DataTypes.Tools.PlantCorn
	var planting_state := track(PlantingStateScript.new())
	planting_state.player = joy_player
	planting_state.tilemap = manager.ground_layer
	planting_state.farmland_manager = manager
	planting_state.inventory_service = inventory
	planting_state._select_crop_for_current_tool()
	assert_true(planting_state._apply_planting_effect())
	assert_true(manager.occupied_cells.has(cell))
	assert_false(inventory.has_item("corn"))


## 验证两个 M1 验收场景包含可直接运行所需的初始种子与触屏 Planting 状态。
func test_m1_acceptance_scenes_are_configured() -> void:
	var crop_scene := load("res://scenes/test/test_scene_crops.tscn") as PackedScene
	var crop_root := track(crop_scene.instantiate())
	assert_eq(crop_root.get("starting_corn"), 3)

	var joy_scene := load("res://scenes/characters/player_joy/player_joy.tscn") as PackedScene
	var joy_root := track(joy_scene.instantiate())
	assert_true(joy_root.get_node_or_null("StateMachine/Planting") != null)


# 创建使用项目 TileSet 的隔离农田管理器，供每项测试独立验证。
func _make_manager() -> FarmlandManager:
	var manager := track(FarmlandManagerScript.new()) as FarmlandManager
	var tile_set := ResourceLoader.load(GAME_TILE_SET_PATH, "", ResourceLoader.CACHE_MODE_REPLACE) as TileSet
	manager.ground_layer = TileMapLayer.new()
	manager.tilled_layer = TileMapLayer.new()
	manager.crop_container = Node2D.new()
	manager.ground_layer.tile_set = tile_set
	manager.tilled_layer.tile_set = tile_set
	manager.add_child(manager.ground_layer)
	manager.add_child(manager.tilled_layer)
	manager.add_child(manager.crop_container)
	return manager


## 创建面向指定目标格的玉米播种状态，并注入隔离库存服务以避免污染全局背包。
func _make_planting_state(
	manager: FarmlandManager,
	inventory: FakeInventoryService,
	target_cell: Vector2i,
	tool: DataTypes.Tools = DataTypes.Tools.PlantCorn
) -> NodeState:
	var state := track(PlantingStateScript.new())
	var player := track(Player.new()) as Player
	player.current_tool = tool
	player.player_direction = Vector2.RIGHT
	player.global_position = (
		manager.ground_layer.to_global(manager.ground_layer.map_to_local(target_cell))
		- player.player_direction * state.TARGET_DISTANCE
	)
	state.player = player
	state.tilemap = manager.ground_layer
	state.farmland_manager = manager
	state.inventory_service = inventory
	state._select_crop_for_current_tool()
	return state
