class_name SceneUtil


## Create nodes with a one-liner and chain builder functions to their creation.
static func construct_node(type: Node, root: Node) -> Node:
    var n = type.new()
    root.add_child(n)
    return n

## Create scenes with a one-liner and chain builder functions to their creation.
static func construct_scene(type: PackedScene, root: Node) -> Node:
    var n = type.instantiate()
    root.add_child(n)
    return n
