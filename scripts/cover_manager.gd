class_name CoverManager
extends Node3D

func _ready() -> void:
    _add_cover(Vector3(-8, 0, -3), Vector3(2.4, 1.5, 1.0))
    _add_cover(Vector3(7, 0, -7), Vector3(3.0, 1.2, 1.0))
    _add_cover(Vector3(8, 0, 5), Vector3(1.5, 1.8, 1.0))
    _add_cover(Vector3(-7, 0, 7), Vector3(2.0, 1.0, 1.0))

func _add_cover(pos: Vector3, size: Vector3) -> void:
    var prop := StaticBody3D.new()
    prop.name = "CoverProp"
    prop.position = pos + Vector3(0, size.y * 0.5, 0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    prop.add_child(collision)
    var visual := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.32, 0.38, 0.43)
    visual.material_override = material
    prop.add_child(visual)
    add_child(prop)
    var point := Marker3D.new()
    point.name = "CoverPoint"
    point.position = pos + Vector3(0, 0.1, 0)
    point.add_to_group("gbg_cover")
    add_child(point)
