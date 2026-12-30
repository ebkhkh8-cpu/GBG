class_name MapManager
extends Node
signal map_loaded(map_id: String)
var maps: Array[Dictionary] = []
var active_map: Dictionary = {}

func _ready() -> void:
    var file := FileAccess.open("res://data/maps.json", FileAccess.READ)
    if file:
        var parsed: Variant = JSON.parse_string(file.get_as_text())
        if parsed is Array:
            maps.assign(parsed)

func load_map(map_id: String, world: Node3D) -> bool:
    for entry in maps:
        if entry.get("id", "") == map_id:
            active_map = entry
            var floor := StaticBody3D.new()
            floor.name = "MapFloor"
            var shape := CollisionShape3D.new()
            var box := BoxShape3D.new()
            box.size = Vector3(32, 1, 32)
            shape.shape = box
            floor.add_child(shape)
            var visual := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = box.size
            visual.mesh = mesh
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color(entry.get("floor_color", "#59616b"))
            visual.material_override = mat
            floor.add_child(visual)
            floor.position.y = -0.5
            world.add_child(floor)
            map_loaded.emit(map_id)
            return true
    push_warning("Unknown GBG map: " + map_id)
    return false
