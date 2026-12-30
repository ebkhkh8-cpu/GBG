class_name WeaponManager
extends Node
## Catalog is data-driven. Values are abstract game-balance units, not real-world specs.
signal equipment_selected(item: Dictionary)
var catalog: Array[Dictionary] = []
var selected_index := 0

func _ready() -> void:
    var file := FileAccess.open("res://data/weapons.json", FileAccess.READ)
    if file:
        var parsed: Variant = JSON.parse_string(file.get_as_text())
        if parsed is Array:
            catalog.assign(parsed)

func select_item(index: int) -> void:
    if catalog.is_empty():
        return
    selected_index = posmod(index, catalog.size())
    equipment_selected.emit(catalog[selected_index])

func current_item() -> Dictionary:
    return catalog[selected_index] if not catalog.is_empty() else {}
