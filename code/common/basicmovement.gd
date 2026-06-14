extends Node2D

@export_range(1.0, 1000.0) var walk_speed := 1000.0
var block_input := false

var inputmap: Bouton


func setup_input(mapping: Dictionary):
    inputmap = Bouton.new(mapping)


func _ready() -> void:
    if not inputmap:
        printt("[Player] Creating fallback Bouton for player that consumes all inputs.", self)
        setup_input(PlayerInputDef.INPUT_MAP)


func get_input() -> Dictionary:
    if block_input:
        return {
            "move": Vector2(0, 0),
        }
    var move := inputmap.get_vector("move")
    return {
        "move": move,
    }


func _process(dt):
    var move = get_input().move
    move.y *= -1  # 2D Godot is upsidedown.
    global_position += move * walk_speed * dt
