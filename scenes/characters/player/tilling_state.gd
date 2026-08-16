extends NodeState

const TARGET_DISTANCE := 16.0
const IMPACT_FRAME := 1

@export var player: Player
@export var animate_sprite_2d: AnimatedSprite2D
@export var hit_component_collision_shape: CollisionShape2D
@export var tilemap: TileMapLayer
@export var farmland_manager: FarmlandManager

var _has_applied_current_swing := false
var _is_active := false


# 初始化锄头命中范围，并监听动画挥落帧以触发一次翻地。
func _ready() -> void:
	if hit_component_collision_shape != null:
		hit_component_collision_shape.disabled = true
		hit_component_collision_shape.position = Vector2.ZERO
	if animate_sprite_2d != null and not animate_sprite_2d.frame_changed.is_connected(_on_animation_frame_changed):
		animate_sprite_2d.frame_changed.connect(_on_animation_frame_changed)


# Tilling 状态没有逐帧逻辑，保留状态机统一接口。
func _on_process(_delta : float) -> void:
	pass


# Tilling 状态没有物理帧逻辑，保留状态机统一接口。
func _on_physics_process(_delta : float) -> void:
	pass


# 动画结束后将玩家状态切回 Idle。
func _on_next_transitions() -> void:
	if animate_sprite_2d == null or not animate_sprite_2d.is_playing():
		transition.emit("Idle")


# 根据玩家朝向播放锄地动画，并把命中范围移动到对应方向。
func _on_enter() -> void:
	_is_active = true
	_has_applied_current_swing = false
	if player == null or animate_sprite_2d == null:
		return
	if player.player_direction == Vector2.UP:
		animate_sprite_2d.play("tilling_back")
		_set_hit_shape(Vector2(0, -18))
	elif player.player_direction == Vector2.DOWN:
		animate_sprite_2d.play("tilling_front")
		_set_hit_shape(Vector2(0, 3))
	elif player.player_direction == Vector2.LEFT:
		animate_sprite_2d.play("tilling_left")
		_set_hit_shape(Vector2(-9, 0))
	elif player.player_direction == Vector2.RIGHT:
		animate_sprite_2d.play("tilling_right")
		_set_hit_shape(Vector2(9, 0))
	else:
		animate_sprite_2d.play("tilling_front")
		_set_hit_shape(Vector2(0, 3))
	if hit_component_collision_shape != null:
		hit_component_collision_shape.disabled = false


# 停止锄地动画并关闭共享命中范围，避免退出状态后继续命中。
func _on_exit() -> void:
	_is_active = false
	if animate_sprite_2d != null:
		animate_sprite_2d.stop()
	if hit_component_collision_shape != null:
		hit_component_collision_shape.disabled = true


# 在锄地动画挥落帧调用农田管理器，并保证一次动画只执行一次。
func _on_animation_frame_changed() -> void:
	if not _is_active or _has_applied_current_swing or animate_sprite_2d == null:
		return
	if not String(animate_sprite_2d.animation).begins_with("tilling") or animate_sprite_2d.frame < IMPACT_FRAME:
		return
	_has_applied_current_swing = true
	_apply_tilling_effect()


# 计算玩家面前一格的 TileMap 坐标；依赖缺失时返回零坐标且不执行翻地。
func _get_target_cell() -> Vector2i:
	if player == null or tilemap == null:
		return Vector2i.ZERO
	var direction := player.player_direction if player.player_direction != Vector2.ZERO else Vector2.DOWN
	var target_global_position := player.global_position + direction * TARGET_DISTANCE
	return tilemap.local_to_map(tilemap.to_local(target_global_position))


# 解析当前场景的农田依赖，并把目标格交给 FarmlandManager 处理。
func _apply_tilling_effect() -> bool:
	_resolve_runtime_dependencies()
	if player == null or tilemap == null or farmland_manager == null:
		return false
	return farmland_manager.till(_get_target_cell())


# 优先使用导出引用，未配置时从当前场景的 farmland_manager 分组补齐依赖。
func _resolve_runtime_dependencies() -> void:
	if farmland_manager == null and is_inside_tree():
		farmland_manager = get_tree().get_first_node_in_group("farmland_manager") as FarmlandManager
	if tilemap == null and farmland_manager != null:
		tilemap = farmland_manager.ground_layer


# 更新共享命中范围的位置，缺少碰撞节点时保持安全返回。
func _set_hit_shape(offset: Vector2) -> void:
	if hit_component_collision_shape != null:
		hit_component_collision_shape.position = offset
