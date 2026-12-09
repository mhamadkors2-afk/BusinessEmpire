extends Node3D

const CAMERA_SCRIPT = preload("res://scripts/camera_controller.gd")
const BUSINESS_DATA := {
	"corner_store": {"title":"Corner Store","district":"commercial","position":Vector3(-10,0,2),"color":Color(0.30,0.57,0.78)},
	"fashion_shop": {"title":"Fashion Boutique","district":"commercial","position":Vector3(10,0,2),"color":Color(0.58,0.34,0.68)},
	"coffee_house": {"title":"Coffee House","district":"restaurants","position":Vector3(24,0,2),"color":Color(0.82,0.48,0.24)},
	"restaurant": {"title":"City Restaurant","district":"restaurants","position":Vector3(44,0,2),"color":Color(0.72,0.28,0.22)},
	"factory": {"title":"Manufacturing Plant","district":"industrial","position":Vector3(-44,0,2),"color":Color(0.48,0.62,0.43)},
	"delivery_company": {"title":"Delivery Company","district":"logistics","position":Vector3(-78,0,2),"color":Color(0.34,0.60,0.60)},
	"hotel": {"title":"Grand Hotel","district":"real_estate","position":Vector3(78,0,2),"color":Color(0.70,0.62,0.40)},
	"software_company": {"title":"Software Studio","district":"technology","position":Vector3(0,0,54),"color":Color(0.30,0.52,0.78)},
	"investment_firm": {"title":"Investment Firm","district":"financial","position":Vector3(0,0,-54),"color":Color(0.68,0.56,0.30)}
}

var camera_rig: Node3D
var hud_layer: CanvasLayer
var status_label: Label
var stats_label: Label
var business_panel: VBoxContainer
var selected_business_id := "corner_store"
var active_tab := "businesses"
var notice_label: Label
var notice_panel: PanelContainer
var city_root: Node3D

func _ready() -> void:
	_create_lighting()
	_create_city_ground()
	_create_camera()
	_create_districts()
	_create_business_buildings()
	_create_hud()
	GameState.state_changed.connect(_refresh_ui)
	GameState.notification_requested.connect(_show_notice)
	_refresh_ui()
	if GameState.offline_earnings_last_load > 0:
		status_label.text = "Welcome back • Offline earnings: " + GameState.format_money(GameState.offline_earnings_last_load)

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
	city_root = Node3D.new()
	city_root.name = "City"
	add_child(city_root)
	var ground := MeshInstance3D.new()
	ground.name = "CityGround"
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.25, 0.27)
	material.roughness = 0.95
	ground.material_override = material
	ground.position.y = -0.15
	city_root.add_child(ground)

func _create_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.set_script(CAMERA_SCRIPT)
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 58.0
	camera.position = Vector3(0, 14, 23)
	camera_rig.add_child(camera)
	add_child(camera_rig)

func _create_road(at: Vector3, dimensions: Vector3) -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	road.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.14, 0.16)
	road.material_override = material
	road.position = at
	city_root.add_child(road)

func _create_districts() -> void:
	_create_road(Vector3(0, 0.01, 0), Vector3(210, 0.08, 7))
	_create_road(Vector3(0, 0.02, 0), Vector3(7, 0.08, 210))
	var specs := [
		["commercial","COMMERCIAL DISTRICT",Vector3(0,0,0),Color(0.30,0.57,0.78)],
		["restaurants","RESTAURANT DISTRICT",Vector3(34,0,0),Color(0.82,0.48,0.24)],
		["industrial","INDUSTRIAL DISTRICT",Vector3(-34,0,0),Color(0.48,0.62,0.43)],
		["logistics","LOGISTICS DISTRICT",Vector3(-78,0,0),Color(0.34,0.60,0.60)],
		["real_estate","REAL ESTATE DISTRICT",Vector3(78,0,0),Color(0.70,0.62,0.40)],
		["technology","TECHNOLOGY DISTRICT",Vector3(0,0,54),Color(0.30,0.52,0.78)],
		["financial","FINANCIAL DISTRICT",Vector3(0,0,-54),Color(0.68,0.56,0.30)]
	]
	for spec in specs:
		_create_district(str(spec[0]),str(spec[1]),spec[2],spec[3])

