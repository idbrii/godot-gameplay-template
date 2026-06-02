class_name PhysicsLayer

# Vim conversion from layer_names in project.godot:
#   %sm/.*layer_\v(.)\="(.*)"/\=printf("const %s := 0x%x", toupper(submatch(2)), float2nr(pow(2, submatch(1)-1)))

const PLAYER   := 0x1
const ITEM     := 0x2
const PLATFORM := 0x4
const WALL     := 0x8
const ENEMY    := 0x10
