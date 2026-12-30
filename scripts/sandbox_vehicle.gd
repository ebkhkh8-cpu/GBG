class_name SandboxVehicle
extends CharacterBody3D
## Stylized arcade vehicle with animated doors, drift steering and visual dents.
enum Kind { ZHIGULI, PITBIKE }
@export var kind := Kind.ZHIGULI
@export var locked := false
@export var drive_speed := 17.0
@export var acceleration := 11.0
@export var turn_rate := 1.8
var speed := 0.0
var steering := 0.0
var door_open := false
var handle_detached := false
var handle_timer := 0.0
var door_pivot: Node3D
var body_mesh: MeshInstance3D
var handle_mesh: MeshInstance3D
var wheels: Array[MeshInstance3D] = []
var driver: Node3D
var npc_escape := false
var npc_escape_direction := Vector3.ZERO
var damage_level := 0
var wheel_spin := 0.0

func _ready() -> void:
    add_to_group("gbg_vehicle")
    if kind == Kind.PITBIKE:
        drive_speed = 13.0
    _build_vehicle()

func _physics_process(delta: float) -> void:
    if npc_escape and is_instance_valid(driver):
        var local_dir := global_basis.inverse() * npc_escape_direction
        steering = clampf(-local_dir.x, -1.0, 1.0)
        speed = move_toward(speed, drive_speed * 0.8, acceleration * delta)
    elif driver == null:
        speed = move_toward(speed, 0.0, acceleration * delta)
    else:
        var throttle := Input.get_action_strength("vehicle_accel") - Input.get_action_strength("vehicle_brake")
        steering = move_toward(steering, Input.get_action_strength("vehicle_right") - Input.get_action_strength("vehicle_left"), 4.0 * delta)
        speed = move_toward(speed, throttle * drive_speed, acceleration * delta)
        if Input.is_action_just_pressed("vehicle_door"):
            toggle_door()
        if Input.is_action_just_pressed("vehicle_exit"):
            exit_driver()
    var grip := 1.0 if absf(steering) < 0.35 else 0.72
    rotation.y += steering * turn_rate * clampf(absf(speed) / maxf(drive_speed, 1.0), 0.0, 1.0) * delta
    var forward := -global_basis.z
    velocity.x = forward.x * speed * grip
    velocity.z = forward.z * speed * grip
    velocity.y = -0.5 if is_on_floor() else velocity.y - 22.0 * delta
    move_and_slide()
    wheel_spin += speed * delta * 1.7
    for wheel in wheels:
        wheel.rotation.x = wheel_spin
    rotation.z = lerpf(rotation.z, -steering * 0.08 if absf(speed) > 7.0 else 0.0, 2.5 * delta)

func toggle_door() -> void:
    if locked or door_pivot == null:
        return
    door_open = not door_open
    var tween := create_tween()
    tween.tween_property(door_pivot, "rotation:y", deg_to_rad(-62.0 if door_open else 0.0), 0.28)

func npc_try_open(npc: Node3D) -> bool:
    if not locked:
        if not door_open:
            toggle_door()
        driver = npc
        npc_escape = true
        npc_escape_direction = (global_position - npc.global_position).normalized()
        return true
    handle_timer += 0.8
    if handle_timer >= 3.0 and not handle_detached:
        handle_detached = true
        if is_instance_valid(handle_mesh):
            handle_mesh.visible = false
    return false

func exit_driver() -> void:
    if is_instance_valid(driver):
        driver.global_position = global_position + global_basis.x * 2.0 + Vector3.UP * 0.2
    driver = null
    npc_escape = false
    speed = 0.0
    if door_open:
        toggle_door()

func apply_visual_damage(amount := 1) -> void:
    damage_level = mini(4, damage_level + maxi(1, amount))
    if body_mesh:
        body_mesh.scale.y = 1.0 - 0.025 * damage_level
        body_mesh.position.y = -0.02 * damage_level
        (body_mesh.material_override as StandardMaterial3D).albedo_color = Color(0.72, 0.12, 0.08).darkened(0.04 * damage_level)

