class_name NonPlayableCharacter
extends CharacterBody2D

@export var min_walk_cycle: int = 2
@export var max_walk_cycle: int = 6
@export var inventory_service: Node

var walk_cycles: int
var current_walk_cycle: int
var fed_today: bool = false
var affection: int = 0
var _care_tracked_day: int = -1

signal fed


## 检查动物是否具备当日喂食条件；库存服务缺失或没有玉米时安全返回 false。
func can_feed() -> bool:
	if fed_today:
		return false
	var service := _resolve_inventory_service()
	return (
		is_instance_valid(service)
		and service.has_method("has_item")
		and bool(service.call("has_item", "corn", 1))
	)


## 原子执行一次喂食：仅在成功扣除一份玉米后更新当日状态和好感度。
func try_feed() -> bool:
	if not can_feed():
		return false
	var service := _resolve_inventory_service()
	if not service.has_method("remove_collectable"):
		return false
	if not bool(service.call("remove_collectable", "corn", 1)):
		return false

	fed_today = true
	affection = mini(affection + 1, 10)
	fed.emit()
	return true


## 日期真正变化时重置喂食状态；重复的同日信号不会清除当日照料结果。
func reset_daily_care(day: int) -> void:
	if day == _care_tracked_day:
		return
	_care_tracked_day = day
	fed_today = false


## 优先返回测试或场景注入的库存服务，正式运行时回退到 InventoryManager。
func _resolve_inventory_service() -> Node:
	if is_instance_valid(inventory_service):
		return inventory_service
	return InventoryManager
