class_name SceneUtil


## Create nodes with a one-liner and chain builder functions to their creation.
static func construct(type: Node, root: Node) -> Node:
    var n = type.new()
    root.add_child(n)
    return n
