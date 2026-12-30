class_name NPCBrain
extends CharacterBody3D
## Stylized sandbox NPC with navigation, cover seeking and procedural motion.
enum Mode { IDLE, ALERT, FLEE, HIDE, RECOVER, VEHICLE, LOCKED_WAIT }
@export var notice_radius := 14.0
@export var flee_speed := 4.8
@export var walk_speed := 2.0
@export var alert_duration := 0.55
@export var hide_duration := 3.5
var mode := Mode.IDLE
var threat: Node3D
var home_position := Vector3.ZERO
var state_timer := 0.0
var destination := Vector3.ZERO
var navigation: NavigationAgent3D
var status_label: Label3D
var visual_root: Node3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var animation_clock := 0.0
var cover_points: Array[Node3D] = []
var vehicle_target: SandboxVehicle

func _ready() -> void:
    home_position = global_position
    floor_snap_length = 0.35
    navigation = NavigationAgent3D.new()
    navigation.path_desired_distance = 0.7
    navigation.target_desired_distance = 1.0
    navigation.avoidance_enabled = false
    navigation.target_position = home_position
    add_child(navigation)
    _build_visual()
    call_deferred("_refresh_cover_points")

func set_threat(source: Node3D) -> void:
    threat = source

func hear_noise(world_position: Vector3, radius: float) -> void:
    if global_position.distance_to(world_position) <= radius and mode == Mode.IDLE:
        destination = _point_away_from(world_position, 7.0)
        mode = Mode.ALERT
        state_timer = alert_duration

func _refresh_cover_points() -> void:
    cover_points.clear()
    for node in get_tree().get_nodes_in_group("gbg_cover"):
        if node is Node3D:
            cover_points.append(node)

func _physics_process(delta: float) -> void:
    animation_clock += delta
    var distance := INF
    if is_instance_valid(threat):
        distance = global_position.distance_to(threat.global_position)
        if mode in [Mode.IDLE, Mode.RECOVER] and distance < notice_radius:
            mode = Mode.ALERT
            state_timer = alert_duration
            destination = _choose_cover_or_flee()
    match mode:
        Mode.IDLE:
            _move_to(home_position, walk_speed, delta)
        Mode.ALERT:
            state_timer -= delta
            if is_instance_valid(threat):
                _face(threat.global_position)
            if state_timer <= 0.0:
                vehicle_target = _find_nearby_vehicle()
                if vehicle_target:
                    destination = vehicle_target.global_position + vehicle_target.global_basis.x * 1.8
                elif destination == Vector3.ZERO:
                    destination = _choose_cover_or_flee()
                mode = Mode.FLEE
                navigation.target_position = destination
        Mode.FLEE:
            _move_to(destination, flee_speed, delta)
            if global_position.distance_to(destination) < 1.8:
                if is_instance_valid(vehicle_target):
                    if vehicle_target.npc_try_open(self):
                        mode = Mode.VEHICLE
                    else:
                        mode = Mode.LOCKED_WAIT
                        state_timer = 0.0
                else:
                    mode = Mode.HIDE
                    state_timer = hide_duration
                velocity = Vector3.ZERO
        Mode.LOCKED_WAIT:
            velocity = Vector3.ZERO
            move_and_slide()
            state_timer += delta
            if is_instance_valid(vehicle_target) and state_timer >= 0.8:
                state_timer = 0.0
                if vehicle_target.npc_try_open(self):
                    mode = Mode.VEHICLE
                else:
                    _face(vehicle_target.global_position)
        Mode.VEHICLE:
            velocity = Vector3.ZERO
            move_and_slide()
        Mode.HIDE:
            velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
            velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
            _apply_gravity(delta)
            move_and_slide()
            state_timer -= delta
            if state_timer <= 0.0 or not is_instance_valid(threat) or distance > notice_radius * 1.8:
                mode = Mode.RECOVER
                navigation.target_position = home_position
        Mode.RECOVER:
            _move_to(home_position, walk_speed, delta)
            if global_position.distance_to(home_position) < 1.0:
                mode = Mode.IDLE
    status_label.text = ["CALM", "ALERT", "FLEE", "HIDE", "RETURN", "ESCAPING", "LOCKED"][mode]
    _animate_visual(delta)

