## Instatiates a template at each location of a specific tile source id in a grid.
class_name TilePlacer
extends Node

const BUILDING_SOURCE_ID := 0

@export var template: PackedScene
@export var grid: TileMapLayer
@export var target_root: Node2D
@export var offset := Vector2.ZERO


func _ready():
    var tiles = grid.get_used_cells_by_id(BUILDING_SOURCE_ID)
    for pos in tiles:
        var node = template.instantiate()
        target_root.add_child(node)
        node.global_position = grid.cell_to_global_pos(pos) + offset
