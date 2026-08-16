@tool
extends McpTestSuite

const InventoryManagerScript = preload("res://scripts/globals/inventory_manager.gd")
const ToolManagerScript = preload("res://scripts/globals/tool_manager.gd")


func suite_name() -> String:
	return "m0_regression"


func test_hurt_component_ignores_unrelated_area_and_accepts_matching_hit() -> void:
	var hurt_component := track(HurtComponent.new()) as HurtComponent
	hurt_component.tool = DataTypes.Tools.AxeWood
	var damages: Array[int] = []
	hurt_component.hurt.connect(func(damage: int) -> void: damages.append(damage))

	var unrelated_area := track(Area2D.new()) as Area2D
	hurt_component._on_area_entered(unrelated_area)
	assert_eq(damages.size(), 0, "Unrelated Area2D must not emit hurt")

	var hit_component := track(HitComponent.new()) as HitComponent
	hit_component.current_tool = DataTypes.Tools.AxeWood
	hit_component.hit_damage = 3
	hurt_component._on_area_entered(hit_component)
	assert_eq(damages, [3], "Matching HitComponent must emit its damage once")


func test_tool_manager_updates_state_before_notification() -> void:
	var tool_manager := track(ToolManagerScript.new())
	var observed_state: Array[DataTypes.Tools] = []
	tool_manager.tool_selected.connect(func(_tool: DataTypes.Tools) -> void: observed_state.append(tool_manager.selected_tool))

	tool_manager.select_tool(DataTypes.Tools.WaterCrops)
	assert_eq(observed_state, [DataTypes.Tools.WaterCrops])
	assert_eq(tool_manager.selected_tool, DataTypes.Tools.WaterCrops)


func test_inventory_manager_add_and_remove_contract() -> void:
	var inventory_manager := track(InventoryManagerScript.new())
	var change_count := [0]
	inventory_manager.inventory_changed.connect(func() -> void: change_count[0] += 1)

	inventory_manager.add_collectable("corn")
	inventory_manager.add_collectable("corn")
	assert_true(inventory_manager.has_item("corn", 2))
	assert_false(inventory_manager.remove_collectable("corn", 3))
	assert_eq(inventory_manager.inventory.get("corn"), 2)
	assert_true(inventory_manager.remove_collectable("corn"))
	assert_eq(inventory_manager.inventory.get("corn"), 1)
	assert_true(inventory_manager.remove_collectable("corn"))
	assert_false(inventory_manager.inventory.has("corn"), "Zero-count entries must be removed")
	assert_eq(change_count[0], 4, "Only successful add/remove operations emit inventory_changed")


func test_growth_cycle_uses_corrected_maturity_signal_name() -> void:
	var growth_cycle := track(GrowthCycleComponent.new()) as GrowthCycleComponent
	assert_true(growth_cycle.has_signal("crop_maturity"))
	assert_false(growth_cycle.has_signal("crop_marurity"))
