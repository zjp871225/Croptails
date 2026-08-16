@tool
extends McpTestSuite

const ChickenScript := preload("res://scenes/characters/chicken/chicken.gd")
const CowScript := preload("res://scenes/characters/cow/cow.gd")


class FakeInventoryService extends Node:
	var items: Dictionary = {}
	var successful_removals: int = 0

	## 提供与 InventoryManager 一致的数量查询契约。
	func has_item(item_name: String, count: int = 1) -> bool:
		return count > 0 and int(items.get(item_name, 0)) >= count

	## 仅在库存充足时扣除物品，并记录成功扣除次数供原子性断言使用。
	func remove_collectable(item_name: String, count: int = 1) -> bool:
		if not has_item(item_name, count):
			return false
		items[item_name] = int(items[item_name]) - count
		if int(items[item_name]) == 0:
			items.erase(item_name)
		successful_removals += 1
		return true


## 返回动物喂食与基础好感专项回归套件名称。
func suite_name() -> String:
	return "m2_feeding"


## 验证喂食只在成功扣除玉米后更新状态，同日重复喂食不扣粮且好感上限为 10。
func test_feeding_is_atomic_once_per_day_and_affection_is_capped() -> void:
	var inventory := track(FakeInventoryService.new()) as FakeInventoryService
	inventory.items["corn"] = 2
	var chicken := track(ChickenScript.new())
	chicken.set("inventory_service", inventory)
	chicken.set("affection", 9)

	assert_true(chicken.call("try_feed"))
	assert_true(chicken.get("fed_today"))
	assert_eq(chicken.get("affection"), 10)
	assert_eq(inventory.items.get("corn", 0), 1)
	assert_false(chicken.call("try_feed"), "The same animal cannot consume a second feed on one day")
	assert_eq(inventory.items.get("corn", 0), 1)
	assert_eq(inventory.successful_removals, 1)

	chicken.call("reset_daily_care", 2)
	assert_false(chicken.get("fed_today"))
	assert_true(chicken.call("try_feed"))
	assert_eq(chicken.get("affection"), 10, "Affection must stay at the temporary cap")


## 验证库存为空或库存服务缺少所需方法时安全失败，且不会提前写入照料状态。
func test_feeding_fails_safely_without_inventory_dependencies() -> void:
	var empty_inventory := track(FakeInventoryService.new()) as FakeInventoryService
	var chicken := track(ChickenScript.new())
	chicken.set("inventory_service", empty_inventory)

	assert_false(chicken.call("try_feed"))
	assert_false(chicken.get("fed_today"))
	assert_eq(chicken.get("affection"), 0)

	var invalid_service := track(Node.new())
	chicken.set("inventory_service", invalid_service)
	assert_false(chicken.call("try_feed"))
	assert_false(chicken.get("fed_today"))


## 验证鸡通过交互区喂食后产蛋间隔减半，同时保留每日上限、重复分钟和跨日重置语义。
func test_fed_chicken_halves_interval_without_bypassing_limits() -> void:
	var fixture := _make_chicken_fixture(4, 2, 6, 2)
	var chicken = fixture["chicken"]
	var objects := fixture["objects"] as Node2D
	var inventory := fixture["inventory"] as FakeInventoryService
	var interact_event := _make_interact_event()

	chicken.call("_on_time_tick", 1, 0, 0)
	chicken.call("_on_time_tick", 1, 1, 59)
	assert_eq(objects.get_child_count(), 0)
	chicken.call("_on_interactable_activated")
	chicken.call("_unhandled_input", interact_event)
	assert_true(chicken.get("fed_today"))
	assert_eq(inventory.items.get("corn", 0), 1)

	chicken.call("_on_time_tick", 1, 2, 0)
	chicken.call("_on_time_tick", 1, 2, 0)
	assert_eq(objects.get_child_count(), 1, "Fed interval is two hours and duplicate ticks stay idempotent")
	chicken.call("_unhandled_input", interact_event)
	assert_eq(inventory.items.get("corn", 0), 1, "Repeated feeding must not consume another corn")
	chicken.call("_on_time_tick", 1, 4, 0)
	chicken.call("_on_time_tick", 1, 23, 0)
	assert_eq(objects.get_child_count(), 2, "Feeding must not bypass the daily egg limit")

	chicken.call("_on_time_tick", 2, 0, 0)
	assert_false(chicken.get("fed_today"), "Crossing a day resets the feeding benefit")
	assert_eq(chicken.get("eggs_laid_today"), 0)


