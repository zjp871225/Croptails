extends StaticBody2D

const LAYER_GROUND := 1
const LAYER_PLAYER := 2

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var interactable_component: InteractableComponent = $InteractableComponent

func _ready() -> void:
	interactable_component.interactable_activated.connect(on_interactable_activated)
	interactable_component.interactable_deactivated.connect(on_interactable_deactivated)
	collision_layer = LAYER_GROUND

func on_interactable_activated() -> void:
	animated_sprite_2d.play("open_door")
	# 设置为跟玩家同一个碰撞层级
	collision_layer = LAYER_PLAYER
	print("activated")

func on_interactable_deactivated() -> void:
	animated_sprite_2d.play("close_door")
	# 将碰撞层恢复跟地面一个碰撞层级
	collision_layer = LAYER_GROUND
	print("deactivated")
