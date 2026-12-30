class_name GoreDoll
extends Node3D
## Stylized active-physics puppet. Limits energy to avoid solver explosions.

enum State { ACTIVE, STUNNED, DOWNED, RECOVERING }
@export var max_linear_speed := 18.0
@export var max_angular_speed := 12.0
@export var drive_strength := 9.0
@export var drive_damping := 2.5
var state := State.ACTIVE
var parts: Dictionary = {}
var joints: Array[Joint3D] = []
var stun_timer := 0.0
var recover_timer := 0.0
var health := 100.0

func _ready() -> void:
    _build_body()
    _build_joints()

func _physics_process(delta: float) -> void:
    if state == State.STUNNED:
        stun_timer -= delta
        if stun_timer <= 0.0:
            state = State.DOWNED
    elif state == State.DOWNED:
        recover_timer += delta
        if recover_timer > 2.0 and health > 0.0:
            state = State.RECOVERING
    elif state == State.RECOVERING:
        _drive_upright(delta)
        if _is_stable():
            state = State.ACTIVE
            recover_timer = 0.0
    if state == State.ACTIVE:
        _clamp_energy()

func apply_gameplay_hit(part_name: StringName, amount: float, impulse: Vector3, effect: StringName = &"impact") -> void:
    if not parts.has(part_name):
        return
    health = maxf(0.0, health - clampf(amount, 0.0, 30.0))
    apply_gameplay_impulse(part_name, impulse)
    if effect in [&"stun", &"flash", &"panic"]:
        apply_arcade_effect(effect, 0.8)
    if health <= 0.0:
        state = State.DOWNED

func apply_gameplay_impulse(part_name: StringName, impulse: Vector3, local_point := Vector3.ZERO) -> void:
    var body: RigidBody3D = parts.get(part_name)
    if body == null:
        return
    body.apply_impulse(impulse.limit_length(22.0), local_point)
    if impulse.length() > 8.0:
        state = State.STUNNED
        stun_timer = 0.65

func apply_arcade_effect(effect: StringName, duration := 0.8) -> void:
    if effect in [&"stun", &"flash", &"panic"]:
        state = State.STUNNED
        stun_timer = clampf(duration, 0.1, 2.5)

func _build_body() -> void:
    _add_part(&"torso", Vector3(0, 1.15, 0), Vector3(0.48, 0.7, 0.28), 5.0)
    _add_part(&"head", Vector3(0, 2.05, 0), Vector3(0.28, 0.28, 0.28), 1.2)
    _add_part(&"left_arm", Vector3(-0.55, 1.35, 0), Vector3(0.18, 0.48, 0.18), 1.0)
    _add_part(&"right_arm", Vector3(0.55, 1.35, 0), Vector3(0.18, 0.48, 0.18), 1.0)
    _add_part(&"left_leg", Vector3(-0.2, 0.35, 0), Vector3(0.22, 0.55, 0.22), 2.0)
    _add_part(&"right_leg", Vector3(0.2, 0.35, 0), Vector3(0.22, 0.55, 0.22), 2.0)

func _add_part(id: StringName, pos: Vector3, size: Vector3, mass_value: float) -> void:
    var body := RigidBody3D.new()
    body.name = String(id)
    body.position = pos
    body.mass = mass_value
    body.linear_damp = 0.8
    body.angular_damp = 2.0
    body.max_contacts_reported = 4
    var mesh := MeshInstance3D.new()
    var shape_mesh := BoxMesh.new()
    shape_mesh.size = size
    mesh.mesh = shape_mesh
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    body.add_child(collision)
    add_child(body)
    parts[id] = body

func _build_joints() -> void:
    _hinge(&"torso", &"head", Vector3(0, 1.82, 0), -0.45, 0.45)
    _hinge(&"torso", &"left_arm", Vector3(-0.35, 1.55, 0), -1.0, 1.0)
    _hinge(&"torso", &"right_arm", Vector3(0.35, 1.55, 0), -1.0, 1.0)
    _hinge(&"torso", &"left_leg", Vector3(-0.2, 0.75, 0), -0.7, 0.7)
    _hinge(&"torso", &"right_leg", Vector3(0.2, 0.75, 0), -0.7, 0.7)

func _hinge(a: StringName, b: StringName, anchor: Vector3, low: float, high: float) -> void:
    var joint := HingeJoint3D.new()
    joint.position = anchor
    joint.node_a = NodePath("../" + String(a))
    joint.node_b = NodePath("../" + String(b))
    joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
    joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, low)
    joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, high)
    add_child(joint)
    joints.append(joint)

func _drive_upright(_delta: float) -> void:
    var torso: RigidBody3D = parts[&"torso"]
    var target := Vector3.UP
    var current := torso.global_basis.y.normalized()
    var axis := current.cross(target)
    torso.apply_torque(axis * drive_strength - torso.angular_velocity * drive_damping)
    _clamp_energy()

func _clamp_energy() -> void:
    for body: RigidBody3D in parts.values():
        body.linear_velocity = body.linear_velocity.limit_length(max_linear_speed)
        body.angular_velocity = body.angular_velocity.limit_length(max_angular_speed)

func _is_stable() -> bool:
    var torso: RigidBody3D = parts[&"torso"]
    return torso.global_basis.y.dot(Vector3.UP) > 0.75 and torso.linear_velocity.length() < 1.5