func _create_district(id: String, title: String, origin: Vector3, tint: Color) -> void:
	var unlocked: bool = GameState.is_district_unlocked(id)
	var title_label := Label3D.new()
	title_label.text = title if unlocked else "LOCKED • " + title
	title_label.font_size = 44
	title_label.position = origin + Vector3(0, 10, -15)
	title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_label.modulate = Color(0.95, 0.94, 0.84)
	city_root.add_child(title_label)
	var pad := MeshInstance3D.new()
	pad.name = "DistrictPad_" + id
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(30, 0.2, 30)
	pad.mesh = pad_mesh
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = tint.darkened(0.45) if unlocked else Color(0.12,0.13,0.15)
	pad.material_override = pad_mat
	pad.position = origin + Vector3(0,0.02,0)
	city_root.add_child(pad)
	for i in range(3):
		var height := 5.0 + float((i * 5 + id.length()) % 12)
		var block := MeshInstance3D.new()
		var block_mesh := BoxMesh.new()
		block_mesh.size = Vector3(5.5,height,5.5)
		block.mesh = block_mesh
		var block_mat := StandardMaterial3D.new()
		block_mat.albedo_color = tint.lightened(float(i) * 0.08) if unlocked else Color(0.18,0.19,0.20)
		block.material_override = block_mat
		block.position = origin + Vector3(float(i - 1) * 10.0,height * 0.5,-8)
		city_root.add_child(block)

func _create_business_buildings() -> void:
	for business_id in BUSINESS_DATA:
		var spec: Dictionary = BUSINESS_DATA[business_id]
		var building := StaticBody3D.new()
		building.name = "Business_" + business_id
		building.set_meta("business_id", business_id)
		building.input_ray_pickable = true
		var mesh_instance := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7.0, 6.0, 7.0)
		mesh_instance.mesh = box
		var material := StandardMaterial3D.new()
		var owned: bool = bool(GameState.businesses[business_id].owned)
		material.albedo_color = spec.color if owned else spec.color.darkened(0.55)
		material.roughness = 0.68
		mesh_instance.material_override = material
		mesh_instance.position.y = 3.0
		building.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(7,6,7)
		collision.shape = shape
		collision.position.y = 3.0
		building.add_child(collision)
		building.position = spec.position
		city_root.add_child(building)
		var label := Label3D.new()
		label.text = spec.title
		label.font_size = 28
		label.position = spec.position + Vector3(0,8,0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.96,0.95,0.89)
		city_root.add_child(label)

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	hud_layer.add_child(root)
	var top := PanelContainer.new()
	top.position = Vector2(16,12)
	top.custom_minimum_size = Vector2(410,0)
	root.add_child(top)
	var top_layout := VBoxContainer.new()
	top.add_child(top_layout)
	var title := Label.new()
	title.text = "BUSINESS EMPIRE"
	title.add_theme_font_size_override("font_size",22)
	top_layout.add_child(title)
	stats_label = Label.new()
	top_layout.add_child(stats_label)
	status_label = Label.new()
	status_label.text = "Tap a building to manage it • Drag to rotate"
	top_layout.add_child(status_label)
	var currency_button := Button.new()
	currency_button.text = "Switch USD / EUR"
	currency_button.pressed.connect(_toggle_currency)
	top_layout.add_child(currency_button)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(16,150)
	root.add_child(tabs)
	for tab in ["Businesses","Districts","Staff","Investments","Missions"]:
		var button := Button.new()
		button.text = tab
		button.custom_minimum_size = Vector2(118,48)
		button.pressed.connect(_open_tab.bind(tab.to_lower()))
		tabs.add_child(button)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -330
	panel.offset_right = -12
	panel.offset_top = 12
	panel.offset_bottom = -12
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)
	business_panel = VBoxContainer.new()
	business_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(business_panel)
	var notice_panel_local := PanelContainer.new()
	notice_panel_local.anchor_left = 0.5
	notice_panel_local.anchor_right = 0.5
	notice_panel_local.offset_left = -170
	notice_panel_local.offset_right = 170
	notice_panel_local.offset_top = 18
	notice_panel_local.offset_bottom = 64
	root.add_child(notice_panel_local)
	notice_label = Label.new()
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_panel_local.add_child(notice_label)
	notice_panel = notice_panel_local
	notice_panel.visible = false

