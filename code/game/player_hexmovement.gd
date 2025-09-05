extends Node2D

const CELL_NEIGHBOR_INVALID : int = -1

const Namer = preload("res://code/util/namer.gd")

signal completed_move()

enum GroundType {
    EMPTY,
    SOLID,
}

@export var anim : PlayerAnim
@export var move_duration : float = 0.5

var gridlayer : TileMapLayer
var block_input := false
var current_facing_flip := false


func vent_init(player: Node2D):
    gridlayer = player.gridlayer

    var cfg = {
        # Map GroundType to the tile id in our TileSet.
        ground_to_tile = {
            # TODO: Fill this out.
            GroundType.EMPTY: -1,
            GroundType.SOLID: 0,
        },

        ground_to_color = {
            GroundType.EMPTY: Color.WHITE,
            GroundType.SOLID: Color.RED,
        },

        group_to_tile = {
            "solid": GroundType.SOLID,
        },
    }
    gridlayer.configure(cfg)

    # Ensure we start in the middle of our grid cell.
    player.global_position = gridlayer.snap_global_to_cell(player.global_position)
    assert(position.length() < 0.01, "Don't move player_hexmovement.")
    anim.idle()


# Map the input to a world-space position.
func input_dir_to_dest(input_dir: Vector2):
    var neighbor = input_dir_to_neighbor_for_right_flat_hex(input_dir)
    if neighbor > CELL_NEIGHBOR_INVALID:
        var current_cell : Vector2i = gridlayer.global_to_cell_pos(global_position)
        var cell := gridlayer.get_neighbor_cell(current_cell, neighbor)
        return gridlayer.cell_to_global_pos(cell)
    return global_position



func _matches_grid_angle(input_dir: Vector2, direction: Vector2) -> bool:
    # Divide circle of possible inputs into one segment for each side of our
    # grid shape.
    var segment := TAU/6 * 0.5
    var a = input_dir.angle_to(direction)
    return abs(a) < segment


func _input_dir_to_neighbor_internal(input_dir: Vector2, base_direction: Vector2, neighbors):
    # For our overhead hexmap, we check the input angle against a wedge at each
    # of the 6 sides of the hex.
    const HEX_DELTA = TAU / 6

    # Each neighbour specifies an additional HEX_DELTA rotation from
    # base_direction.
    for i in neighbors.size():
        if _matches_grid_angle(input_dir, base_direction.rotated(HEX_DELTA * i)):
            return neighbors[i]

    printt("input_dir_to_neighbor: failed to find a match.")
    return CELL_NEIGHBOR_INVALID


## For an overhead hexmap with flat sides.
func input_dir_to_neighbor_for_right_flat_hex(input_dir: Vector2):
    return _input_dir_to_neighbor_internal(
        input_dir,
        Vector2.RIGHT,  # A flat side.
        [
            TileSet.CellNeighbor.CELL_NEIGHBOR_RIGHT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_RIGHT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_LEFT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_LEFT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_LEFT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_RIGHT_SIDE,
    ])


## For an overhead hexmap with flat top and bottom.
func input_dir_to_neighbor_for_top_flat_hex(input_dir: Vector2):
    return _input_dir_to_neighbor_internal(
        input_dir,
        Vector2.DOWN,  # A flat side.
        [
            TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_LEFT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_LEFT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_TOP_RIGHT_SIDE,
            TileSet.CellNeighbor.CELL_NEIGHBOR_BOTTOM_RIGHT_SIDE,
    ])



func tick(_dt: float, player: Node2D):
    var motion := Input.get_vector("move_left", "move_right", "move_up", "move_down")

    # If your perspective was closer to isometric, you should rotate the input
    # to match the iso projection so you correctly interpret diagonal inputs:
    # var iso_motion := motion.rotated(TAU * 1/10)
    var iso_motion := motion
    # Use a hefty deadzone since movement is discrete.
    const DEADZONE_SQ = 0.3*0.3
    var want_movement := iso_motion.length_squared() > DEADZONE_SQ
    $DestinationPointer.visible = want_movement
    $DestinationMarker.visible = want_movement
    $Effort.emitting = want_movement
    if want_movement:
        var dest = input_dir_to_dest(iso_motion)
        var delta = dest - player.global_position

        $DestinationMarker.global_position = dest

        # Display snapped input direction.
        $DestinationPointer.rotation = -delta.angle_to(Vector2.RIGHT)
        # Display exact input direction.
        #~ $DestinationPointer.rotation = -motion.angle_to(Vector2.RIGHT)

        if block_input:
            return

        dest = gridlayer.snap_global_to_cell(dest)

        var r_dot := delta.dot(Vector2.RIGHT)
        var flip_h := r_dot <= 0
        if absf(r_dot) > 0 and flip_h != current_facing_flip:
            current_facing_flip = flip_h
            anim.set_facing(current_facing_flip)

        move_async(player, dest, delta)


func move_async(player: Node2D, dest: Vector2, delta: Vector2):
    var dest_tile = GroundType.EMPTY
    var has_tile = gridlayer.has_tile_at_world_pos(dest)
    if has_tile:
        dest_tile = GroundType.SOLID

    block_input = true
    anim.drive()

    var tween := create_tween()
    match dest_tile:
        GroundType.SOLID:
            var t := tween.tween_property(player, "global_position", delta, move_duration)
            t = t.from_current()
            t = t.as_relative()
            t = t.set_ease(Tween.EASE_IN_OUT)
            t = t.set_trans(Tween.TRANS_SINE)

        _:
            # Bounce off collision to give feedback that we recognized the input but it was invalid.
            var duration := move_duration * 0.1
            var current_pos := player.global_position
            var t := tween.tween_property(player, "global_position", delta * 0.1, duration)
            t = t.from_current()
            t = t.as_relative()
            t = t.set_ease(Tween.EASE_IN_OUT)
            t = t.set_trans(Tween.TRANS_SINE)
            t = tween.chain().tween_property(player, "global_position", current_pos, duration)
            t = t.from_current()
            t = t.set_ease(Tween.EASE_IN_OUT)
            t = t.set_trans(Tween.TRANS_SINE)

    await tween.finished

    anim.idle()
    block_input = false
    completed_move.emit()
