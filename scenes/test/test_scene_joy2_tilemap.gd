extends Node2D

@export_range(0, 99, 1) var starting_corn: int = 3


## 为触屏农耕验收场景提供可消耗的初始种子，避免影响正式背包数据约定。
func _ready() -> void:
	for _index in range(starting_corn):
		InventoryManager.add_collectable("corn")
