extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		push_error("Smoke test failed: main scene could not be loaded.")
		quit(1)
		return
	var instance := packed_scene.instantiate()
	if instance == null:
		push_error("Smoke test failed: main scene could not be instantiated.")
		quit(1)
		return
	root.add_child(instance)
	await process_frame
	await process_frame
	if instance.get_node_or_null("CameraRig/Camera3D") == null:
		push_error("Smoke test failed: camera rig is missing.")
		instance.queue_free()
		quit(1)
		return
	if instance.get_node_or_null("HUD") == null:
		push_error("Smoke test failed: HUD is missing.")
		instance.queue_free()
		quit(1)
		return
	if instance.get_node_or_null("City") == null:
		push_error("Smoke test failed: city is missing.")
		instance.queue_free()
		quit(1)
		return
	if instance.get_node_or_null("City/CityLifeAndTraffic") == null:
		push_error("Smoke test failed: city life and traffic layer is missing.")
		instance.queue_free()
		quit(1)
		return
	if root.get_node_or_null("GameState") == null:
		push_error("Smoke test failed: GameState autoload is missing.")
		instance.queue_free()
		quit(1)
		return
	var ui_root := instance.get_node_or_null("HUD/HUDRoot") as Control
	if ui_root == null:
		push_error("Smoke test failed: HUD root is missing.")
		instance.queue_free()
		quit(1)
		return
	if ui_root.layout_direction != Control.LAYOUT_DIRECTION_RTL:
		push_error("Smoke test failed: Arabic right-to-left HUD layout is missing. Direction: " + str(ui_root.layout_direction))
		instance.queue_free()
		quit(1)
		return
	var businesses_tab := ui_root.find_child("Tab_businesses", true, false) as Button
	if businesses_tab == null or businesses_tab.text != "الأعمال":
		push_error("Smoke test failed: Arabic business tab is missing.")
		instance.queue_free()
		quit(1)
		return
	print("BUSINESS EMPIRE STARTUP SMOKE TEST: PASS")
	instance.queue_free()
	quit(0)
