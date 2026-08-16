extends Node2D

const TOMATO_FRAME_OFFSET := 6
const DRY_COLOR := Color(1.0, 0.92, 0.75, 1.0)

var tomato_harvest_scene = preload("res://scenes/objects/plants/tomato_harvest.tscn")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var watering_particles: GPUParticles2D = $WateringParticles
@onready var flowering_particles: GPUParticles2D = $FloweringParticles
@onready var growth_cycle_component: GrowthCycleComponent = $GrowthCycleComponent
@onready var hurt_component: HurtComponent = $HurtComponent

var growth_state: DataTypes.GrowthStates = DataTypes.GrowthStates.Seed
var is_watering: bool = false
var _farmland_manager: FarmlandManager
var _occupied_cell := Vector2i.ZERO


# 初始化番茄表现、成长信号和农田占位；缺少农田管理器时安全跳过占位。
func _ready() -> void:
	watering_particles.emitting = false
	flowering_particles.emitting = false
	hurt_component.hurt.connect(on_hurt)
	growth_cycle_component.crop_maturity.connect(on_crop_maturity)
	growth_cycle_component.crop_harvesting.connect(on_crop_harvesting)
	growth_cycle_component.moisture_changed.connect(on_moisture_changed)
	_register_farmland_occupancy()


# 离开场景时释放自己登记的农田格，避免收获后残留不可用占位。
func _exit_tree() -> void:
	if _farmland_manager != null:
		_farmland_manager.vacate_cell(_occupied_cell, self)


# 每帧将生长阶段映射到素材下排番茄帧，并在成熟阶段显示开花粒子。
func _process(_delta: float) -> void:
	growth_state = growth_cycle_component.get_current_growth_state()
	sprite_2d.frame = TOMATO_FRAME_OFFSET + growth_state
	if growth_state == DataTypes.GrowthStates.Maturity:
		flowering_particles.emitting = true


# 处理浇水命中；一次浇水表现完成前锁定重复触发，成功后登记当日水分。
func on_hurt(_hit_damage: int) -> void:
	if growth_cycle_component.is_watered or is_watering:
		return

	is_watering = true
	watering_particles.emitting = true
	await get_tree().create_timer(5.0).timeout
	watering_particles.emitting = false
	growth_cycle_component.mark_watered()
	is_watering = false


# 番茄首次达到成熟阶段时开启开花表现。
func on_crop_maturity() -> void:
	flowering_particles.emitting = true


# 收到一次性收获事件后安排番茄掉落物生成，并销毁作物释放占位。
func on_crop_harvesting() -> void:
	call_deferred("add_tomato_harvest_scene")
	queue_free()


# 在原位置创建可拾取番茄；父节点已离开场景时安全取消。
func add_tomato_harvest_scene() -> void:
	var crop_parent := get_parent()
	if crop_parent == null:
		return
	var tomato_harvest_instance := tomato_harvest_scene.instantiate() as Node2D
	tomato_harvest_instance.global_position = global_position
	crop_parent.add_child(tomato_harvest_instance)


# 根据每日水分状态切换正常色与干燥提示色。
func on_moisture_changed(is_wet: bool) -> void:
	sprite_2d.modulate = Color.WHITE if is_wet else DRY_COLOR


# 将根节点位置换算为草地格坐标，并向当前场景农田管理器登记占位。
func _register_farmland_occupancy() -> void:
	_farmland_manager = get_tree().get_first_node_in_group("farmland_manager") as FarmlandManager
	if _farmland_manager == null or _farmland_manager.ground_layer == null:
		return
	var ground_layer := _farmland_manager.ground_layer
	_occupied_cell = ground_layer.local_to_map(ground_layer.to_local(global_position))
	_farmland_manager.occupy_cell(_occupied_cell, self)
