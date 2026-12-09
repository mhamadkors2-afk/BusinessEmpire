extends Node3D

const CAMERA_SCRIPT = preload("res://scripts/camera_controller.gd")

var camera_rig: Node3D
var hud_layer: CanvasLayer
var status_label: Label
var district_positions := {
	"Commercial": Vector3(0, 0, 0),
	"Restaurants": Vector3(34, 0, 0),
	"Industrial": Vector3(-34, 0, 0)
}

func _ready() -> void:
	_create_lighting()
	_create_city_ground()
	_create_camera()
	_create_districts()
	_create_hud()

func _create_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.69, 0.78)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

func _create_city_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "CityGround"
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 150)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.25, 0.27)
	material.roughness = 0.95
	ground.material_override = material
	ground.position.y = -0.15
	add_child(ground)

func _create_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.set_script(CAMERA_SCRIPT)
	add_child(camera_rig)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 58.0
	camera.position = Vector3(0, 14, 23)
	camera_rig.add_child(camera)

func _create_districts() -> void:
	_create_road(Vector3(0, 0.01, 0), Vector3(110, 0.08, 7))
	_create_road(Vector3(0, 0.02, 0), Vector3(7, 0.08, 110))
	_create_district("Commercial", district_positions["Commercial"], Color(0.30, 0.57, 0.78), 5)
	_create_district("Restaurants", district_positions["Restaurants"], Color(0.82, 0.48, 0.24), 4)
	_create_district("Industrial", district_positions["Industrial"], Color(0.48, 0.62, 0.43), 4)

func _create_road(at: Vector3, dimensions: Vector3) -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	road.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.14, 0.16)
	road.material_override = material
	road.position = at
	add_child(road)

func _create_district(title: String, origin: Vector3, district_color: Color, building_count: int) -> void:
	var title_label := Label3D.new()
	title_label.text = title.to_upper() + " DISTRICT"
	title_label.font_size = 64
	title_label.position = origin + Vector3(0, 8, -15)
	title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_label.modulate = Color(0.95, 0.94, 0.84)
	add_child(title_label)

	for index in range(building_count):
		var row := index / 3
		var column := index % 3
		var height := 4.0 + float((index * 7) % 9)
		var building := MeshInstance3D.new()
		building.name = "%s_Building_%02d" % [title, index + 1]
		var mesh := BoxMesh.new()
		mesh.size = Vector3(5.5, height, 5.5)
		building.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = district_color.lightened(float(index % 3) * 0.08)
		material.roughness = 0.72
		building.material_override = material
		building.position = origin + Vector3(float(column - 1) * 10.0, height * 0.5, float(row) * 12.0)
		add_child(building)

		var sign_label := Label3D.new()
		sign_label.text = "BUSINESS %02d" % (index + 1)
		sign_label.font_size = 24
		sign_label.position = Vector3(0, height * 0.5 + 1.0, 0)
		sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		building.add_child(sign_label)

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(285, 0)
	root.add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)

	var title := Label.new()
	title.text = "BUSINESS EMPIRE"
	title.add_theme_font_size_override("font_size", 22)
	layout.add_child(title)

	status_label = Label.new()
	status_label.text = "CITY PROTOTYPE  |  PHASE 1"
	layout.add_child(status_label)

	var district_title := Label.new()
	district_title.text = "QUICK TRAVEL"
	layout.add_child(district_title)

	for district_name in district_positions.keys():
		var button := Button.new()
		button.text = district_name
		button.pressed.connect(_on_district_selected.bind(district_name))
		layout.add_child(button)

	var controls := HBoxContainer.new()
	controls.position = Vector2(18, 590)
	root.add_child(controls)

	_add_control_button(controls, "←", Vector2(-1, 0))
	_add_control_button(controls, "→", Vector2(1, 0))
	_add_control_button(controls, "↑", Vector2(0, -1))
	_add_control_button(controls, "↓", Vector2(0, 1))

	var zoom_box := VBoxContainer.new()
	zoom_box.anchor_left = 1.0
	zoom_box.anchor_right = 1.0
	zoom_box.anchor_top = 1.0
	zoom_box.anchor_bottom = 1.0
	zoom_box.offset_left = -86
	zoom_box.offset_right = -18
	zoom_box.offset_top = -170
	zoom_box.offset_bottom = -18
	root.add_child(zoom_box)

	var zoom_in := Button.new()
	zoom_in.text = "+"
	zoom_in.custom_minimum_size = Vector2(64, 64)
	zoom_in.pressed.connect(func(): camera_rig.zoom(-2.0))
	zoom_box.add_child(zoom_in)

	var zoom_out := Button.new()
	zoom_out.text = "−"
	zoom_out.custom_minimum_size = Vector2(64, 64)
	zoom_out.pressed.connect(func(): camera_rig.zoom(2.0))
	zoom_box.add_child(zoom_out)

func _add_control_button(parent: HBoxContainer, caption: String, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(58, 58)
	button.pressed.connect(func(): camera_rig.move_direction(direction, 0.55))
	parent.add_child(button)

func _on_district_selected(district_name: String) -> void:
	var destination: Vector3 = district_positions[district_name]
	camera_rig.travel_to(destination + Vector3(0, 0, 3))
	status_label.text = "EXPLORING: " + district_name.to_upper()
