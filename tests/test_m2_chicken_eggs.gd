@tool
extends McpTestSuite

const ChickenScript := preload("res://scenes/characters/chicken/chicken.gd")
const EggScene := preload("res://scenes/objects/egg.tscn")
const InventoryPanelScene := preload("res://scenes/ui/inventory_panel.tscn")


## 返回鸡产蛋专项回归套件名称。
func suite_name() -> String:
	return "m2_chicken_eggs"


## 验证产蛋仅在完整间隔后发生、每日最多两枚，并在跨日后重新计数。
func test_interval_daily_limit_and_day_reset() -> void:
	var fixture := _make_chicken_fixture(1, 2, 6)
	var chicken = fixture["chicken"]
	var objects := fixture["objects"] as Node2D

	chicken.call("_on_time_tick", 1, 0, 0)
	chicken.call("_on_time_tick", 1, 0, 59)
	assert_eq(objects.get_child_count(), 0)

	chicken.call("_on_time_tick", 1, 1, 0)
	chicken.call("_on_time_tick", 1, 1, 0)
	assert_eq(objects.get_child_count(), 1, "The same minute must not create a duplicate egg")
	chicken.call("_on_time_tick", 1, 2, 0)
	assert_eq(objects.get_child_count(), 2)
	assert_eq(chicken.get("eggs_laid_today"), 2)

	chicken.call("_on_time_tick", 1, 23, 59)
	assert_eq(objects.get_child_count(), 2, "Daily cap must suppress additional eggs")
	chicken.call("_on_time_tick", 2, 0, 0)
	assert_eq(chicken.get("eggs_laid_today"), 0)
	chicken.call("_on_time_tick", 2, 1, 0)
	assert_eq(objects.get_child_count(), 3)
	assert_eq(chicken.get("eggs_laid_today"), 1)


## 验证场上鸡蛋达到全局上限时跳过本次产蛋，释放名额后可在下一间隔正常产出。
func test_global_egg_limit_prevents_spawn_until_slot_is_available() -> void:
	var fixture := _make_chicken_fixture(1, 2, 2)
	var chicken = fixture["chicken"]
	var objects := fixture["objects"] as Node2D
	var blockers: Array[Node2D] = []
	for index in range(2):
		var blocker := Node2D.new()
		blocker.name = "ExistingEgg%d" % index
		blocker.add_to_group("eggs")
		objects.add_child(blocker)
		blockers.append(blocker)

	chicken.call("_on_time_tick", 1, 0, 0)
	chicken.call("_on_time_tick", 1, 1, 0)
	assert_eq(chicken.get("eggs_laid_today"), 0)
	assert_eq(objects.get_child_count(), 2)

	objects.remove_child(blockers[0])
	blockers[0].free()
	chicken.call("_on_time_tick", 1, 1, 59)
	assert_eq(
		objects.get_child_count(),
		1,
		"Releasing a slot must not replay the interval discarded while the global cap was full"
	)
	chicken.call("_on_time_tick", 1, 2, 0)
	assert_eq(chicken.get("eggs_laid_today"), 1)
	assert_eq(chicken.call("_count_active_eggs"), 2)


## 验证生成蛋属于 eggs 组、落点位于鸡周围八像素内，并包含 egg 拾取组件。
func test_spawned_egg_uses_collectable_scene_and_bounded_offset() -> void:
	var fixture := _make_chicken_fixture(1, 2, 6)
	var chicken = fixture["chicken"]
	var objects := fixture["objects"] as Node2D
	chicken.global_position = Vector2(100, 80)

	chicken.call("_on_time_tick", 1, 0, 0)
	chicken.call("_on_time_tick", 1, 1, 0)
	var egg := objects.get_child(0) as Node2D
	var collectable := egg.get_node("CollectableComponent") as CollectableComponent

	assert_true(egg.is_in_group("eggs"))
	assert_true(absf(egg.global_position.x - chicken.global_position.x) <= 8.0)
	assert_true(absf(egg.global_position.y - chicken.global_position.y) <= 8.0)
	assert_eq(collectable.collectable_name, "egg")


## 验证 Egg 场景和背包面板暴露相同的 egg 拾取与显示契约；运行时链路由场景烟雾测试覆盖。
func test_egg_pickup_scene_matches_inventory_ui_contract() -> void:
	var panel := InventoryPanelScene.instantiate()
	var egg_label := panel.get_node("MarginContainer/VBoxContainer/Egg/EggLabel") as Label
	var egg := EggScene.instantiate() as Node2D
	var collectable := egg.get_node("CollectableComponent") as CollectableComponent

	assert_true(egg.is_in_group("eggs"))
	assert_eq(collectable.collectable_name, "egg")
	assert_true(egg_label != null)


## 创建已进入场景树、使用固定随机种子且断开实时时钟的鸡产蛋测试夹具。
func _make_chicken_fixture(
	interval_hours: int,
	daily_max: int,
	global_max: int
) -> Dictionary:
	var world := track(Node2D.new()) as Node2D
	world.name = "ChickenEggTestWorld"
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var objects := Node2D.new()
	objects.name = "Objects"
	world.add_child(objects)

	var chicken := ChickenScript.new()
	chicken.set("egg_interval_game_hours", interval_hours)
	chicken.set("daily_egg_max", daily_max)
	chicken.set("global_egg_max", global_max)
	chicken.set("egg_spawn_seed", 42)
	chicken.set("egg_container", objects)
	world.add_child(chicken)
	var minute_callable := Callable(chicken, "_on_time_tick")
	var day_callable := Callable(chicken, "_on_time_tick_day")
	if DayAndNightCycleManager.is_connected("time_tick", minute_callable):
		DayAndNightCycleManager.disconnect("time_tick", minute_callable)
	if DayAndNightCycleManager.is_connected("time_tick_day", day_callable):
		DayAndNightCycleManager.disconnect("time_tick_day", day_callable)

	return {"world": world, "objects": objects, "chicken": chicken}
