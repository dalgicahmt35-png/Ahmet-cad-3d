extends Node3D

const WALL := Color("#aab7c4")
const FLOOR := Color("#d9e1e8")
const BLUE := Color("#3b9cff")
const DARK := Color("#111923")
const PANEL := Color("#1b2734")
const TEXT := Color("#edf4fb")

var camera: Camera3D
var world: Node3D
var selected: Node3D
var mode := "Mimari"
var object_count := 0
var status_label: Label
var info_label: Label
var orbiting := false
var last_drag := Vector2.ZERO
var orbit_yaw := 0.65
var orbit_pitch := -0.48
var camera_distance := 10.0
var room_size := Vector3(4.0, 3.0, 3.0)

func _ready() -> void:
	_build_world()
	_build_ui()
	_update_camera()

func _build_world() -> void:
	world = Node3D.new()
	world.name = "Model"
	add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.79, 0.9)
	environment.ambient_light_energy = 0.65
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.25
	add_child(sun)
	camera = Camera3D.new()
	camera.current = true
	add_child(camera)
	_make_room()

func _make_material(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.62
	return material

func _add_box(parent: Node3D, label: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	item.position = pos
	item.material_override = _make_material(color)
	item.set_meta("display_name", label)
	item.set_meta("dimensions", size)
	parent.add_child(item)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	item.add_child(body)
	return item

func _make_room() -> void:
	for child in world.get_children():
		if child.has_meta("room_part"):
			child.queue_free()
	var floor := _add_box(world, "Zemin", Vector3(room_size.x, 0.08, room_size.z), Vector3(0, -0.04, 0), FLOOR)
	floor.set_meta("room_part", true)
	var back := _add_box(world, "Arka duvar", Vector3(room_size.x, room_size.y, 0.08), Vector3(0, room_size.y / 2.0, -room_size.z / 2.0), WALL)
	back.set_meta("room_part", true)
	var left := _add_box(world, "Sol duvar", Vector3(0.08, room_size.y, room_size.z), Vector3(-room_size.x / 2.0, room_size.y / 2.0, 0), WALL)
	left.set_meta("room_part", true)
	var right := _add_box(world, "Sağ duvar", Vector3(0.08, room_size.y, room_size.z), Vector3(room_size.x / 2.0, room_size.y / 2.0, 0), WALL)
	right.set_meta("room_part", true)
	var grid := MeshInstance3D.new()
	var grid_mesh := PlaneMesh.new()
	grid_mesh.size = Vector2(room_size.x, room_size.z)
	grid.mesh = grid_mesh
	grid.position.y = 0.006
	grid.material_override = _make_material(Color("#bdcbd8"))
	world.add_child(grid)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top := _panel(root, Vector2(14, 16), Vector2(-14, 70), true)
	var brand := Label.new()
	brand.text = "AHMET CAD"
	brand.position = Vector2(16, 8)
	brand.add_theme_font_size_override("font_size", 23)
	brand.add_theme_color_override("font_color", TEXT)
	top.add_child(brand)
	var mode_btn := _button("MİMARİ  /  MEKANİK", Vector2(150, 8), Vector2(205, 48), top)
	mode_btn.pressed.connect(_switch_mode)

	var palette := _panel(root, Vector2(14, 100), Vector2(174, -190), false)
	var palette_title := Label.new()
	palette_title.text = "NESNELER"
	palette_title.position = Vector2(12, 8)
	palette_title.add_theme_color_override("font_color", Color("#9fb2c6"))
	palette.add_child(palette_title)
	var names := ["Yatak", "Kanepe", "Dolap", "Masa", "Silindir"]
	for i in names.size():
		var b := _button(names[i], Vector2(8, 42 + i * 54), Vector2(158, 46), palette)
		b.pressed.connect(_add_named.bind(names[i]))

	var bottom := _panel(root, Vector2(14, -166), Vector2(-14, -14), true)
	var rotate_btn := _button("DÖNDÜR", Vector2(8, 8), Vector2(104, 48), bottom)
	rotate_btn.pressed.connect(_rotate_selected)
	var move_btn := _button("TAŞI", Vector2(120, 8), Vector2(88, 48), bottom)
	move_btn.pressed.connect(_nudge_selected)
	var delete_btn := _button("SİL", Vector2(216, 8), Vector2(72, 48), bottom)
	delete_btn.pressed.connect(_delete_selected)
	var reset_btn := _button("GÖRÜNÜM", Vector2(296, 8), Vector2(112, 48), bottom)
	reset_btn.pressed.connect(_reset_camera)

	status_label = Label.new()
	status_label.text = "Hazır • 4 × 3 × 3 m oda"
	status_label.position = Vector2(18, -204)
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_label.add_theme_color_override("font_color", TEXT)
	status_label.add_theme_font_size_override("font_size", 14)
	root.add_child(status_label)

	info_label = Label.new()
	info_label.text = "Nesne seçmek için dokun"
	info_label.position = Vector2(198, 108)
	info_label.add_theme_color_override("font_color", TEXT)
	info_label.add_theme_font_size_override("font_size", 14)
	root.add_child(info_label)

func _panel(parent: Control, pos: Vector2, size: Vector2, bottom_anchored: bool) -> Panel:
	var p := Panel.new()
	if bottom_anchored:
		p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		p.position = pos
		p.size = size
	else:
		p.position = pos
		p.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	return p

func _button(caption: String, pos: Vector2, size: Vector2, parent: Control) -> Button:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", TEXT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#26394c")
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	b.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = BLUE
	b.add_theme_stylebox_override("hover", hover)
	parent.add_child(b)
	return b

func _switch_mode() -> void:
	mode = "Mekanik" if mode == "Mimari" else "Mimari"
	status_label.text = "Mod: " + mode + " • Nesne ekleyebilirsin"

func _add_named(kind: String) -> void:
	var item: MeshInstance3D
	match kind:
		"Yatak":
			item = _add_box(world, "Yatak", Vector3(1.5, 0.35, 2.0), Vector3(0, 0.2, 0), Color("#8cabc4"))
		"Kanepe":
			item = _add_box(world, "Kanepe", Vector3(1.9, 0.8, 0.85), Vector3(0, 0.42, 0), Color("#668c83"))
		"Dolap":
			item = _add_box(world, "Dolap", Vector3(1.2, 2.1, 0.55), Vector3(0, 1.05, 0), Color("#a17b5b"))
		"Masa":
			item = _add_box(world, "Masa", Vector3(1.2, 0.08, 0.8), Vector3(0, 0.76, 0), Color("#b58c5a"))
		"Silindir":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.16
			cylinder.bottom_radius = 0.16
			cylinder.height = 1.2
			item = MeshInstance3D.new()
			item.name = "Hidrolik silindir"
			item.mesh = cylinder
			item.position = Vector3(0, 0.6, 0)
			item.material_override = _make_material(Color("#c2ccd5"), 0.65)
			item.set_meta("display_name", "Hidrolik silindir")
			item.set_meta("dimensions", Vector3(0.32, 1.2, 0.32))
			world.add_child(item)
		_:
			return
	object_count += 1
	selected = item
	_update_info()
	status_label.text = kind + " eklendi"

func _rotate_selected() -> void:
	if selected:
		selected.rotate_y(deg_to_rad(90))
		status_label.text = "Nesne 90° döndürüldü"

func _nudge_selected() -> void:
	if selected:
		selected.position.x += 0.25
		if selected.position.x > room_size.x / 2.0 - 0.3:
			selected.position.x = -room_size.x / 2.0 + 0.3
		_update_info()

func _delete_selected() -> void:
	if selected:
		selected.queue_free()
		selected = null
		info_label.text = "Nesne seçmek için dokun"
		status_label.text = "Seçili nesne silindi"

func _update_info() -> void:
	if selected:
		var d: Vector3 = selected.get_meta("dimensions", Vector3.ZERO)
		info_label.text = "%s  |  %.2f × %.2f × %.2f m" % [str(selected.get_meta("display_name", selected.name)), d.x, d.y, d.z]

func _reset_camera() -> void:
	orbit_yaw = 0.65
	orbit_pitch = -0.48
	camera_distance = 10.0
	_update_camera()

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	var target := Vector3(0, 1.1, 0)
	var offset := Vector3(sin(orbit_yaw) * cos(orbit_pitch), -sin(orbit_pitch), cos(orbit_yaw) * cos(orbit_pitch)) * camera_distance
	camera.position = target + offset
	camera.look_at(target, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			last_drag = event.position
			orbiting = event.position.y > 90 and event.position.y < get_viewport().get_visible_rect().size.y - 190
			_try_select(event.position)
		else:
			orbiting = false
	elif event is InputEventScreenDrag and orbiting:
		var delta := event.position - last_drag
		last_drag = event.position
		orbit_yaw -= delta.x * 0.008
		orbit_pitch = clamp(orbit_pitch - delta.y * 0.006, -1.15, 0.1)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = max(4.0, camera_distance - 0.6)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = min(22.0, camera_distance + 0.6)
			_update_camera()

func _try_select(screen_pos: Vector2) -> void:
	var from := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * 100.0)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(query)
	if hit and hit.collider is Node3D:
		var body := hit.collider as Node3D
		var node := body.get_parent() as Node3D
		if node and node.get_parent() == world and not node.has_meta("room_part"):
			selected = node
			_update_info()
