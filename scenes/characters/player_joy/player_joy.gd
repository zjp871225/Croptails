class_name PlayerJoyPad
extends CharacterBody2D

@export var current_tool: DataTypes.Tools = DataTypes.Tools.None

@onready var hit_component: HitComponent = $HitComponent
@onready var joystick = $"../joystick"
@onready var hit_button: TextureButton = get_node_or_null("../GameScreen/HitButton")

var player_direction: Vector2
var is_press_hit_button: bool = false


func _ready() -> void:
	player_direction = Vector2.ZERO
	ToolManager.tool_selected.connect(on_tool_selected)
	if hit_button != null:
		hit_button.button_down.connect(_on_hit_button_down)
		hit_button.button_up.connect(_on_hit_button_up)


func on_tool_selected(tool: DataTypes.Tools) -> void:
	current_tool = tool
	hit_component.current_tool = tool

func _physics_process(_delta: float) -> void:
	player_direction = joystick.get_now_pos()


func _on_hit_button_down() -> void:
	is_press_hit_button = true


func _on_hit_button_up() -> void:
	is_press_hit_button = false
