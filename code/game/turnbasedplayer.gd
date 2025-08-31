extends Node2D

const Namer = preload("res://code/util/namer.gd")


@export var gridlayer : TileMapLayer
@export var move_duration : float = 0.5

var block_input := false
var current_facing_flip := false


func _ready():
    # Ensure we start in the middle of our grid cell.
    global_position = gridlayer.snap_global_to_cell(global_position)


# Map the input to a world-space position.
func input_dir_to_dest(input_dir: Vector2):
    var neighbor = input_dir_to_neighbor_for_right_flat_hex(input_dir)
    if neighbor:
        var current_cell : Vector2i = gridlayer.global_to_cell_pos(global_position)
        var cell := gridlayer.get_neighbor_cell(current_cell, neighbor)
        return gridlayer.cell_to_global_pos(cell)
    return global_position


func matches_grid_angle(input_dir: Vector2, direction: Vector2) -> bool:
    # Divide circle of possible inputs into one segment for each side of our
    # grid shape.
    var segment := TAU/6 * 0.5
    var a = input_dir.angle_to(direction)
    return abs(a) < segment


func input_dir_to_neighbor_for_right_flat_hex(input_dir: Vector2):
    const HEX_DELTA = TAU / 6

    # For our overhead hexmap, we map the input angle to each of the 6
    # directions. Use RIGHT since that's a flat side.
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 0)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_RIGHT_SIDE
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 1)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_RIGHT_SIDE
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 2)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_LEFT_SIDE
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 3)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_LEFT_SIDE
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 4)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_LEFT_SIDE
    if matches_grid_angle(input_dir, Vector2.RIGHT.rotated(HEX_DELTA * 5)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_RIGHT_SIDE
    printt("input_dir_to_neighbor: failed to find a match.")
    return null


func input_dir_to_neighbor_for_top_flat_hex(input_dir: Vector2):
    const HEX_DELTA = TAU / 6

    # For our overhead hexmap, we map the input angle to each of the 6
    # directions. Use DOWN since that's a flat side.
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 0)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_SIDE
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 1)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_LEFT_SIDE
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 2)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_LEFT_SIDE
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 3)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_SIDE
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 4)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_RIGHT_SIDE
    if matches_grid_angle(input_dir, Vector2.DOWN.rotated(HEX_DELTA * 5)):
        return TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_RIGHT_SIDE
    printt("input_dir_to_neighbor: failed to find a match.")
    return null



func _process(_dt: float):
    var motion := Input.get_vector("move_left", "move_right", "move_up", "move_down")

    # If your perspective was closer to isometric, you should rotate the input
    # to match the iso projection so you correctly interpret diagonal inputs:
    # var iso_motion := motion.rotated(TAU * 1/10)
    var iso_motion := motion
    # Use a hefty deadzone since movement is discrete.
    const DEADZONE_SQ = 0.3*0.3
    var want_movement := iso_motion.length_squared() > DEADZONE_SQ
    $DestinationPointer.visible = want_movement
    $Effort.emitting = want_movement
    if want_movement:
        var dest = input_dir_to_dest(iso_motion)
        var delta = dest - global_position

        # HACK: Figure out what's wrong with input destination.
        $DestinationMarker.global_position = dest
        var neighbor = input_dir_to_neighbor_for_right_flat_hex(iso_motion)
        if neighbor:
            $DestinationMarker/Name.text = Namer.find_native_enum_label("TileSet", "CellNeighbor", neighbor)
        else:
            $DestinationMarker/Name.text = "invalid"

        # Display snapped input direction.
        $DestinationPointer.rotation = -delta.angle_to(Vector2.RIGHT)
        # Display exact input direction.
        #~ $DestinationPointer.rotation = -motion.angle_to(Vector2.RIGHT)

        if block_input:
            return

        dest = gridlayer.snap_global_to_cell(dest)
        var dest_tile = gridlayer.get_world_cellv(dest)
        var has_tile = dest_tile >= 0
        if has_tile:
            dest_tile = GridLayer.GroundType.SOLID
        else:
            dest_tile = GridLayer.GroundType.EMPTY

        var r_dot := delta.dot(Vector2.RIGHT)
        var flip_h := r_dot <= 0
        if absf(r_dot) > 0 and flip_h != current_facing_flip:
            current_facing_flip = flip_h
            for sprite in $Visual.get_children():
                sprite.flip_h = flip_h


        block_input = true

        var tween := create_tween()
        match dest_tile:
            GridLayer.GroundType.SOLID:
                var t := tween.tween_property(self, "global_position", delta, move_duration)
                t = t.from_current()
                t = t.as_relative()
                t = t.set_ease(Tween.EASE_IN_OUT)
                t = t.set_trans(Tween.TRANS_SINE)

            _:
                # Bounce off collision to give feedback that we recognized the input but it was invalid.
                var duration := move_duration * 0.1
                var current_pos := global_position
                var t := tween.tween_property(self, "global_position", delta * 0.1, duration)
                t = t.from_current()
                t = t.as_relative()
                t = t.set_ease(Tween.EASE_IN_OUT)
                t = t.set_trans(Tween.TRANS_SINE)
                t = tween.chain().tween_property(self, "global_position", current_pos, duration)
                t = t.from_current()
                t = t.set_ease(Tween.EASE_IN_OUT)
                t = t.set_trans(Tween.TRANS_SINE)

        await tween.finished

        block_input = false
