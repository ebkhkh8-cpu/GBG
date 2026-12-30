extends Node3D

var camera: Camera3D
var player_rig: Node3D
var current_vehicle: SandboxVehicle
var tool: RCV4
var hud: Label
var map_manager := MapManager.new()
var weapon_manager := WeaponManager.new()
var impact_fx := BloodFX.new()

func _ready() -> void:
    _setup_controls()
    add_child(map_manager)
    add_child(weapon_manager)
    add_child(impact_fx)
    map_manager.load_map("test_yard", self)
    var cover_manager := CoverManager.new()
    cover_manager.name = "CoverManager"
    add_child(cover_manager)
    _create_navigation_area()
    _make_player_camera()
    _make_lighting()
    tool = RCV4.new()
    tool.camera = camera
    tool.impact_fx = impact_fx
    add_child(tool)
    _make_hud()
    _setup_vehicle_controls()
    _spawn_vehicles()
    var doll := GoreDoll.new()
    doll.position = map_manager.get_spawn_point(0) + Vector3(0, 0.05, 0)
    add_child(doll)
    _spawn_test_npcs(doll)
    print("GBG vertical slice ready | equipment: ", weapon_manager.catalog.size())


func _create_navigation_area() -> void:
    var region := NavigationRegion3D.new()
    region.name = "TestYardNavigation"
    var nav_mesh := NavigationMesh.new()
    nav_mesh.vertices = PackedVector3Array([
        Vector3(-15, 0.02, -15), Vector3(15, 0.02, -15),
        Vector3(15, 0.02, 15), Vector3(-15, 0.02, 15)
    ])
    nav_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
    region.navigation_mesh = nav_mesh
    add_child(region)

func _spawn_test_npcs(threat_source: Node3D) -> void:
    for i in range(3):
        var npc := NPCBrain.new()
        npc.name = "SandboxNPC_%d" % (i + 1)
        npc.position = Vector3(-5.0 + float(i) * 5.0, 0.1, -5.0)
        npc.set_threat(threat_source)
        add_child(npc)

func _spawn_vehicles() -> void:
    var car := SandboxVehicle.new()
    car.name = "Zhiguli"
    car.kind = SandboxVehicle.Kind.ZHIGULI
    car.position = Vector3(5, 0.1, 1)
    car.locked = true
    add_child(car)
    var bike := SandboxVehicle.new()
    bike.name = "Pitbike"
    bike.kind = SandboxVehicle.Kind.PITBIKE
    bike.position = Vector3(-5, 0.1, 2)
    bike.locked = false
    add_child(bike)

func _setup_vehicle_controls() -> void:
    _bind_key("vehicle_accel", KEY_W)
    _bind_key("vehicle_brake", KEY_S)
    _bind_key("vehicle_left", KEY_A)
    _bind_key("vehicle_right", KEY_D)
    _bind_key("vehicle_door", KEY_G)
    _bind_key("vehicle_exit", KEY_F)
    _bind_key("vehicle_enter", KEY_R)

func _setup_controls() -> void:
    _bind_key("rcv4_cycle", KEY_E)
    _bind_key("rcv4_next_spawn", KEY_Q)
    _bind_mouse("rcv4_use", MOUSE_BUTTON_LEFT)
    _bind_mouse("rcv4_release", MOUSE_BUTTON_RIGHT)

func _bind_key(action: StringName, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = key
    InputMap.action_add_event(action, event)

func _bind_mouse(action: StringName, button: MouseButton) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventMouseButton.new()
    event.button_index = button
    InputMap.action_add_event(action, event)

func _make_player_camera() -> void:
    var rig := Node3D.new()
    player_rig = rig
    rig.position = Vector3(0, 1.7, 5)
    add_child(rig)
    camera = Camera3D.new()
    camera.current = true
    rig.add_child(camera)
    camera.position = Vector3.ZERO
    camera.rotation.x = deg_to_rad(-5)

func _make_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.shadow_enabled = true
    add_child(sun)

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(18, 18)
    hud.add_theme_font_size_override("font_size", 18)
    layer.add_child(hud)

func _process(_delta: float) -> void:
    if current_vehicle != null and not is_instance_valid(current_vehicle.driver):
        player_rig.reparent(self)
        current_vehicle = null
    if hud and tool:
        hud.text = tool.mode_label() + "  |  Q: spawn type  |  E: mode  |  LMB: use  |  RMB: release"

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("vehicle_enter") and current_vehicle == null:
        _try_enter_vehicle()
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()

func _try_enter_vehicle() -> void:
    var best: SandboxVehicle
    var best_distance := 3.5
    for node in get_tree().get_nodes_in_group("gbg_vehicle"):
        if node is SandboxVehicle:
            var candidate := node as SandboxVehicle
            var distance_value := player_rig.global_position.distance_to(candidate.global_position)
            if distance_value < best_distance and not candidate.locked:
                best = candidate
                best_distance = distance_value
    if best:
        current_vehicle = best
        player_rig.reparent(best)
        player_rig.position = Vector3(0, 1.25, 0)
        best.driver = player_rig