## 验证已喂鸡在全局蛋上限满时丢弃到期产出，释放槽位后仍需等待新的完整减半间隔。
func test_fed_chicken_waits_a_new_effective_interval_after_global_slot_release() -> void:
	var fixture := _make_chicken_fixture(4, 2, 2, 1)
	var chicken = fixture["chicken"]
	var objects := fixture["objects"] as Node2D
	var blockers: Array[Node2D] = []
	for index in range(2):
		var blocker := Node2D.new()
		blocker.name = "ExistingFedEgg%d" % index
		blocker.add_to_group("eggs")
		objects.add_child(blocker)
		blockers.append(blocker)

	chicken.call("_on_time_tick", 1, 0, 0)
	assert_true(chicken.call("try_feed"))
	assert_eq(chicken.call("_get_effective_egg_interval_minutes"), 120)
	chicken.call("_on_time_tick", 1, 2, 0)
	assert_eq(chicken.get("eggs_laid_today"), 0)
	assert_eq(chicken.get("accumulated_game_minutes"), 0)

	objects.remove_child(blockers[0])
	blockers[0].free()
	chicken.call("_on_time_tick", 1, 3, 59)
	assert_eq(objects.get_child_count(), 1, "A free slot alone must not produce an egg")
	chicken.call("_on_time_tick", 1, 4, 0)
	assert_eq(objects.get_child_count(), 2)
	assert_eq(chicken.get("eggs_laid_today"), 1)


## 验证牛必须先喂食才能挤奶，交互优先喂食，且跨日后重新要求当日照料。
func test_cow_interaction_requires_daily_feed_before_milking() -> void:
	var fixture := _make_cow_fixture(1)
	var cow = fixture["cow"]
	var objects := fixture["objects"] as Node2D
	var inventory := fixture["inventory"] as FakeInventoryService
	var interact_event := _make_interact_event()
	cow.call("_on_time_tick_day", 1)
	cow.call("_on_interactable_activated")

	cow.call("_unhandled_input", interact_event)
	assert_true(cow.get("fed_today"))
	assert_eq(objects.get_child_count(), 0, "The first interaction feeds instead of milking")
	assert_eq(inventory.items.get("corn", 0), 0)
	cow.call("_unhandled_input", interact_event)
	assert_eq(objects.get_child_count(), 1)
	assert_true(cow.get("milked_today"))
	cow.call("_unhandled_input", interact_event)
	assert_eq(objects.get_child_count(), 1, "Daily milk limit remains in effect")

	cow.call("_on_time_tick_day", 2)
	assert_false(cow.get("fed_today"))
	assert_false(cow.get("milked_today"))
	cow.call("_unhandled_input", interact_event)
	assert_eq(objects.get_child_count(), 1, "An unfed cow cannot be milked")
	inventory.items["corn"] = 1
	cow.call("_unhandled_input", interact_event)
	cow.call("_unhandled_input", interact_event)
	assert_eq(objects.get_child_count(), 2, "Feeding restores milking eligibility for the new day")


## 验证生产 InteractableComponent 信号链控制牛提示，并让 interact 完成喂食、挤奶与离开失效。
func test_cow_interaction_component_signal_path_shows_prompt_and_disables_after_exit() -> void:
	var fixture := _make_cow_fixture(2)
	var world := fixture["world"] as Node2D
	var objects := fixture["objects"] as Node2D
	var inventory := fixture["inventory"] as FakeInventoryService
	var cow = fixture["cow"]
	var player := Node2D.new()
	world.add_child(player)
	var interactable := cow.get_node("InteractableComponent") as InteractableComponent
	var prompt := cow.get_node("InteractionPrompt") as Label
	var interact_event := _make_interact_event()

	assert_false(prompt.visible)
	interactable.call("_on_body_entered", player)
	assert_true(prompt.visible)
	assert_true(cow.get("player_nearby"))
	cow.call("_unhandled_input", interact_event)
	assert_true(cow.get("fed_today"))
	assert_eq(inventory.items.get("corn", 0), 1)
	cow.call("_unhandled_input", interact_event)
	assert_eq(objects.get_child_count(), 1)
	assert_true(cow.get("milked_today"))

	interactable.call("_on_body_exited", player)
	assert_false(prompt.visible)
	assert_false(cow.get("player_nearby"))
	cow.call("_on_time_tick_day", 2)
	cow.call("_unhandled_input", interact_event)
	assert_eq(inventory.items.get("corn", 0), 1, "Interact must not consume corn after leaving the area")
	assert_eq(objects.get_child_count(), 1, "Interact must not produce milk after leaving the area")