func _find_nearby_vehicle() -> SandboxVehicle:
    var best: SandboxVehicle
    var best_distance := 12.0
    for node in get_tree().get_nodes_in_group("gbg_vehicle"):
        if node is SandboxVehicle:
            var candidate := node as SandboxVehicle
            var distance_value := global_position.distance_to(candidate.global_position)
            if distance_value < best_distance:
                best = candidate
                best_distance = distance_value
    return best

func _choose_cover_or_flee() -> Vector3:
    var away := Vector3.RIGHT
    if is_instance_valid(threat):
        away = global_position - threat.global_position
    away.y = 0.0
    if away.length_squared() < 0.01:
        away = Vector3.RIGHT
    away = away.normalized()
    var best := global_position + away * 9.0
    var best_score := -INF
    for cover in cover_points:
        if not is_instance_valid(cover):
            continue
        var offset := cover.global_position - global_position
        var away_score := offset.normalized().dot(away) if offset.length_squared() > 0.01 else -1.0
        var score := away_score * 8.0 - offset.length()
        if score > best_score:
            best_score = score
            best = cover.global_position
    return best

func _point_away_from(source: Vector3, distance_value: float) -> Vector3:
    var direction := global_position - source
    direction.y = 0.0
    if direction.length_squared() < 0.01:
        direction = Vector3.FORWARD
    return global_position + direction.normalized() * distance_value

func _move_to(point: Vector3, speed: float, delta: float) -> void:
    if navigation.target_position.distance_to(point) > 1.5:
        navigation.target_position = point
    var next := navigation.get_next_path_position()
    var direction := next - global_position
    direction.y = 0.0
    if direction.length() > 0.2:
        velocity.x = direction.normalized().x * speed
        velocity.z = direction.normalized().z * speed
        _face(next)
    else:
        velocity.x = move_toward(velocity.x, 0.0, speed * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, speed * 5.0 * delta)
    _apply_gravity(delta)
    move_and_slide()

func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = -0.5

func _face(point: Vector3) -> void:
    var flat := point - global_position
    flat.y = 0.0
    if flat.length_squared() > 0.01:
        rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), 0.18)

