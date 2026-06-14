class_name PlayerInputDef
extends Object

static var INPUT_MAP := {
    "gamepad":
    {
        "controls":
        {
            "jump": [JOY_BUTTON_A],
            "dash": [JOY_BUTTON_X],
            "walk_left": [Bouton.JoyAxis(JOY_AXIS_LEFT_X, -1)],
            "walk_right": [Bouton.JoyAxis(JOY_AXIS_LEFT_X, 1)],
            "walk_up": [Bouton.JoyAxis(JOY_AXIS_LEFT_Y, -1)],
            "walk_down": [Bouton.JoyAxis(JOY_AXIS_LEFT_Y, 1)],
        },
        "device": 0,
    },
    "keyboard":
    {
        "controls":
        {
            "jump": [KEY_UP, KEY_W, KEY_SPACE],
            "dash": [KEY_J],
            "walk_left": [KEY_A, KEY_LEFT],
            "walk_right": [KEY_D, KEY_RIGHT],
            "walk_up": [KEY_W, KEY_UP],
            "walk_down": [KEY_S, KEY_DOWN],
        },
    },
    "pairs":
    {
        "horizontal": ["walk_left", "walk_right"],
        "vertical": ["walk_down", "walk_up"],
    },
    "quads":
    {
        "move": ["walk_left", "walk_right", "walk_down", "walk_up"],
    },
    "deadzone": 0.5,
}
