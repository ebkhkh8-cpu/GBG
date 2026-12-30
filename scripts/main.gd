extends Node3D

var camera: Camera3D
var tool: RCV4
var map_manager := MapManager.new()
var weapon_manager := WeaponManager.new()

func _ready() -> void:
    add_child(map_manager)
    add_child(weapon_manager)
    map_manager.load_map("test_yard", self)
    _make_player_camera()
    tool = RCV4.new()
    tool.camera = camera
    add_child(tool)
    var doll := GoreDoll.new()
    doll.position = Vector3(0, 1.4, -4)
    add_child(doll)
    print("GBG vertical slice ready | equipment: ", weapon_manager.catalog.size())

func _make_player_camera() -> void:
    var rig := Node3D.new()
    rig.position = Vector3(0, 1.7, 5)
    add_child(rig)
    camera = Camera3D.new()
    camera.current = true
    rig.add_child(camera)
    camera.position = Vector3.ZERO
    camera.rotation.x = deg_to_rad(-5)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()
