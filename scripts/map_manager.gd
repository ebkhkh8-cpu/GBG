class_name MapManager
extends Node
signal map_loaded(map_id: String)
var maps: Array[Dictionary] = []
var active_map: Dictionary = {}
var active_root: Node3D

func _ready() -> void:
    var file := FileAccess.open("res://data/maps.json", FileAccess.READ)
    if file:
        var parsed: Variant = JSON.parse_string(file.get_as_text())
        if parsed is Array:
            maps.assign(parsed)

func available_maps() -> Array[String]:
    var ids: Array[String] = []
    for entry in maps:
        ids.append(String(entry.get("id", "")))
    return ids

func get_spawn_point(index := 0) -> Vector3:
    var points: Array = active_map.get("spawn_points", [])
    if points.is_empty():
        return Vector3(0, 0, 0)
    var point: Array = points[posmod(index, points.size())]
    return Vector3(float(point[0]), 0.0, float(point[2]))

func load_map(map_id: String, world: Node3D) -> bool:
    for entry in maps:
        if entry.get("id", "") == map_id:
            if is_instance_valid(active_root):
                active_root.queue_free()
            active_map = entry
            active_root = Node3D.new()
            active_root.name = "Map_" + map_id
            world.add_child(active_root)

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
            active_root.add_child(floor)

            var world_env := WorldEnvironment.new()
            var env := Environment.new()
            env.background_mode = Environment.BG_COLOR
            env.background_color = Color(entry.get("floor_color", "#59616b")).darkened(0.55)
            env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
            env.ambient_light_color = Color.WHITE
            env.ambient_light_energy = float(entry.get("ambient_light", 0.6))
            world_env.environment = env
            active_root.add_child(world_env)
            map_loaded.emit(map_id)
            return true
    push_warning("Unknown GBG map: " + map_id)
    return false
