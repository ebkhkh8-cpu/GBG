class_name RCV4
extends Node3D
## Sandbox utility. Modes: grab, toss, freeze, delete, spawn.
enum Mode { GRAB, TOSS, FREEZE, DELETE, SPAWN }
var mode := Mode.GRAB
var camera: Camera3D
var held: RigidBody3D
var hold_distance := 4.0
var ray_length := 35.0

func _process(_delta: float) -> void:
    if held and is_instance_valid(held):
        held.global_position = camera.global_position + -camera.global_basis.z * hold_distance
        held.linear_velocity = Vector3.ZERO
        held.angular_velocity = Vector3.ZERO

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("rcv4_cycle"):
        mode = (mode + 1) % 5
        print("RCV4: ", Mode.keys()[mode])
    if event.is_action_pressed("rcv4_use"):
        _use_mode()
    if event.is_action_pressed("rcv4_release"):
        held = null

func _use_mode() -> void:
    var hit := _raycast()
    match mode:
        Mode.GRAB:
            if hit and hit.collider is RigidBody3D:
                held = hit.collider
        Mode.TOSS:
            if hit and hit.collider is RigidBody3D:
                hit.collider.apply_central_impulse(-camera.global_basis.z * 11.0)
        Mode.FREEZE:
            if hit and hit.collider is RigidBody3D:
                hit.collider.freeze = not hit.collider.freeze
        Mode.DELETE:
            if hit and hit.collider is Node3D and hit.collider != self:
                hit.collider.queue_free()
        Mode.SPAWN:
            var doll := GoreDoll.new()
            doll.global_position = camera.global_position + -camera.global_basis.z * 4.0
            get_tree().current_scene.add_child(doll)

func _raycast() -> Dictionary:
    var from := camera.global_position
    var to := from + -camera.global_basis.z * ray_length
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [self]
    return get_world_3d().direct_space_state.intersect_ray(query)

func mode_label() -> String:
    return "RCV4 / " + Mode.keys()[mode]
