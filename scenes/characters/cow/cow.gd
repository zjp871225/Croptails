extends NonPlayableCharacter

const MILK_SCENE := preload("res://scenes/objects/milk.tscn")

@export var milk_spawn_offset: Vector2 = Vector2(0, 4)
@export var milk_container: Node

var player_nearby: bool = false
var milked_today: bool = false
var _tracked_day: int = -1
var _feedback_tween: Tween

var _interactable_component: InteractableComponent
var _interaction_prompt: Label
var _animated_sprite: AnimatedSprite2D
var _milking_feedback: CPUParticles2D
var _feedback_timer: Timer

signal milked(milk: Node2D)


## 初始化奶牛漫步数据、可选场景节点以及每日重置信号。
func _ready() -> void:
	walk_cycles = randi_range(min_walk_cycle, max_walk_cycle)
	_resolve_scene_nodes()
	_connect_interaction_signals()
	_connect_day_signal()


## 玩家靠近时响应 interact：未喂且有玉米时优先喂食，否则尝试执行当日产奶。
func _unhandled_input(event: InputEvent) -> void:
	if not player_nearby or not event.is_action_pressed(&"interact", false):
		return
	var interaction_succeeded := false
	if not fed_today and can_feed():
		interaction_succeeded = try_feed()
	else:
		interaction_succeeded = _try_milk()
	if interaction_succeeded and is_inside_tree():
		get_viewport().set_input_as_handled()


## 安全获取牛场景中的交互、提示和反馈节点；缺失节点不会阻断场景加载。
func _resolve_scene_nodes() -> void:
	_interactable_component = get_node_or_null("InteractableComponent") as InteractableComponent
	_interaction_prompt = get_node_or_null("InteractionPrompt") as Label
	_animated_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_milking_feedback = get_node_or_null("MilkingFeedback") as CPUParticles2D
	_feedback_timer = get_node_or_null("FeedbackTimer") as Timer
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = false


## 连接玩家进入/离开奶牛交互区域的信号，重复调用不会重复订阅。
func _connect_interaction_signals() -> void:
	if not is_instance_valid(_interactable_component):
		return
	var activated := Callable(self, "_on_interactable_activated")
	var deactivated := Callable(self, "_on_interactable_deactivated")
	if not _interactable_component.is_connected("interactable_activated", activated):
		_interactable_component.connect("interactable_activated", activated)
	if not _interactable_component.is_connected("interactable_deactivated", deactivated):
		_interactable_component.connect("interactable_deactivated", deactivated)


## 连接游戏跨日信号，用于恢复当天的一次挤奶额度。
func _connect_day_signal() -> void:
	var day_callable := Callable(self, "_on_time_tick_day")
	if (
		DayAndNightCycleManager.has_signal("time_tick_day")
		and not DayAndNightCycleManager.is_connected("time_tick_day", day_callable)
	):
		DayAndNightCycleManager.connect("time_tick_day", day_callable)


## 标记玩家进入交互范围并显示临时 E 键提示。
func _on_interactable_activated() -> void:
	player_nearby = true
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = true


## 标记玩家离开交互范围并隐藏提示。
func _on_interactable_deactivated() -> void:
	player_nearby = false
	if is_instance_valid(_interaction_prompt):
		_interaction_prompt.visible = false


## 日期真正变化时重置挤奶状态；重复的同日信号不会重复重置。
func _on_time_tick_day(day: int) -> void:
	reset_daily_care(day)
	if day == _tracked_day:
		return
	_tracked_day = day
	milked_today = false


## 校验喂食状态、距离、每日额度和场景依赖，成功后生成 Milk 并播放 0.5 秒反馈。
func _try_milk() -> bool:
	if not fed_today or not player_nearby or milked_today or not is_inside_tree():
		return false

	var target_container := _resolve_milk_container()
	if target_container == null:
		return false

	var milk := MILK_SCENE.instantiate() as Node2D
	if milk == null:
		return false

	target_container.add_child(milk)
	milk.global_position = global_position + milk_spawn_offset
	milked_today = true
	_play_milking_feedback()
	milked.emit(milk)
	return true


## 优先使用显式注入容器，否则从当前主场景递归查找 Objects。
func _resolve_milk_container() -> Node:
	if is_instance_valid(milk_container):
		return milk_container
	if not is_inside_tree() or get_tree().current_scene == null:
		return null
	return get_tree().current_scene.find_child("Objects", true, false)


## 播放一次白色粒子爆发与牛身缩放，反馈总时长由 0.5 秒定时器约束。
func _play_milking_feedback() -> void:
	if is_instance_valid(_milking_feedback):
		_milking_feedback.emitting = true
		_milking_feedback.restart()
	if is_instance_valid(_feedback_timer):
		_feedback_timer.start()
	if not is_instance_valid(_animated_sprite):
		return
	if is_instance_valid(_feedback_tween):
		_feedback_tween.kill()
	_animated_sprite.scale = Vector2.ONE
	_feedback_tween = create_tween()
	_feedback_tween.tween_property(_animated_sprite, "scale", Vector2(1.12, 1.12), 0.12)
	_feedback_tween.tween_property(_animated_sprite, "scale", Vector2.ONE, 0.38)


## 反馈计时结束时强制恢复视觉状态，避免场景暂停或 Tween 中断后残留缩放。
func _on_feedback_timer_timeout() -> void:
	if is_instance_valid(_feedback_tween):
		_feedback_tween.kill()
	if is_instance_valid(_animated_sprite):
		_animated_sprite.scale = Vector2.ONE
