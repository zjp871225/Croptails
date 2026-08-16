extends Node

var inventory: Dictionary = Dictionary()

signal inventory_changed

func add_collectable(collectable_name: String) -> void:
	inventory[collectable_name] = inventory.get_or_add(collectable_name, 0) + 1
	inventory_changed.emit()


func has_item(item_name: String, count: int = 1) -> bool:
	return count > 0 and inventory.get(item_name, 0) >= count


func remove_collectable(item_name: String, count: int = 1) -> bool:
	if not has_item(item_name, count):
		return false

	inventory[item_name] -= count
	if inventory[item_name] == 0:
		inventory.erase(item_name)

	inventory_changed.emit()
	return true
