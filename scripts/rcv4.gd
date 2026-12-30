class_name RCV4
extends Node3D
## Sandbox utility: grab, toss, freeze, delete and spawn presets.
enum Mode { GRAB, TOSS, FREEZE, DELETE, SPAWN }
var mode := Mode.GRAB
var camera: Camera3D
var impact_fx: BloodFX
var held: RigidBody3D
var spawn_kind := 0
var hold_distance := 4.0
var ray_length := 35.0

func _physics_process(_delta: float) -> void:
    if is_instance_valid(held):
        held.global_position = camera.global_position + -camera.global_basis.z * hold_distance

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("rcv4_cycle"):
        mode = (mode + 1) % Mode.size()
    if event.is_action_pressed("rcv4_next_spawn"):
        spawn_kind = (spawn_kind + 1) % 3
    if event.is_action_pressed("rcv4_use"):
        _use_mode()
    if event.is_action_pressed("rcv4_release"):
        _release_held()

func _use_mode() -> void:
    var hit := _raycast()
    match mode:
        Mode.GRAB:
            if hit and hit.collider is RigidBody3D:
                _release_held()
                held = hit.collider
                held.freeze = true
        Mode.TOSS:
            if hit and hit.collider is RigidBody3D:
                var push := -camera.global_basis.z * 11.0
                var puppet := hit.collider.get_parent() as GoreDoll
                if puppet:
                    puppet.apply_gameplay_hit(StringName(hit.collider.name), 3.0, push)
                else:
                    hit.collider.apply_central_impulse(push)
                if impact_fx:
                    impact_fx.spawn_impact(hit.position, hit.normal)
        Mode.FREEZE:
            if hit and hit.collider is RigidBody3D:
                hit.collider.freeze = not hit.collider.freeze
        Mode.DELETE:
            if hit and hit.collider is Node3D and hit.collider != self:
                hit.collider.queue_free()
        Mode.SPAWN:
            _spawn_preset()

func _spawn_preset() -> void:
    var at := camera.global_position + -camera.global_basis.z * 4.0
    if spawn_kind == 0:
        var doll := GoreDoll.new()
        doll.position = Vector3(at.x, 0.05, at.z)
        get_tree().current_scene.add_child(doll)
    elif spawn_kind == 1:
        var prop := RigidBody3D.new()
        prop.name = "SandboxProp"
        prop.position = at
        var mesh := MeshInstance3D.new()
        mesh.mesh = BoxMesh.new()
        prop.add_child(mesh)
        var shape := CollisionShape3D.new()
        shape.shape = BoxShape3D.new()
        prop.add_child(shape)
        get_tree().current_scene.add_child(prop)
    else:
        var pickup := Area3D.new()
        pickup.name = "EquipmentPickup"
        pickup.position = at
        var visual := MeshInstance3D.new()
        var token := SphereMesh.new()
        token.radius = 0.22
        token.height = 0.44
        visual.mesh = token
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.25, 0.75, 1.0)
        visual.material_override = material
        pickup.add_child(visual)
        var collision := CollisionShape3D.new()
        collision.shape = SphereShape3D.new()
        pickup.add_child(collision)
        get_tree().current_scene.add_child(pickup)

func _release_held() -> void:
    if is_instance_valid(held):
        held.freeze = false
    held = null

func _raycast() -> Dictionary:
    var from := camera.global_position
    var to := from + -camera.global_basis.z * ray_length
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [self]
    return get_world_3d().direct_space_state.intersect_ray(query)

func mode_label() -> String:
    var label: String = "RCV4 / " + str(Mode.keys()[mode])
    if mode == Mode.SPAWN:
        label += " / " + ["GoreDoll", "Prop", "Equipment"][spawn_kind]
    return label