## 验证生产 InteractableComponent 信号链也控制鸡提示，喂食后缩短间隔且离开后输入无效。
func test_chicken_interaction_component_signal_path_controls_prompt_and_feed_bonus() -> void:
	var fixture := _make_chicken_fixture(4, 2, 6, 2)
	var world := fixture["world"] as Node2D
	var inventory := fixture["inventory"] as FakeInventoryService
	var chicken = fixture["chicken"]
	var player := Node2D.new()
	world.add_child(player)
	var interactable := chicken.get_node("InteractableComponent") as InteractableComponent
	var prompt := chicken.get_node("InteractionPrompt") as Label
	var interact_event := _make_interact_event()

	assert_false(prompt.visible)
	interactable.call("_on_body_entered", player)
	assert_true(prompt.visible)
	chicken.call("_unhandled_input", interact_event)
	assert_true(chicken.get("fed_today"))
	assert_eq(chicken.call("_get_effective_egg_interval_minutes"), 120)
	assert_eq(inventory.items.get("corn", 0), 1)

	interactable.call("_on_body_exited", player)
	assert_false(prompt.visible)
	chicken.call("reset_daily_care", 2)
	chicken.call("_unhandled_input", interact_event)
	assert_eq(inventory.items.get("corn", 0), 1, "Interact must not feed the chicken after leaving the area")


## 验证鸡场景实际装配了与牛一致的交互区域和临时 E 键提示。
func test_chicken_scene_exposes_feeding_interaction_contract() -> void:
	var scene_source := FileAccess.get_file_as_string("res://scenes/characters/chicken/chicken.tscn")
	assert_true(scene_source.contains("[node name=\"InteractableComponent\""))
	assert_true(scene_source.contains("parent=\"InteractableComponent\""))
	assert_true(scene_source.contains("[node name=\"InteractionPrompt\""))


## 创建已进场景树、注入固定库存和产蛋容器的鸡喂食测试夹具。
func _make_chicken_fixture(
	interval_hours: int,
	daily_max: int,
	global_max: int,
	corn_count: int
) -> Dictionary:
	var world := track(Node2D.new()) as Node2D
	world.name = "ChickenFeedingTestWorld"
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var objects := Node2D.new()
	objects.name = "Objects"
	world.add_child(objects)
	var inventory := FakeInventoryService.new()
	inventory.items["corn"] = corn_count
	world.add_child(inventory)

	var chicken := ChickenScript.new()
	var interactable := InteractableComponent.new()
	interactable.name = "InteractableComponent"
	chicken.add_child(interactable)
	var prompt := Label.new()
	prompt.name = "InteractionPrompt"
	chicken.add_child(prompt)
	chicken.set("egg_interval_game_hours", interval_hours)
	chicken.set("daily_egg_max", daily_max)
	chicken.set("global_egg_max", global_max)
	chicken.set("egg_spawn_seed", 42)
	chicken.set("egg_container", objects)
	chicken.set("inventory_service", inventory)
	world.add_child(chicken)
	_disconnect_chicken_clock(chicken)
	return {"world": world, "objects": objects, "inventory": inventory, "chicken": chicken}


## 创建包含挤奶反馈占位节点、库存服务和产物容器的牛喂食测试夹具。
func _make_cow_fixture(corn_count: int) -> Dictionary:
	var world := track(Node2D.new()) as Node2D
	world.name = "CowFeedingTestWorld"
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var objects := Node2D.new()
	objects.name = "Objects"
	world.add_child(objects)
	var inventory := FakeInventoryService.new()
	if corn_count > 0:
		inventory.items["corn"] = corn_count
	world.add_child(inventory)

	var cow := CowScript.new()
	var interactable := InteractableComponent.new()
	interactable.name = "InteractableComponent"
	cow.add_child(interactable)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "AnimatedSprite2D"
	cow.add_child(sprite)
	var prompt := Label.new()
	prompt.name = "InteractionPrompt"
	cow.add_child(prompt)
	var feedback := CPUParticles2D.new()
	feedback.name = "MilkingFeedback"
	feedback.one_shot = true
	feedback.lifetime = 0.5
	cow.add_child(feedback)
	var timer := Timer.new()
	timer.name = "FeedbackTimer"
	timer.wait_time = 0.5
	timer.one_shot = true
	cow.add_child(timer)
	cow.set("milk_container", objects)
	cow.set("inventory_service", inventory)
	world.add_child(cow)
	var day_callable := Callable(cow, "_on_time_tick_day")
	if DayAndNightCycleManager.is_connected("time_tick_day", day_callable):
		DayAndNightCycleManager.disconnect("time_tick_day", day_callable)
	return {"world": world, "objects": objects, "inventory": inventory, "cow": cow}


## 构造一次按下态 interact 输入，直接覆盖动物的非处理输入分支。
func _make_interact_event() -> InputEventAction:
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	return event


## 断开鸡测试夹具的实时分钟和跨日信号，避免编辑器时钟干扰确定性断言。
func _disconnect_chicken_clock(chicken: Node) -> void:
	var minute_callable := Callable(chicken, "_on_time_tick")
	var day_callable := Callable(chicken, "_on_time_tick_day")
	if DayAndNightCycleManager.is_connected("time_tick", minute_callable):
		DayAndNightCycleManager.disconnect("time_tick", minute_callable)
	if DayAndNightCycleManager.is_connected("time_tick_day", day_callable):
		DayAndNightCycleManager.disconnect("time_tick_day", day_callable)
