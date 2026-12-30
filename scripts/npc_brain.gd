class_name NPCBrain
extends CharacterBody3D
## Non-graphic sandbox NPC: notices a nearby danger source, flees, hides, then returns.

enum Mode { IDLE, ALERT, FLEE, HIDE, RECOVER }
@export var notice_radius := 13.0
@export var flee_speed := 5.2
@export var alert_duration := 0.7
@export var hide_duration := 3.0
var mode := Mode.IDLE
var threat: Node3D
var home_position := Vector3.ZERO
var state_timer := 0.0
var hide_point := Vector3.ZERO
var body_mesh: MeshInstance3D
var status_label: Label3D

func _ready() -> void:
    home_position = global_position
    floor_snap_length = 0.35
    _build_visual()

func set_threat(source: Node3D) -> void:
    threat = source

func _physics_process(delta: float) -> void:
    if threat == null or not is_instance_valid(threat):
        velocity = Vector3.ZERO
        move_and_slide()
        return
    var distance := global_position.distance_to(threat.global_position)
    if mode in [Mode.IDLE, Mode.RECOVER] and distance < notice_radius:
        mode = Mode.ALERT
        state_timer = alert_duration
    status_label.text = ["CALM", "ALERT", "FLEE", "HIDE", "RETURN"][mode]
    match mode:
        Mode.IDLE:
            _walk_toward(home_position, delta, 0.0)
        Mode.ALERT:
            state_timer -= delta
            _face(threat.global_position)
            if state_timer <= 0.0:
                hide_point = _choose_flee_point()
                mode = Mode.FLEE
        Mode.FLEE:
            _walk_toward(hide_point, delta, flee_speed)
            if global_position.distance_to(hide_point) < 1.4:
                mode = Mode.HIDE
                state_timer = hide_duration
        Mode.HIDE:
            velocity = Vector3.ZERO
            move_and_slide()
            state_timer -= delta
            if state_timer <= 0.0 or distance > notice_radius * 1.8:
                mode = Mode.RECOVER
        Mode.RECOVER:
            _walk_toward(home_position, delta, flee_speed * 0.55)
            if global_position.distance_to(home_position) < 1.0:
                mode = Mode.IDLE

func _choose_flee_point() -> Vector3:
    var away := global_position - threat.global_position
    away.y = 0.0
    if away.length_squared() < 0.01:
        away = Vector3.RIGHT
    away = away.normalized()
    var side := Vector3(-away.z, 0.0, away.x)
    return global_position + (away + side * 0.45).normalized() * 10.0

func _walk_toward(destination: Vector3, delta: float, speed: float) -> void:
    var direction := destination - global_position
    direction.y = 0.0
    if direction.length() < 0.25 or speed <= 0.0:
        velocity = Vector3.ZERO
    else:
        velocity.x = direction.normalized().x * speed
        velocity.z = direction.normalized().z * speed
        _face(destination)
    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = -0.5
    move_and_slide()

func _face(point: Vector3) -> void:
    var flat := point - global_position
    flat.y = 0.0
    if flat.length_squared() > 0.01:
        look_at(global_position + flat, Vector3.UP)

func _build_visual() -> void:
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.55
    collision.shape = capsule
    collision.position.y = 0.78
    add_child(collision)
    body_mesh = MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.32
    mesh.height = 1.55
    body_mesh.mesh = mesh
    body_mesh.position.y = 0.78
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.35, 0.62, 0.82)
    body_mesh.material_override = material
    add_child(body_mesh)
    status_label = Label3D.new()
    status_label.position.y = 1.9
    status_label.font_size = 30
    status_label.text = "CALM"
    add_child(status_label)
