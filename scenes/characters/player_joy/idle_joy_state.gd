extends NodeState

@export var player: PlayerJoyPad
@export var animated_sprite_2d: AnimatedSprite2D


func _on_process(_delta: float) -> void:
    pass


func _on_physics_process(_delta: float) -> void:
    if !player.joystick.is_drag:
        var direction = player.joystick.pre_vector
        if direction == Vector2.UP:
            animated_sprite_2d.play("idle_back")
        elif direction == Vector2.DOWN:
            animated_sprite_2d.play("idle_front")
        elif direction == Vector2.LEFT:
            animated_sprite_2d.play("idle_left")
        elif direction == Vector2.RIGHT:
            animated_sprite_2d.play("idle_right")
        else:
            animated_sprite_2d.play("idle_front")


func _on_next_transitions() -> void:
    GameInputEvents.movement_input_joy(player.player_direction)
    #print("is_press:", player.is_press_hit_btn, " tool:", player.current_tool)
    if GameInputEvents.is_movement_input():
        transition.emit("Walk")
    if player.is_press_hit_button && player.current_tool == DataTypes.Tools.AxeWood:
        transition.emit("Chopping")
    if player.is_press_hit_button && player.current_tool == DataTypes.Tools.TillGround:
        transition.emit("Tilling")
    if player.is_press_hit_button && player.current_tool == DataTypes.Tools.WaterCrops:
        transition.emit("Watering")
    if player.is_press_hit_button && _is_planting_tool():
        transition.emit("Planting")


## 判断当前触屏工具是否属于可复用 Planting 状态处理的种子工具。
func _is_planting_tool() -> bool:
    return player != null && (
        player.current_tool == DataTypes.Tools.PlantCorn
        or player.current_tool == DataTypes.Tools.PlantTomato
    )


func _on_enter() -> void:
    pass


func _on_exit() -> void:
    animated_sprite_2d.stop()
