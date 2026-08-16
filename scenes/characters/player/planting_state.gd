extends NodeState

const TARGET_DISTANCE := 16.0
const IMPACT_FRAME := 1
const CORN_ITEM_NAME := "corn"
const TOMATO_ITEM_NAME := "tomato"
const CORN_SCENE := preload("res://scenes/objects/plants/corn.tscn")
const TOMATO_SCENE := preload("res://scenes/objects/plants/tomato.tscn")

@export var player: Node2D
@export var animate_sprite_2d: AnimatedSprite2D
@export var tilemap: TileMapLayer
@export var farmland_manager: FarmlandManager

var inventory_service: Node
var _selected_seed_name := ""
var _selected_crop_scene: PackedScene
var _has_applied_current_planting := false
var _is_active := false


## 监听复用的翻地动画关键帧，使一次播种动画只提交一次播种请求。
func _ready() -> void:
	if animate_sprite_2d != null and not animate_sprite_2d.frame_changed.is_connected(_on_animation_frame_changed):
		animate_sprite_2d.frame_changed.connect(_on_animation_frame_changed)


## Planting 状态没有逐帧逻辑，保留状态机统一接口。
func _on_process(_delta: float) -> void:
	pass


## Planting 状态没有物理帧逻辑，保留状态机统一接口。
func _on_physics_process(_delta: float) -> void:
	pass


## 播种动画结束后将玩家切回 Idle。
func _on_next_transitions() -> void:
	if animate_sprite_2d == null or not animate_sprite_2d.is_playing():
		transition.emit("Idle")


## 根据当前玉米工具记录本次作物，并按玩家朝向播放临时复用的翻地动画。
func _on_enter() -> void:
	_is_active = true
	_has_applied_current_planting = false
	_selected_seed_name = ""
	_selected_crop_scene = null
	if player == null or animate_sprite_2d == null:
		return
	_select_crop_for_current_tool()
	_play_directional_animation()


## 停止当前播种动画，避免离开状态后继续触发关键帧。
func _on_exit() -> void:
	_is_active = false
	if animate_sprite_2d != null:
		animate_sprite_2d.stop()


## 在动画挥落帧执行播种，并阻止同一动画多帧重复消耗种子。
func _on_animation_frame_changed() -> void:
	if not _is_active or _has_applied_current_planting or animate_sprite_2d == null:
		return
	if not String(animate_sprite_2d.animation).begins_with("tilling") or animate_sprite_2d.frame < IMPACT_FRAME:
		return
	_has_applied_current_planting = true
	_apply_planting_effect()


## 校验耕地、占位和库存后创建作物；扣除失败时回滚作物，保证失败无副作用。
func _apply_planting_effect() -> bool:
	_resolve_runtime_dependencies()
	if (
		player == null
		or tilemap == null
		or farmland_manager == null
		or inventory_service == null
		or _selected_seed_name.is_empty()
		or _selected_crop_scene == null
	):
		return false

	var target_cell := _get_target_cell()
	if not farmland_manager.can_plant(target_cell):
		return false
	if not inventory_service.has_item(_selected_seed_name):
		return false

	var crop := farmland_manager.plant_crop(target_cell, _selected_crop_scene)
	if crop == null:
		return false
	if not inventory_service.remove_collectable(_selected_seed_name):
		farmland_manager.rollback_planted_crop(target_cell, crop)
		return false
	return true


## 计算玩家面前一格的 TileMap 坐标，供播种校验和作物定位共同使用。
func _get_target_cell() -> Vector2i:
	if player == null or tilemap == null:
		return Vector2i.ZERO
	var player_direction := _get_player_direction()
	var direction := player_direction if player_direction != Vector2.ZERO else Vector2.DOWN
	var target_global_position := player.global_position + direction * TARGET_DISTANCE
	return tilemap.local_to_map(tilemap.to_local(target_global_position))


## 优先使用场景导出引用，缺失时从农田分组和 InventoryManager 补齐运行依赖。
func _resolve_runtime_dependencies() -> void:
	if farmland_manager == null and is_inside_tree():
		farmland_manager = get_tree().get_first_node_in_group("farmland_manager") as FarmlandManager
	if tilemap == null and farmland_manager != null:
		tilemap = farmland_manager.ground_layer
	if inventory_service == null:
		inventory_service = InventoryManager


## 将当前工具映射为本次播种所需的物品名和作物场景，使玉米与番茄共享同一事务化播种链。
func _select_crop_for_current_tool() -> void:
	_selected_seed_name = ""
	_selected_crop_scene = null
	if player == null:
		return
	match player.get("current_tool"):
		DataTypes.Tools.PlantCorn:
			_selected_seed_name = CORN_ITEM_NAME
			_selected_crop_scene = CORN_SCENE
		DataTypes.Tools.PlantTomato:
			_selected_seed_name = TOMATO_ITEM_NAME
			_selected_crop_scene = TOMATO_SCENE


## 按玩家朝向播放四向翻地动画，作为播种专用动画完成前的临时表现。
func _play_directional_animation() -> void:
	var direction := _get_player_direction()
	if direction == Vector2.UP:
		animate_sprite_2d.play("tilling_back")
	elif direction == Vector2.LEFT:
		animate_sprite_2d.play("tilling_left")
	elif direction == Vector2.RIGHT:
		animate_sprite_2d.play("tilling_right")
	else:
		animate_sprite_2d.play("tilling_front")


## 通过统一属性契约适配键盘 Player 与触屏 PlayerJoyPad，未知或缺失方向安全回退。
func _get_player_direction() -> Vector2:
	if player == null:
		return Vector2.ZERO
	var direction = player.get("player_direction")
	return direction if direction is Vector2 else Vector2.ZERO
