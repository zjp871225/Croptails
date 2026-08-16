@tool
extends McpTestSuite

const GrowthCycleComponentScript = preload("res://scenes/objects/plants/growth_cycle_component.gd")
const TomatoScene = preload("res://scenes/objects/plants/tomato.tscn")


## 返回成长系统聚焦回归套件名称，隔离按日结算与作物配置验证。
func suite_name() -> String:
	return "m1_growth"


## 验证同一天只结算一次，且结算后作物会变干；未浇水的自然日不推进有效成长天数。
func test_watering_is_settled_once_and_dry_days_do_not_advance_growth() -> void:
	var growth := track(GrowthCycleComponentScript.new()) as GrowthCycleComponent
	var moisture_events: Array[bool] = []
	growth.moisture_changed.connect(func(is_wet: bool) -> void: moisture_events.append(is_wet))

	assert_true(growth.mark_watered())
	growth.on_time_tick_day(1)
	assert_eq(growth.growth_days_passed, 1)
	assert_false(growth.is_watered)
	assert_eq(moisture_events, [true, false])

	growth.on_time_tick_day(1)
	growth.on_time_tick_day(2)
	assert_eq(growth.growth_days_passed, 1, "Duplicate and dry days must not advance crop growth")


## 验证 5 个有效浇水日会让番茄收获，且成熟和收获信号在额外结算后仍各只发射一次。
func test_effective_watering_days_emit_maturity_and_harvest_once() -> void:
	var growth := track(GrowthCycleComponentScript.new()) as GrowthCycleComponent
	growth.days_until_harvest = 5
	var event_counts := {"maturity": 0, "harvest": 0}
	growth.crop_maturity.connect(func() -> void: event_counts["maturity"] += 1)
	growth.crop_harvesting.connect(func() -> void: event_counts["harvest"] += 1)

	for day in range(1, 6):
		assert_true(growth.mark_watered())
		growth.on_time_tick_day(day)
		if day == 1:
			assert_eq(growth.current_growth_state, DataTypes.GrowthStates.Germination)

	growth.on_time_tick_day(6)
	assert_eq(growth.current_growth_state, DataTypes.GrowthStates.Harvesting)
	assert_eq(event_counts["maturity"], 1)
	assert_eq(event_counts["harvest"], 1)


## 验证番茄场景使用 5 天配置，避免作物文件与成长组件默认值漂移。
func test_tomato_scene_uses_five_effective_watering_days() -> void:
	var tomato := track(TomatoScene.instantiate())
	var growth := tomato.get_node("GrowthCycleComponent") as GrowthCycleComponent
	assert_true(growth != null)
	assert_eq(growth.days_until_harvest, 5)
