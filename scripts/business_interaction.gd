extends StaticBody3D
class_name BusinessInteraction

signal selected(business_id: String)

@export var business_id: String = ""
@export var display_name: String = ""

func _ready() -> void:
	input_ray_pickable = true
	set_meta("business_id", business_id)

func select_business() -> void:
	selected.emit(business_id)
