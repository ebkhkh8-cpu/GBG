class_name BloodFX
extends Node3D
## Stylized impact marks and particles; hard caps prevent unbounded scene growth.
@export var max_marks := 80
@export var max_particles := 160
var marks: Array[Node3D] = []
var particle_nodes: Array[CPUParticles3D] = []

func spawn_impact(point: Vector3, normal: Vector3, tint := Color(0.55, 0.12, 0.16)) -> void:
    _spawn_mark(point, normal, tint)
    _spawn_particles(point, normal, tint)

func _spawn_mark(point: Vector3, normal: Vector3, tint: Color) -> void:
    var mark := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.12
    mesh.bottom_radius = 0.12
    mesh.height = 0.008
    mark.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 1.0
    mark.material_override = material
    mark.global_position = point + normal * 0.008
    mark.look_at(point + normal, Vector3.UP)
    add_child(mark)
    marks.append(mark)
    if marks.size() > max_marks:
        var oldest: Node3D = marks.pop_front()
        oldest.queue_free()

func _spawn_particles(point: Vector3, normal: Vector3, tint: Color) -> void:
    var burst := CPUParticles3D.new()
    burst.amount = 12
    burst.lifetime = 0.45
    burst.one_shot = true
    burst.explosiveness = 1.0
    burst.direction = normal.normalized()
    burst.spread = 55.0
    burst.initial_velocity_min = 1.0
    burst.initial_velocity_max = 3.0
    burst.gravity = Vector3(0, -7.0, 0)
    burst.position = point
    var particle_mesh := SphereMesh.new()
    particle_mesh.radius = 0.025
    particle_mesh.height = 0.05
    var particle_material := StandardMaterial3D.new()
    particle_material.albedo_color = tint
    particle_mesh.material = particle_material
    burst.mesh = particle_mesh
    add_child(burst)
    particle_nodes.append(burst)
    burst.finished.connect(burst.queue_free)
    burst.emitting = true
    if particle_nodes.size() > max_particles:
        var oldest: CPUParticles3D = particle_nodes.pop_front()
        if is_instance_valid(oldest):
            oldest.queue_free()

func clear_marks() -> void:
    for mark in marks:
        if is_instance_valid(mark):
            mark.queue_free()
    marks.clear()
    for burst in particle_nodes:
        if is_instance_valid(burst):
            burst.queue_free()
    particle_nodes.clear()
