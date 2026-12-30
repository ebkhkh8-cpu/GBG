class_name BloodFX
extends Node3D
## Stylized impact marks only; hard caps prevent unbounded scene growth.
@export var max_marks := 80
@export var max_particles := 160
var marks: Array[Node3D] = []
var particles: Array[Node3D] = []

func spawn_impact(point: Vector3, normal: Vector3, tint := Color(0.55, 0.12, 0.16)) -> void:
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
        marks.pop_front().queue_free()

func clear_marks() -> void:
    for mark in marks:
        if is_instance_valid(mark):
            mark.queue_free()
    marks.clear()
