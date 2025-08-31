extends Node2D


@export var gridlayer : TileMapLayer

var steam_level := 0


func _ready():
    $Movement.vent_init(self)
    start_turn()


func start_turn():
    ui_fill_steam()
    ui_pick_action()


func ui_fill_steam():
    steam_level = randi() % 10 + 1
    #~ $UI/SteamMeter.text = str(steam_level)


func ui_pick_action():
    # show action ui
    # signals for each action
    pass


func action_move():
    pass
    #~ $Movement.move()


func _process(dt: float):
    $Movement.tick(dt, self)
