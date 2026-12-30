extends Node3D

var camera: Camera3D
var player_rig: Node3D
var current_vehicle: SandboxVehicle
var tool: RCV4
var hud: Label
var map_manager := MapManager.new()
var weapon_manager := WeaponManager.new()
var impact_fx := BloodFX.new()
var viewmodel: Node3D
var viewmodel_clock := 0.0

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
    _build_viewmodel()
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

func _process(delta: float) -> void:
    viewmodel_clock += delta
    if is_instance_valid(viewmodel) and current_vehicle == null:
        var moving := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
        var bob := sin(viewmodel_clock * (10.0 if moving else 2.2)) * (0.012 if moving else 0.003)
        viewmodel.position.y = -0.34 + absf(bob)
        viewmodel.position.x = 0.38 + bob * 0.45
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


func _build_viewmodel() -> void:
    viewmodel = Node3D.new()
    viewmodel.name = "FirstPersonArmsAndEquipment"
    viewmodel.position = Vector3(0.38, -0.34, -0.72)
    viewmodel.rotation_degrees = Vector3(-3.0, -5.0, -2.0)
    camera.add_child(viewmodel)

    var skin := _vm_material(Color(0.72, 0.48, 0.32))
    var glove := _vm_material(Color(0.055, 0.075, 0.095))
    var sleeve := _vm_material(Color(0.12, 0.16, 0.20))
    var armor := _vm_material(Color(0.075, 0.09, 0.12), 0.45)
    var metal := _vm_material(Color(0.28, 0.34, 0.39), 0.72)
    var dark := _vm_material(Color(0.018, 0.026, 0.035), 0.38)
    var cyan := _vm_material(Color(0.05, 0.86, 0.95), 0.55, true)

    # Sleeves and forearms frame the weapon from the lower corners.
    _vm_box(Vector3(0.30, -0.29, 0.10), Vector3(0.22, 0.22, 0.42), sleeve, Vector3(-12, 0, -17))
    _vm_box(Vector3(0.27, -0.20, -0.08), Vector3(0.17, 0.16, 0.28), skin, Vector3(-18, 0, -12))
    _vm_box(Vector3(0.25, -0.16, -0.19), Vector3(0.19, 0.12, 0.15), glove, Vector3(-10, 0, -12))
    _vm_box(Vector3(-0.25, -0.31, 0.16), Vector3(0.21, 0.22, 0.40), sleeve, Vector3(-8, 0, 19))
    _vm_box(Vector3(-0.16, -0.22, -0.02), Vector3(0.17, 0.15, 0.30), skin, Vector3(-25, 0, 24))
    _vm_box(Vector3(-0.08, -0.13, -0.18), Vector3(0.20, 0.12, 0.17), glove, Vector3(-8, 0, 18))
    for finger in range(3):
        _vm_box(Vector3(-0.13 + finger * 0.045, -0.19, -0.27), Vector3(0.035, 0.045, 0.12), glove, Vector3(-18, 0, 0))

    # Fictional compact energy tool: layered shell, luminous core and stylized muzzle.
    _vm_box(Vector3(0.045, -0.035, -0.22), Vector3(0.30, 0.19, 0.46), armor)
    _vm_box(Vector3(0.045, 0.015, -0.25), Vector3(0.23, 0.055, 0.34), metal)
    _vm_box(Vector3(0.045, 0.055, -0.34), Vector3(0.16, 0.035, 0.28), dark)
    _vm_box(Vector3(0.045, 0.045, -0.55), Vector3(0.19, 0.10, 0.18), armor)
    _vm_box(Vector3(0.045, 0.045, -0.66), Vector3(0.13, 0.065, 0.055), metal)
    _vm_box(Vector3(0.045, 0.048, -0.695), Vector3(0.075, 0.035, 0.018), cyan)
    _vm_box(Vector3(0.045, -0.17, -0.10), Vector3(0.13, 0.24, 0.16), dark, Vector3(-18, 0, 0))
    _vm_box(Vector3(0.045, -0.285, -0.12), Vector3(0.17, 0.045, 0.19), metal)
    _vm_box(Vector3(0.045, -0.055, -0.30), Vector3(0.12, 0.018, 0.25), cyan)
    _vm_box(Vector3(-0.075, -0.015, -0.27), Vector3(0.035, 0.075, 0.31), metal)
    _vm_box(Vector3(0.165, -0.015, -0.27), Vector3(0.035, 0.075, 0.31), metal)
    for side in [-1.0, 1.0]:
        _vm_box(Vector3(0.045 + side * 0.12, 0.07, -0.25), Vector3(0.045, 0.025, 0.18), cyan)
        _vm_box(Vector3(0.045 + side * 0.12, -0.08, -0.27), Vector3(0.035, 0.08, 0.18), dark)

func _vm_material(color: Color, metallic_value := 0.12, glow := false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic_value
    material.roughness = 0.32
    if glow:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = 1.8
    return material

func _vm_box(pos: Vector3, size: Vector3, material: Material, angles := Vector3.ZERO) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.rotation_degrees = angles
    item.material_override = material
    viewmodel.add_child(item)
    return item
