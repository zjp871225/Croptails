extends Node2D

@export_range(1.0, 1000.0, 1.0) var validation_game_speed: float = 200.0
@export_range(0, 20, 1) var validation_corn_count: int = 2

var _previous_game_speed: float
var _previous_inventory: Dictionary


## 进入鸡验证场景时启用高速时钟并注入可恢复的测试玉米，便于观察产蛋与喂食。
func _ready() -> void:
	_previous_game_speed = DayAndNightCycleManager.game_speed
	_previous_inventory = InventoryManager.inventory.duplicate(true)
	DayAndNightCycleManager.game_speed = validation_game_speed
	for _index in range(validation_corn_count):
		InventoryManager.add_collectable("corn")


## 离开验证场景时恢复原游戏速度和背包，避免测试设置污染其他场景。
func _exit_tree() -> void:
	DayAndNightCycleManager.game_speed = _previous_game_speed
	InventoryManager.inventory = _previous_inventory
	InventoryManager.inventory_changed.emit()
