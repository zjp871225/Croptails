extends NonPlayableCharacter

const EGG_SCENE := preload("res://scenes/objects/egg.tscn")
const MINUTES_PER_HOUR := 60
const MINUTES_PER_DAY := 24 * MINUTES_PER_HOUR

@export_range(1, 24, 1) var egg_interval_game_hours: int = 6
@export_range(1, 24, 1) var daily_egg_max: int = 2
@export_range(1, 100, 1) var global_egg_max: int = 6
@export_range(0, 8, 1) var egg_spawn_radius: int = 8
@export var egg_spawn_seed: int = 0
@export var egg_container: Node

var eggs_laid_today: int = 0
var accumulated_game_minutes: int = 0
var _tracked_day: int = -1
var _last_absolute_game_minute: int = -1
var _egg_rng := RandomNumberGenerator.new()
var player_nearby: bool = false
var _interactable_component: InteractableComponent
var _interaction_prompt: Label

signal egg_laid(egg: Node2D)


## 初始化漫步次数、产蛋随机数与游戏时钟订阅。
func _ready() -> void:
	walk_cycles = randi_range(min_walk_cycle, max_walk_cycle)
	_configure_egg_rng()
	_resolve_interaction_nodes()
	_connect_interaction_signals()
	_connect_day_and_night_signals()


## 玩家位于鸡的交互区时响应 interact；只有成功喂食才消费本次输入。
func _unhandled_input(event: InputEvent) -> void:
	if not player_nearby or not event.is_action_pressed(&"interact", false):
		return
	if try_feed():
		_settle_due_eggs()
		if is_inside_tree():
			get_viewport().set_input_as_handled()


## 安全获取鸡场景中的交互区与提示节点，缺失节点时仍允许场景加载和自动产蛋。
func _resolve_interaction_nodes() -> void:
	_interactable_component = get_node_or_null("InteractableComponent") as InteractableComponent
	_interaction_prompt = get_node_or_null("InteractionPrompt") as Label
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = false


## 连接玩家进入和离开鸡交互区的信号，避免重复调用时产生重复订阅。
func _connect_interaction_signals() -> void:
	if not is_instance_valid(_interactable_component):
		return
	var activated := Callable(self, "_on_interactable_activated")
	var deactivated := Callable(self, "_on_interactable_deactivated")
	if not _interactable_component.is_connected("interactable_activated", activated):
		_interactable_component.connect("interactable_activated", activated)
	if not _interactable_component.is_connected("interactable_deactivated", deactivated):
		_interactable_component.connect("interactable_deactivated", deactivated)


## 标记玩家进入喂食范围并显示临时 E 键提示。
func _on_interactable_activated() -> void:
	player_nearby = true
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = true


## 标记玩家离开喂食范围并隐藏临时 E 键提示。
func _on_interactable_deactivated() -> void:
	player_nearby = false
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = false


## 根据可选固定种子初始化偏移随机数，正式游戏默认使用随机序列。
func _configure_egg_rng() -> void:
	if egg_spawn_seed == 0:
		_egg_rng.randomize()
	else:
		_egg_rng.seed = egg_spawn_seed


## 连接游戏分钟与跨日信号；重复调用不会造成重复订阅。
func _connect_day_and_night_signals() -> void:
	var minute_callable := Callable(self, "_on_time_tick")
	var day_callable := Callable(self, "_on_time_tick_day")
	if (
		DayAndNightCycleManager.has_signal("time_tick")
		and not DayAndNightCycleManager.is_connected("time_tick", minute_callable)
	):
		DayAndNightCycleManager.connect("time_tick", minute_callable)
	if (
		DayAndNightCycleManager.has_signal("time_tick_day")
		and not DayAndNightCycleManager.is_connected("time_tick_day", day_callable)
	):
		DayAndNightCycleManager.connect("time_tick_day", day_callable)


## 累计相邻时钟事件之间的游戏分钟，并结算到期的产蛋次数。
func _on_time_tick(day: int, hour: int, minute: int) -> void:
	var crossed_day := day != _tracked_day
	var previous_day_was_capped := eggs_laid_today >= daily_egg_max
	if crossed_day:
		reset_daily_care(day)
		_reset_daily_egg_count(day)

	var absolute_game_minute := day * MINUTES_PER_DAY + hour * MINUTES_PER_HOUR + minute
	if _last_absolute_game_minute < 0:
		_last_absolute_game_minute = absolute_game_minute
		return

	var elapsed_minutes := absolute_game_minute - _last_absolute_game_minute
	_last_absolute_game_minute = absolute_game_minute
	if elapsed_minutes <= 0:
		return
	if crossed_day and previous_day_was_capped:
		accumulated_game_minutes = 0
		elapsed_minutes = hour * MINUTES_PER_HOUR + minute

	accumulated_game_minutes += elapsed_minutes
	_settle_due_eggs()


## 在跨日时把单鸡日产量清零；同一天的重复信号不会重复重置。
func _on_time_tick_day(day: int) -> void:
	reset_daily_care(day)
	if day != _tracked_day:
		_reset_daily_egg_count(day)


## 切换追踪日期并清空当日产蛋计数。
func _reset_daily_egg_count(day: int) -> void:
	_tracked_day = day
	eggs_laid_today = 0


## 消费已达到的产蛋间隔，并受每日上限和全局在场上限约束。
func _settle_due_eggs() -> void:
	var interval_minutes := _get_effective_egg_interval_minutes()
	if eggs_laid_today >= daily_egg_max:
		accumulated_game_minutes = 0
		return

	while accumulated_game_minutes >= interval_minutes and eggs_laid_today < daily_egg_max:
		accumulated_game_minutes -= interval_minutes
		if not _try_lay_egg():
			return

	if eggs_laid_today >= daily_egg_max:
		accumulated_game_minutes = 0


## 返回当前照料状态对应的产蛋分钟间隔；已喂食时减半且至少保留一分钟。
func _get_effective_egg_interval_minutes() -> int:
	var base_interval := maxi(egg_interval_game_hours * MINUTES_PER_HOUR, 1)
	if fed_today:
		return maxi(int(base_interval / 2.0), 1)
	return base_interval


## 在依赖完整且全局数量未满时，把一枚鸡蛋实例化到 Objects 容器。
func _try_lay_egg() -> bool:
	if not is_inside_tree() or _count_active_eggs() >= global_egg_max:
		return false

	var target_container := _resolve_egg_container()
	if target_container == null:
		return false

	var egg := EGG_SCENE.instantiate() as Node2D
	if egg == null:
		return false

	target_container.add_child(egg)
	egg.global_position = global_position + Vector2(
		_egg_rng.randi_range(-egg_spawn_radius, egg_spawn_radius),
		_egg_rng.randi_range(-egg_spawn_radius, egg_spawn_radius)
	)
	eggs_laid_today += 1
	egg_laid.emit(egg)
	return true


## 返回场景中仍有效的鸡蛋数量，已排队释放的节点不占全局上限。
func _count_active_eggs() -> int:
	if not is_inside_tree():
		return 0

	var active_egg_count := 0
	for egg: Node in get_tree().get_nodes_in_group("eggs"):
		if is_instance_valid(egg) and not egg.is_queued_for_deletion():
			active_egg_count += 1
	return active_egg_count


## 优先使用场景显式注入的容器，否则从当前主场景递归查找 Objects。
func _resolve_egg_container() -> Node:
	if is_instance_valid(egg_container):
		return egg_container
	if not is_inside_tree() or get_tree().current_scene == null:
		return null
	return get_tree().current_scene.find_child("Objects", true, false)
