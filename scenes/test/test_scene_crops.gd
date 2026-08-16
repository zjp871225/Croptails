extends Node2D

@export_range(0, 99, 1) var starting_corn: int = 3


## 每次打开农作物验收场景时提供稳定的三粒玉米种子，保证可直接走通播种流程。
func _ready() -> void:
	InventoryManager.inventory.clear()
	for _index in range(starting_corn):
		InventoryManager.add_collectable("corn")
