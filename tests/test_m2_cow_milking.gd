@tool
extends McpTestSuite

const CowScript := preload("res://scenes/characters/cow/cow.gd")


class FakeInventoryService extends Node:
	var items: Dictionary = {"corn": 1}

	## 提供与 InventoryManager 一致的饲料查询契约。
	func has_item(item_name: String, count: int = 1) -> bool:
		return count > 0 and int(items.get(item_name, 0)) >= count

	## 库存充足时扣除指定数量，供牛的喂食前置流程使用。
	func remove_collectable(item_name: String, count: int = 1) -> bool:
		if not has_item(item_name, count):
			return false
		items[item_name] = int(items[item_name]) - count
		if int(items[item_name]) == 0:
			items.erase(item_name)
		return true


## 返回奶牛挤奶专项回归套件名称。
func suite_name() -> String:
	return "m2_cow_milking"


## 验证交互输入仅在玩家靠近时产奶，并且同一天只能成功一次。
func test_interact_input_spawns_one_milk_per_day() -> void:
	var fixture := _make_cow_fixture()
	var cow = fixture["cow"]
	var objects := fixture["objects"] as Node2D
	cow.call("_on_time_tick_day", 1)
	var added_test_action := false
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
		added_test_action = true

	var input_event := InputEventAction.new()
	input_event.action = &"interact"
	input_event.pressed = true
	cow.call("_unhandled_input", input_event)
	assert_eq(objects.get_child_count(), 0, "A distant player must not trigger milking")

	cow.call("_on_interactable_activated")
	assert_true((cow.get_node("InteractionPrompt") as Label).visible)
	cow.call("_unhandled_input", input_event)
	assert_true(cow.get("fed_today"), "The first nearby interaction must feed the cow")
	assert_eq(objects.get_child_count(), 0)
	cow.call("_unhandled_input", input_event)
	assert_eq(objects.get_child_count(), 1)
	assert_true(cow.get("milked_today"))
	cow.call("_unhandled_input", input_event)
	assert_eq(objects.get_child_count(), 1, "The daily limit must prevent duplicate milk")

	var milk := objects.get_child(0) as Node2D
	var collectable := milk.get_node("CollectableComponent") as CollectableComponent
	assert_true(milk.is_in_group("milks"))
	assert_eq(collectable.collectable_name, "milk")
	if added_test_action:
		InputMap.erase_action(&"interact")


## 验证同日重复信号不刷新额度，跨日后才允许再次挤奶。
func test_daily_limit_resets_only_when_day_changes() -> void:
	var fixture := _make_cow_fixture()
	var cow = fixture["cow"]
	var objects := fixture["objects"] as Node2D
	var inventory := fixture["inventory"] as FakeInventoryService
	cow.call("_on_time_tick_day", 3)
	cow.call("_on_interactable_activated")

	assert_true(cow.call("try_feed"))
	assert_true(cow.call("_try_milk"))
	cow.call("_on_time_tick_day", 3)
	assert_false(cow.call("_try_milk"))
	cow.call("_on_time_tick_day", 4)
	assert_false(cow.get("milked_today"))
	inventory.items["corn"] = 1
	assert_true(cow.call("try_feed"))
	assert_true(cow.call("_try_milk"))
	assert_eq(objects.get_child_count(), 2)


## 验证缺少场景树时挤奶安全失败，且不会提前消耗每日额度。
func test_milking_fails_safely_before_scene_is_ready() -> void:
	var cow := CowScript.new()
	cow.set("player_nearby", true)
	cow.set("fed_today", true)

	assert_false(cow.call("_try_milk"))
	assert_false(cow.get("milked_today"))
	cow.free()


## 验证即使玩家已进入交互区，未完成当日喂食的牛也不会产奶或消耗额度。
func test_unfed_cow_rejects_milking() -> void:
	var fixture := _make_cow_fixture()
	var cow = fixture["cow"]
	var objects := fixture["objects"] as Node2D
	cow.call("_on_time_tick_day", 1)
	cow.call("_on_interactable_activated")

	assert_false(cow.call("_try_milk"))
	assert_false(cow.get("milked_today"))
	assert_eq(objects.get_child_count(), 0)


## 验证正式牛场景装配了交互区、提示、粒子和精确 0.5 秒反馈计时器。
func test_cow_scene_exposes_interaction_and_feedback_contract() -> void:
	var scene_source := FileAccess.get_file_as_string("res://scenes/characters/cow/cow.tscn")
	var project_source := FileAccess.get_file_as_string("res://project.godot")

	assert_true(scene_source.contains("[node name=\"InteractableComponent\""))
	assert_true(scene_source.contains("[node name=\"InteractionPrompt\""))
	assert_true(scene_source.contains("[node name=\"MilkingFeedback\""))
	assert_true(scene_source.contains("wait_time = 0.5"))
	assert_true(project_source.contains("interact={"))


## 验证成功挤奶会启动 0.5 秒粒子/缩放反馈，并能恢复默认视觉状态。
func test_successful_milking_starts_temporary_feedback() -> void:
	var fixture := _make_cow_fixture()
	var cow = fixture["cow"]
	cow.call("_on_time_tick_day", 1)
	cow.call("_on_interactable_activated")

	assert_true(cow.call("try_feed"))
	assert_true(cow.call("_try_milk"))
	var feedback := cow.get_node("MilkingFeedback") as CPUParticles2D
	var timer := cow.get_node("FeedbackTimer") as Timer
	var sprite := cow.get_node("AnimatedSprite2D") as AnimatedSprite2D
	assert_true(feedback.emitting)
	assert_true(timer.time_left > 0.0)
	assert_eq(timer.wait_time, 0.5)
	cow.call("_on_feedback_timer_timeout")
	assert_eq(sprite.scale, Vector2.ONE)


## 创建已进入场景树、注入 Objects 容器并断开实时跨日信号的奶牛测试夹具。
func _make_cow_fixture() -> Dictionary:
	var world := track(Node2D.new()) as Node2D
	world.name = "CowMilkingTestWorld"
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var objects := Node2D.new()
	objects.name = "Objects"
	world.add_child(objects)
	var inventory := FakeInventoryService.new()
	world.add_child(inventory)

	var cow := CowScript.new()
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
