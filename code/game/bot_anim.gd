class_name BotAnim
extends Node2D


const BODY_STYLES := [
    "robot_blue",
    "robot_green",
    "robot_red",
]
const PLAYER_BODY := "robot_yellow"


var body_style := "robot_yellow"


func configure(opt):
    if opt.has('randomize'):
        body_style = Random.choose_value(BODY_STYLES)
    else:
        body_style = opt.body_style
    #~ printt(self, "selected style", body_style)


func set_facing(flip_h):
    for sprite in get_children():
        sprite.flip_h = flip_h


func idle():
    drive()
    # No idle animation, so just freeze.
    $Body.stop()


func drive():
    $Body.play(body_style + "_drive_loop")


func attack():
    $Body.play(body_style + "_jump")


func hurt():
    $Body.play(body_style + "_hurt")