func _build_visual() -> void:
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.30
    capsule.height = 1.72
    collision.shape = capsule
    collision.position.y = 0.86
    add_child(collision)

    visual_root = Node3D.new()
    add_child(visual_root)

    var variant := int(get_instance_id() % 4)
    var skin_colors := [Color(0.78, 0.57, 0.40), Color(0.55, 0.36, 0.25), Color(0.88, 0.68, 0.51), Color(0.68, 0.46, 0.32)]
    var shirt_colors := [Color(0.78, 0.69, 0.16), Color(0.10, 0.24, 0.38), Color(0.30, 0.39, 0.22), Color(0.38, 0.17, 0.14)]
    var pants_colors := [Color(0.12, 0.15, 0.19), Color(0.22, 0.20, 0.17), Color(0.10, 0.13, 0.14), Color(0.28, 0.25, 0.20)]
    var skin := _npc_material(skin_colors[variant])
    var shirt := _npc_material(shirt_colors[variant])
    var pants := _npc_material(pants_colors[variant])
    var shoes := _npc_material(Color(0.055, 0.06, 0.07))
    var trim := _npc_material(shirt_colors[variant].darkened(0.28))
    var face := _npc_material(Color(0.12, 0.085, 0.065))

    # Squared torso, neck and head in the reference game's chunky low-poly style.
    _add_box(Vector3(0, 1.08, 0), Vector3(0.53, 0.66, 0.31), shirt)
    _add_box(Vector3(0, 1.47, 0), Vector3(0.17, 0.15, 0.18), skin)
    _add_box(Vector3(0, 1.72, 0), Vector3(0.39, 0.40, 0.34), skin)
    _add_box(Vector3(0, 1.49, -0.176), Vector3(0.24, 0.07, 0.018), trim)
    _add_box(Vector3(-0.075, 1.76, -0.174), Vector3(0.035, 0.035, 0.018), face)
    _add_box(Vector3(0.075, 1.76, -0.174), Vector3(0.035, 0.035, 0.018), face)
    _add_box(Vector3(0, 1.66, -0.18), Vector3(0.06, 0.025, 0.02), face)
    # Simple hair cap and side blocks.
    _add_box(Vector3(0, 1.94, 0.015), Vector3(0.41, 0.09, 0.36), trim)
    _add_box(Vector3(-0.205, 1.78, 0), Vector3(0.045, 0.19, 0.30), trim)
    _add_box(Vector3(0.205, 1.78, 0), Vector3(0.045, 0.19, 0.30), trim)

    # Jacket seams, belt and pockets add readable silhouette at game distance.
    _add_box(Vector3(0, 1.04, -0.163), Vector3(0.035, 0.58, 0.018), trim)
    _add_box(Vector3(0, 0.78, 0), Vector3(0.50, 0.10, 0.32), trim)
    _add_box(Vector3(-0.15, 1.10, -0.17), Vector3(0.12, 0.16, 0.025), shirt.darkened(0.18))
    _add_box(Vector3(0.15, 1.10, -0.17), Vector3(0.12, 0.16, 0.025), shirt.darkened(0.18))

    # Separate pivoted limbs keep the blocky silhouette while allowing a walk cycle.
    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.34, 1.32, 0)
    visual_root.add_child(left_arm)
    _add_limb_box(left_arm, Vector3(0, -0.17, 0), Vector3(0.17, 0.39, 0.19), shirt)
    _add_limb_box(left_arm, Vector3(0, -0.43, -0.005), Vector3(0.14, 0.18, 0.15), skin)
    _add_limb_box(left_arm, Vector3(0, -0.53, -0.015), Vector3(0.13, 0.09, 0.14), skin)

    right_arm = Node3D.new()
    right_arm.position = Vector3(0.34, 1.32, 0)
    visual_root.add_child(right_arm)
    _add_limb_box(right_arm, Vector3(0, -0.17, 0), Vector3(0.17, 0.39, 0.19), shirt)
    _add_limb_box(right_arm, Vector3(0, -0.43, -0.005), Vector3(0.14, 0.18, 0.15), skin)
    _add_limb_box(right_arm, Vector3(0, -0.53, -0.015), Vector3(0.13, 0.09, 0.14), skin)

    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.14, 0.78, 0)
    visual_root.add_child(left_leg)
    _add_limb_box(left_leg, Vector3(0, -0.22, 0), Vector3(0.21, 0.43, 0.23), pants)
    _add_limb_box(left_leg, Vector3(0, -0.45, -0.045), Vector3(0.23, 0.13, 0.34), shoes)

    right_leg = Node3D.new()
    right_leg.position = Vector3(0.14, 0.78, 0)
    visual_root.add_child(right_leg)
    _add_limb_box(right_leg, Vector3(0, -0.22, 0), Vector3(0.21, 0.43, 0.23), pants)
    _add_limb_box(right_leg, Vector3(0, -0.45, -0.045), Vector3(0.23, 0.13, 0.34), shoes)

    status_label = Label3D.new()
    status_label.position.y = 2.18
    status_label.font_size = 24
    status_label.text = "CALM"
    status_label.modulate = Color(0.85, 0.94, 1.0)
    visual_root.add_child(status_label)

func _npc_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material

func _add_limb_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.material_override = material
    parent.add_child(item)
    return item

func _add_box(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    item.mesh = mesh
    item.position = pos
    item.material_override = material
    visual_root.add_child(item)
    return item

func _add_sphere(pos: Vector3, radius_value: float, material: Material) -> void:
    var item := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius_value
    mesh.height = radius_value * 2.0
    item.mesh = mesh
    item.position = pos
    item.material_override = material
    visual_root.add_child(item)

func _animate_visual(delta: float) -> void:
    var moving := Vector2(velocity.x, velocity.z).length() > 0.4
    var frequency := 11.0 if mode == Mode.FLEE else 7.0
    var amount := sin(animation_clock * frequency) * (0.34 if moving else 0.025)
    left_leg.rotation.x = amount
    right_leg.rotation.x = -amount
    left_arm.rotation.x = -amount * 0.72
    right_arm.rotation.x = amount * 0.72
    visual_root.position.y = absf(amount) * 0.035
    if mode == Mode.ALERT:
        visual_root.rotation.z = sin(animation_clock * 8.0) * 0.035
    else:
        visual_root.rotation.z = move_toward(visual_root.rotation.z, 0.0, delta)