func _build_vehicle() -> void:
    var root := Node3D.new()
    add_child(root)
    var paint := Color(0.72, 0.12, 0.08) if kind == Kind.ZHIGULI else Color(0.95, 0.34, 0.04)
    if kind == Kind.ZHIGULI:
        body_mesh = _part(root, Vector3(0, 0.72, 0), Vector3(1.85, 0.55, 3.9), paint)
        # Cabin glass, roof and trim.
        _part(root, Vector3(0, 1.22, -0.12), Vector3(1.55, 0.72, 1.85), Color(0.12, 0.25, 0.34))
        _part(root, Vector3(0, 1.62, -0.12), Vector3(1.48, 0.10, 1.72), Color(0.68, 0.68, 0.66))
        _part(root, Vector3(0, 1.24, -1.02), Vector3(1.38, 0.48, 0.035), Color(0.18, 0.32, 0.39))
        _part(root, Vector3(0, 1.24, 0.80), Vector3(1.38, 0.48, 0.035), Color(0.16, 0.28, 0.35))
        for side in [-1.0, 1.0]:
            _part(root, Vector3(side * 0.79, 1.28, -0.12), Vector3(0.035, 0.42, 1.55), Color(0.12, 0.15, 0.17))
            _part(root, Vector3(side * 0.97, 1.30, -0.72), Vector3(0.24, 0.16, 0.28), Color(0.12, 0.12, 0.13))
            _part(root, Vector3(side * 1.08, 1.38, -0.72), Vector3(0.16, 0.08, 0.18), Color(0.58, 0.68, 0.72))
        # Hood seams, side mouldings and bumpers.
        for side in [-0.62, 0.62]:
            _part(root, Vector3(side, 1.005, -1.48), Vector3(0.025, 0.012, 0.78), Color(0.35, 0.07, 0.05))
            _part(root, Vector3(side * 1.48, 0.70, 0.05), Vector3(0.035, 0.07, 2.85), Color(0.78, 0.78, 0.75))
        for z in [-1.42, 1.42]:
            for x in [-0.98, 0.98]:
                var wheel := _part(root, Vector3(x, 0.43, z), Vector3(0.28, 0.58, 0.58), Color(0.025, 0.03, 0.035), 0.32)
                wheel.rotation.z = PI * 0.5
                wheels.append(wheel)
                var hub := _part(root, Vector3(x * 1.012, 0.43, z), Vector3(0.08, 0.30, 0.30), Color(0.62, 0.64, 0.66), 0.15)
                hub.rotation.z = PI * 0.5
                var hub_cap := _part(root, Vector3(x * 1.06, 0.43, z), Vector3(0.045, 0.13, 0.13), Color(0.16, 0.17, 0.18), 0.065)
                hub_cap.rotation.z = PI * 0.5
        for x in [-0.62, 0.62]:
            _part(root, Vector3(x, 0.9, -2.0), Vector3(0.42, 0.22, 0.08), Color(1.0, 0.82, 0.45))
            _part(root, Vector3(x, 0.9, 2.0), Vector3(0.38, 0.2, 0.08), Color(0.8, 0.03, 0.02))
        _part(root, Vector3(0, 0.48, -2.02), Vector3(1.9, 0.18, 0.16), Color(0.55, 0.58, 0.62))
        _part(root, Vector3(0, 0.48, 2.02), Vector3(1.9, 0.18, 0.16), Color(0.55, 0.58, 0.62))
        _part(root, Vector3(0, 0.76, -2.04), Vector3(1.15, 0.28, 0.035), Color(0.08, 0.09, 0.10))
        for i in range(7):
            _part(root, Vector3(-0.48 + i * 0.16, 0.76, -2.07), Vector3(0.045, 0.25, 0.035), Color(0.58, 0.60, 0.62))
        _part(root, Vector3(0.82, 0.34, 1.65), Vector3(0.12, 0.12, 0.42), Color(0.24, 0.25, 0.26), 0.06)
        _part(root, Vector3(0.82, 0.30, 1.93), Vector3(0.10, 0.10, 0.32), Color(0.30, 0.31, 0.32), 0.05)
        # Dashboard and seats are visible through the glazing.
        _part(root, Vector3(0, 1.02, -0.82), Vector3(1.30, 0.16, 0.28), Color(0.07, 0.075, 0.08))
        for x in [-0.38, 0.38]:
            _part(root, Vector3(x, 1.05, 0.28), Vector3(0.48, 0.52, 0.42), Color(0.10, 0.11, 0.12))
        door_pivot = Node3D.new()
        door_pivot.position = Vector3(-0.94, 0.95, -0.05)
        root.add_child(door_pivot)
        _part(door_pivot, Vector3(-0.02, -0.05, 0), Vector3(0.12, 0.68, 1.35), paint)
        _part(door_pivot, Vector3(-0.09, 0.12, 0), Vector3(0.04, 0.36, 1.1), Color(0.12, 0.25, 0.34))
        handle_mesh = _part(door_pivot, Vector3(-0.16, 0.02, -0.38), Vector3(0.04, 0.05, 0.18), Color(0.08, 0.08, 0.08))
        var shape := BoxShape3D.new()
        shape.size = Vector3(1.9, 1.15, 4.0)
        _add_collision(shape, Vector3(0, 0.75, 0))
    else:
        _part(root, Vector3(0, 0.9, 0), Vector3(0.22, 0.22, 1.25), paint)
        _part(root, Vector3(0, 1.18, 0.15), Vector3(0.42, 0.28, 0.58), Color(0.07, 0.07, 0.08))
        _part(root, Vector3(0, 0.72, -0.25), Vector3(0.36, 0.32, 0.42), Color(0.2, 0.22, 0.23))
        for z in [-0.92, 0.92]:
            var wheel := _part(root, Vector3(0, 0.55, z), Vector3(0.18, 0.68, 0.68), Color(0.025, 0.025, 0.03), 0.34)
            wheel.rotation.z = PI * 0.5
            wheels.append(wheel)
        _part(root, Vector3(0, 1.3, -0.72), Vector3(0.72, 0.08, 0.08), Color(0.65, 0.66, 0.68))
        _part(root, Vector3(0, 1.0, -0.82), Vector3(0.22, 0.25, 0.22), Color(1.0, 0.82, 0.42), 0.12)
        # Fork tubes, brake discs, chain guard and rear swingarm.
        for side in [-1.0, 1.0]:
            _part(root, Vector3(side * 0.12, 0.79, -0.70), Vector3(0.07, 0.62, 0.07), Color(0.64, 0.66, 0.68), 0.035)
            _part(root, Vector3(side * 0.12, 0.52, 0.90), Vector3(0.055, 0.10, 0.72), Color(0.28, 0.29, 0.30))
            var disc := _part(root, Vector3(side * 0.105, 0.55, -0.92), Vector3(0.025, 0.42, 0.42), Color(0.52, 0.54, 0.56), 0.21)
            disc.rotation.z = PI * 0.5
        _part(root, Vector3(0, 0.92, 0.88), Vector3(0.16, 0.12, 0.42), Color(0.08, 0.08, 0.09))
        _part(root, Vector3(0, 0.92, -0.25), Vector3(0.26, 0.06, 0.52), Color(0.75, 0.18, 0.03))
        _part(root, Vector3(0, 1.06, 0.42), Vector3(0.12, 0.10, 0.55), Color(0.16, 0.17, 0.18), 0.05)
        var shape := BoxShape3D.new()
        shape.size = Vector3(0.9, 1.3, 2.2)
        _add_collision(shape, Vector3(0, 0.75, 0))

func _part(parent: Node3D, pos: Vector3, size: Vector3, color: Color, radius := 0.0) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    if radius > 0.0:
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = radius
        cylinder.bottom_radius = radius
        cylinder.height = size.y
        item.mesh = cylinder
    else:
        var cube := BoxMesh.new()
        cube.size = size
        item.mesh = cube
    item.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.32
    mat.roughness = 0.48
    item.material_override = mat
    parent.add_child(item)
    return item

func _add_collision(shape: Shape3D, pos: Vector3) -> void:
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position = pos
    add_child(collision)
