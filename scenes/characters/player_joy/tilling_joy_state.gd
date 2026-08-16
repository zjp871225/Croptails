extends NodeState

const TARGET_DISTANCE := 16.0
const IMPACT_FRAME := 1

@export var player:PlayerJoyPad
@export var animate_sprite_2d: AnimatedSprite2D
@export var tilemap: TileMapLayer
@export var farmland_manager: FarmlandManager

var _has_applied_current_swing := false
var _is_active := false


## 监听复用的翻地动画挥落帧，使触屏锄头与键盘版使用同一农田状态契约。
func _ready() -> void:
	if animate_sprite_2d != null and not animate_sprite_2d.frame_changed.is_connected(_on_animation_frame_changed):
		animate_sprite_2d.frame_changed.connect(_on_animation_frame_changed)


func _on_process(_delta : float) -> void:
	pass


func _on_physics_process(_delta : float) -> void:
	pass


func _on_next_transitions() -> void:
	# 如果没有播放，则切换到闲置状态
	if !animate_sprite_2d.is_playing():
		transition.emit("Idle")


func _on_enter() -> void:
	_is_active = true
	_has_applied_current_swing = false
	if player == null or animate_sprite_2d == null:
		return
	if !player.joystick.is_drag:
		var direction =player.joystick.pre_vector
		if direction == Vector2.UP:
			animate_sprite_2d.play("tilling_back")
		elif direction == Vector2.DOWN:
			animate_sprite_2d.play("tilling_front")
		elif direction == Vector2.LEFT:
			animate_sprite_2d.play("tilling_left")
		elif direction == Vector2.RIGHT:
			animate_sprite_2d.play("tilling_right")
		else:
			animate_sprite_2d.play("tilling_front")

func _on_exit() -> void:
	_is_active = false
	if animate_sprite_2d != null:
		animate_sprite_2d.stop()


## 仅在本状态活动且动画到达挥落帧时翻耕一次，避免 Planting 复用动画造成串扰。
func _on_animation_frame_changed() -> void:
	if not _is_active or _has_applied_current_swing or animate_sprite_2d == null:
		return
	if not String(animate_sprite_2d.animation).begins_with("tilling") or animate_sprite_2d.frame < IMPACT_FRAME:
		return
	_has_applied_current_swing = true
	_apply_tilling_effect()


## 使用触屏玩家面向前方一格作为农田目标；未推动摇杆时默认向下操作。
func _get_target_cell() -> Vector2i:
	if player == null or tilemap == null:
		return Vector2i.ZERO
	var direction := player.player_direction if player.player_direction != Vector2.ZERO else Vector2.DOWN
	var target_global_position := player.global_position + direction * TARGET_DISTANCE
	return tilemap.local_to_map(tilemap.to_local(target_global_position))


## 解析当前场景农田依赖并提交一次翻耕；测试或场景配置不完整时安全返回。
func _apply_tilling_effect() -> bool:
	_resolve_runtime_dependencies()
	if player == null or tilemap == null or farmland_manager == null:
		return false
	return farmland_manager.till(_get_target_cell())


## 优先使用导出引用，缺失时从农田分组解析，确保测试场景和正式场景都可复用。
func _resolve_runtime_dependencies() -> void:
	if farmland_manager == null and is_inside_tree():
		farmland_manager = get_tree().get_first_node_in_group("farmland_manager") as FarmlandManager
	if tilemap == null and farmland_manager != null:
		tilemap = farmland_manager.ground_layer