func _toggle_currency() -> void:
	GameState.set_currency("EUR" if GameState.selected_currency == "USD" else "USD")

func _open_tab(tab_name: String) -> void:
	active_tab = tab_name
	_refresh_ui()

func _refresh_ui() -> void:
	if stats_label == null:
		return
	stats_label.text = "Cash: %s   |   Net/min: %s   |   Level: %d" % [
		GameState.format_money(GameState.cash_cents),
		GameState.format_money(GameState.get_total_profit_per_minute()),
		GameState.player_level
	]
	if business_panel == null:
		return
	for child in business_panel.get_children():
		business_panel.remove_child(child)
		child.queue_free()
	match active_tab:
		"businesses": _build_business_tab()
		"districts": _build_district_tab()
		"staff": _build_staff_tab()
		"investments": _build_investment_tab()
		"missions": _build_mission_tab()

func _build_business_tab() -> void:
	_add_panel_title("BUSINESS PORTFOLIO")
	for business_id in GameState.businesses:
		var b: Dictionary = GameState.businesses[business_id]
		if not GameState.is_district_unlocked(str(b.district)):
			continue
		var row := VBoxContainer.new()
		var title := Label.new()
		title.text = str(b.name) + ("  •  Level " + str(b.level) if b.owned else "")
		row.add_child(title)
		var detail := Label.new()
		detail.text = GameState.format_money(GameState.get_business_profit_per_minute(business_id)) + "/min net" if b.owned else "Purchase: " + GameState.format_money(int(b.cost))
		row.add_child(detail)
		var action := Button.new()
		if b.owned:
			action.text = "Upgrade • " + GameState.format_money(GameState.get_upgrade_cost(business_id))
			action.pressed.connect(_upgrade_business.bind(business_id))
		else:
			action.text = "Acquire business"
			action.pressed.connect(_purchase_business.bind(business_id))
		row.add_child(action)
		business_panel.add_child(row)
		_add_separator()

func _build_district_tab() -> void:
	_add_panel_title("CITY DISTRICTS")
	for district_id in GameState.districts:
		var d: Dictionary = GameState.districts[district_id]
		var row := VBoxContainer.new()
		var label := Label.new()
		label.text = str(d.name) + ("  •  UNLOCKED" if d.unlocked else "  •  LOCKED")
		row.add_child(label)
		if not d.unlocked:
			var button := Button.new()
			button.text = "Unlock • " + GameState.format_money(int(d.cost))
			button.pressed.connect(_unlock_district.bind(district_id))
			row.add_child(button)
		else:
			var travel := Button.new()
			travel.text = "Travel to district"
			travel.pressed.connect(_travel_to_district.bind(district_id))
			row.add_child(travel)
		business_panel.add_child(row)
		_add_separator()

func _build_staff_tab() -> void:
	_add_panel_title("STAFF MANAGEMENT")
	for business_id in GameState.businesses:
		var b: Dictionary = GameState.businesses[business_id]
		if not b.owned:
			continue
		var title := Label.new()
		title.text = str(b.name) + " • " + str(b.employees) + " staff"
		business_panel.add_child(title)
		for role_id in GameState.employee_roles:
			var role: Dictionary = GameState.employee_roles[role_id]
			var hire := Button.new()
			hire.text = "Hire " + str(role.name) + " • " + GameState.format_money(int(role.hire_cost))
			hire.pressed.connect(_hire_employee.bind(business_id, role_id))
			business_panel.add_child(hire)
		if not b.manager:
			var manager := Button.new()
			manager.text = "Appoint manager • " + GameState.format_money(180000)
			manager.pressed.connect(_hire_manager.bind(business_id))
			business_panel.add_child(manager)
		_add_separator()

