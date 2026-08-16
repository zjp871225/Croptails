extends Node2D

@export_range(0, 20, 1) var validation_corn_count: int = 2

var _previous_inventory: Dictionary


## 固定奶牛并注入可恢复的测试玉米，确保靠近、提示、喂食与挤奶可连续验证。
func _ready() -> void:
	_previous_inventory = InventoryManager.inventory.duplicate(true)
	for _index in range(validation_corn_count):
		InventoryManager.add_collectable("corn")
	for child: Node in $Cows.get_children():
		if child is not NonPlayableCharacter:
			continue
		var state_machine := child.get_node_or_null("StateMachine")
		if state_machine != null:
			state_machine.process_mode = Node.PROCESS_MODE_DISABLED
		(child as NonPlayableCharacter).velocity = Vector2.ZERO


## 离开测试场景时恢复原背包，避免验证用玉米和拾取产物污染其他场景。
func _exit_tree() -> void:
	InventoryManager.inventory = _previous_inventory
	InventoryManager.inventory_changed.emit()
