extends Node2D

@export var player_scene: PackedScene

var _active_inputs := {}


func _spawn_player():
    if not player_scene:
        push_error("Must specify player.")
        return null
    var p = player_scene.instantiate()
    printt("Created player", p)
    return p


func _unhandled_input(event: InputEvent):
    if event.is_action_pressed("spawn_player"):
        var mapping = Bouton.build_inputmap_for_device(PlayerInputDef.INPUT_MAP, event, _active_inputs)
        if not mapping:
            # Already spawned.
            return
        var p = _spawn_player()
        p.setup_input(mapping)  # Must come before add_child if they setup default map in _ready.
        add_child(p)
        get_viewport().set_input_as_handled()