func _build_investment_tab() -> void:
	_add_panel_title("INVESTMENT PORTFOLIO")
	for investment_id in GameState.investments:
		var item: Dictionary = GameState.investments[investment_id]
		var label := Label.new()
		label.text = str(item.name) + " • " + str(item.shares) + " shares"
		business_panel.add_child(label)
		var buy := Button.new()
		buy.text = "Buy share • " + GameState.format_money(int(item.price))
		buy.pressed.connect(_buy_share.bind(investment_id))
		business_panel.add_child(buy)
		_add_separator()

func _build_mission_tab() -> void:
	_add_panel_title("MISSIONS & REWARDS")
	for mission_id in GameState.missions:
		var mission: Dictionary = GameState.missions[mission_id]
		var label := Label.new()
		label.text = str(mission.title) + "\n" + str(mission.description)
		business_panel.add_child(label)
		var claim := Button.new()
		claim.text = "Claim " + GameState.format_money(int(mission.reward)) if not mission.completed else "Completed"
		claim.disabled = bool(mission.completed)
		claim.pressed.connect(_claim_mission.bind(mission_id))
		business_panel.add_child(claim)
		_add_separator()

func _add_panel_title(value: String) -> void:
	var title := Label.new()
	title.text = value
	title.add_theme_font_size_override("font_size",20)
	business_panel.add_child(title)

func _add_separator() -> void:
	business_panel.add_child(HSeparator.new())

func _purchase_business(id: String) -> void:
	if GameState.purchase_business(id):
		_show_notice("Business acquired")
		_refresh_building_appearance(id)
	else:
		_show_notice("Insufficient funds or district locked")

func _upgrade_business(id: String) -> void:
	_show_notice("Upgrade successful" if GameState.upgrade_business(id) else "Insufficient funds")

func _unlock_district(id: String) -> void:
	if GameState.unlock_district(id):
		_show_notice("District unlocked")
		_refresh_district_visual(id)
	else:
		_show_notice("Insufficient funds")

func _hire_employee(business_id: String, role_id: String) -> void:
	_show_notice("Employee hired" if GameState.hire_employee(business_id, role_id) else "Cannot hire: check funds and ownership")

func _hire_manager(business_id: String) -> void:
	_show_notice("Manager appointed" if GameState.hire_manager(business_id) else "Cannot appoint manager")

func _buy_share(id: String) -> void:
	_show_notice("Share purchased" if GameState.buy_investment(id) else "Insufficient funds")

func _claim_mission(id: String) -> void:
	_show_notice("Reward claimed" if GameState.claim_mission(id) else "Mission requirements not met")

func _travel_to_district(id: String) -> void:
	var positions := {
		"commercial":Vector3(0,0,0),"restaurants":Vector3(34,0,0),"industrial":Vector3(-34,0,0),
		"logistics":Vector3(-78,0,0),"real_estate":Vector3(78,0,0),"technology":Vector3(0,0,54),"financial":Vector3(0,0,-54)
	}
	camera_rig.travel_to(positions.get(id,Vector3.ZERO))
	status_label.text = "Exploring " + str(GameState.districts[id].name)

func _refresh_building_appearance(id: String) -> void:
	var building := city_root.get_node_or_null("Business_" + id)
	if building == null:
		return
	var mesh := building.get_child(0) as MeshInstance3D
	var mat := mesh.material_override as StandardMaterial3D
	mat.albedo_color = BUSINESS_DATA[id].color

func _refresh_district_visual(id: String) -> void:
	var pad := city_root.get_node_or_null("DistrictPad_" + id) as MeshInstance3D
	if pad != null:
		var mat := pad.material_override as StandardMaterial3D
		mat.albedo_color = Color(0.24,0.32,0.34)

func _show_notice(message: String) -> void:
	if notice_label == null:
		return
	notice_label.text = message
	notice_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pick_business(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick_business(event.position)

func _pick_business(screen_position: Vector2) -> void:
	var camera := camera_rig.get_node("Camera3D") as Camera3D
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 300.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider is Node and collider.has_meta("business_id"):
		var id := str(collider.get_meta("business_id"))
		selected_business_id = id
		_open_tab("businesses")
		status_label.text = "Selected: " + str(GameState.businesses[id].name)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		GameState.save_game()
