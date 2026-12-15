extends Node3D

const BG := Color("#0b1420")
const PANEL := Color("#152438")
const ACCENT := Color("#54c9b5")
const TEXT := Color("#edf4ff")

var camera: Camera3D
var model_root: Node3D
var selected: Node3D
var last_created: Node3D
var sketch_kind := "rectangle"
var sketch_width := 2.0
var sketch_height := 1.2
var feature_depth := 0.4
var hole_diameter := 0.22
var pattern_count := 6
var pattern_spacing := 0.8
var pattern_angle := 360.0
var fillet_radius := 0.08
var chamfer_size := 0.08
var active_tool := "select"
var status_label: Label
var info_label: Label
var properties: VBoxContainer
var yaw := 0.7
var pitch := -0.45
var distance := 8.0
var dragging := false
var last_touch := Vector2.ZERO

func _ready() -> void:
	_build_world()
	_build_ui()
	_update_camera()
	_set_status("AtölyeCAD hazır. Önce eskiz oluştur, sonra katı modele dönüştür.")

func _build_world() -> void:
	model_root = Node3D.new()
	model_root.name = "CAD_Model"
	add_child(model_root)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb4ca")
	env.ambient_light_energy = 0.75
	env_node.environment = env
	add_child(env_node)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.light_energy = 1.2
	add_child(light)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 48
	add_child(camera)
	_add_grid()

func _add_grid() -> void:
	var grid := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(20, 20)
	grid.mesh = mesh
	grid.position.y = -0.015
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#17283a")
	mat.roughness = 1.0
	grid.material_override = mat
	model_root.add_child(grid)
	for i in range(-10, 11):
		var xline := MeshInstance3D.new()
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		im.surface_add_vertex(Vector3(i, 0.002, -10))
		im.surface_add_vertex(Vector3(i, 0.002, 10))
		im.surface_end()
		xline.mesh = im
		xline.material_override = _line_material(Color("#26394d"))
		model_root.add_child(xline)
		var zline := MeshInstance3D.new()
		var zm := ImmediateMesh.new()
		zm.surface_begin(Mesh.PRIMITIVE_LINES)
		zm.surface_add_vertex(Vector3(-10, 0.002, i))
		zm.surface_add_vertex(Vector3(10, 0.002, i))
		zm.surface_end()
		zline.mesh = zm
		zline.material_override = _line_material(Color("#26394d"))
		model_root.add_child(zline)

func _line_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top := Panel.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 12
	top.offset_right = -12
	top.offset_bottom = 72
	_style_panel(top)
	root.add_child(top)
	var title := Label.new()
	title.text = "ATÖLYECAD  •  3D MEKANİK TASARIM"
	title.position = Vector2(14, 12)
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", TEXT)
	top.add_child(title)

	var left := Panel.new()
	left.position = Vector2(12, 88)
	left.size = Vector2(178, 930)
	_style_panel(left)
	root.add_child(left)
	var tools := VBoxContainer.new()
	tools.position = Vector2(8, 8)
	tools.size = Vector2(162, 914)
	tools.add_theme_constant_override("separation", 7)
	left.add_child(tools)
	_add_tool_button(tools, "Seç / taşı", "select")
	_add_tool_button(tools, "Dikdörtgen eskiz", "sketch_rect")
	_add_tool_button(tools, "Daire eskiz", "sketch_circle")
	_add_tool_button(tools, "Extrude", "extrude")
	_add_tool_button(tools, "Delik / Hole", "hole")
	_add_tool_button(tools, "Revolve 360°", "revolve")
	_add_tool_button(tools, "Doğrusal çoğalt", "linear")
	_add_tool_button(tools, "Dairesel çoğalt", "circular")
	_add_tool_button(tools, "Mirror", "mirror")
	_add_tool_button(tools, "Fillet / Radius", "fillet")
	_add_tool_button(tools, "Chamfer / Pah", "chamfer")
	_add_tool_button(tools, "Sil", "delete")

	var right := Panel.new()
	right.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left = -250
	right.offset_top = 88
	right.offset_right = -12
	right.offset_bottom = -150
	_style_panel(right)
	root.add_child(right)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 8)
	scroll.size = Vector2(218, 700)
	right.add_child(scroll)
	properties = VBoxContainer.new()
	properties.custom_minimum_size.x = 205
	properties.add_theme_constant_override("separation", 8)
	scroll.add_child(properties)
	_build_properties()

	var bottom := Panel.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 12
	bottom.offset_top = -132
	bottom.offset_right = -12
	bottom.offset_bottom = -12
	_style_panel(bottom)
	root.add_child(bottom)
	status_label = Label.new()
	status_label.position = Vector2(12, 8)
	status_label.size = Vector2(800, 34)
	status_label.add_theme_color_override("font_color", ACCENT)
	status_label.add_theme_font_size_override("font_size", 14)
	bottom.add_child(status_label)
	info_label = Label.new()
	info_label.position = Vector2(12, 44)
	info_label.size = Vector2(800, 28)
	info_label.text = "Model seçilmedi • Ölçüler mm"
	info_label.add_theme_color_override("font_color", TEXT)
	bottom.add_child(info_label)
	var reset_btn := Button.new()
	reset_btn.text = "Görünümü sıfırla"
	reset_btn.position = Vector2(640, 42)
	reset_btn.size = Vector2(190, 42)
	bottom.add_child(reset_btn)
	reset_btn.pressed.connect(_reset_camera)

func _style_panel(p: Panel) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = Color("#30465e")
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	p.add_theme_stylebox_override("panel", s)

func _add_tool_button(parent: VBoxContainer, caption: String, tool: String) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(150, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	parent.add_child(b)
	b.pressed.connect(_activate_tool.bind(tool))

func _build_properties() -> void:
	for child in properties.get_children():
		child.queue_free()
	var heading := Label.new()
	heading.text = "İŞLEM ÖLÇÜLERİ"
	heading.add_theme_color_override("font_color", ACCENT)
	heading.add_theme_font_size_override("font_size", 16)
	properties.add_child(heading)
	_add_spin("Genişlik (mm)", "width", sketch_width * 1000.0, 10, 1000, 10)
	_add_spin("Yükseklik (mm)", "height", sketch_height * 1000.0, 10, 1000, 10)
	_add_spin("Derinlik (mm)", "depth", feature_depth * 1000.0, 1, 2000, 5)
	_add_spin("Delik çapı (mm)", "hole", hole_diameter * 1000.0, 1, 500, 1)
	_add_spin("Çoğaltma adedi", "count", pattern_count, 1, 50, 1)
	_add_spin("Doğrusal aralık (mm)", "spacing", pattern_spacing * 1000.0, 1, 5000, 5)
	_add_spin("Dairesel açı (°)", "angle", pattern_angle, 1, 360, 1)
	_add_spin("Fillet R (mm)", "fillet", fillet_radius * 1000.0, 1, 500, 1)
	_add_spin("Chamfer (mm)", "chamfer", chamfer_size * 1000.0, 1, 500, 1)
	var apply := Button.new()
	apply.text = "Değerleri uygula"
	apply.custom_minimum_size.y = 48
	properties.add_child(apply)
	apply.pressed.connect(_read_properties)

func _add_spin(caption: String, key: String, value: float, min_v: float, max_v: float, step: float) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", TEXT)
	properties.add_child(label)
	var spin := SpinBox.new()
	spin.name = key
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.value = value
	spin.custom_minimum_size.y = 42
	properties.add_child(spin)

func _read_properties() -> void:
	sketch_width = _spin_value("width") / 1000.0
	sketch_height = _spin_value("height") / 1000.0
	feature_depth = _spin_value("depth") / 1000.0
	hole_diameter = _spin_value("hole") / 1000.0
	pattern_count = int(_spin_value("count"))
	pattern_spacing = _spin_value("spacing") / 1000.0
	pattern_angle = _spin_value("angle")
	fillet_radius = _spin_value("fillet") / 1000.0
	chamfer_size = _spin_value("chamfer") / 1000.0
	_set_status("Parametreler güncellendi. Ölçüler mm cinsindedir.")

func _spin_value(key: String) -> float:
	var spin := properties.find_child(key, true, false) as SpinBox
	return spin.value if spin else 0.0

func _activate_tool(tool: String) -> void:
	_read_properties()
	active_tool = tool
	match tool:
		"select":
			_set_status("Seçim modu: model üzerine dokunarak nesne seç.")
		"sketch_rect":
			sketch_kind = "rectangle"
			_create_sketch_preview()
		"sketch_circle":
			sketch_kind = "circle"
			_create_sketch_preview()
		"extrude":
			_extrude_sketch()
		"hole":
			_create_hole()
		"revolve":
			_create_revolved_solid()
		"linear":
			_linear_pattern()
		"circular":
			_circular_pattern()
		"mirror":
			_mirror_selected()
		"fillet":
			_set_status("Fillet R%.1f mm seçildi. Gerçek kenar yuvarlatma için CAD çekirdeği entegrasyonu sonraki aşamada yapılacak." % (fillet_radius * 1000.0))
		"chamfer":
			_set_status("Chamfer %.1f mm seçildi. Gerçek pah geometrisi CAD çekirdeği entegrasyonu sonraki aşamada yapılacak." % (chamfer_size * 1000.0))
		"delete":
			_delete_selected()

func _create_sketch_preview() -> void:
	_clear_sketches()
	var sketch := MeshInstance3D.new()
	sketch.name = "Sketch_Preview"
	if sketch_kind == "rectangle":
		var plane := PlaneMesh.new()
		plane.size = Vector2(sketch_width, sketch_height)
		sketch.mesh = plane
	else:
		var cyl := CylinderMesh.new()
		cyl.top_radius = sketch_width * 0.5
		cyl.bottom_radius = sketch_width * 0.5
		cyl.height = 0.006
		cyl.radial_segments = 64
		sketch.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.85, 0.72, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sketch.material_override = mat
	sketch.position.y = 0.012
	model_root.add_child(sketch)
	last_created = sketch
	_set_status(("Dikdörtgen" if sketch_kind == "rectangle" else "Daire") + " 2D eskizi oluşturuldu. Şimdi Extrude seç.")

func _clear_sketches() -> void:
	for child in model_root.get_children():
		if child.name.begins_with("Sketch_"):
			child.queue_free()

func _extrude_sketch() -> void:
	_clear_sketches()
	var item := MeshInstance3D.new()
	item.name = "Extruded_Solid"
	if sketch_kind == "circle":
		var cyl := CylinderMesh.new()
		cyl.top_radius = sketch_width * 0.5
		cyl.bottom_radius = sketch_width * 0.5
		cyl.height = feature_depth
		cyl.radial_segments = 64
		item.mesh = cyl
	else:
		var box := BoxMesh.new()
		box.size = Vector3(sketch_width, feature_depth, sketch_height)
		item.mesh = box
	item.position.y = feature_depth * 0.5
	item.material_override = _make_material(Color("#4d91bd"))
	model_root.add_child(item)
	_register_created(item)
	_set_status("Extrude tamamlandı: %.1f mm derinlikte katı önizleme." % (feature_depth * 1000.0))

func _create_hole() -> void:
	var base_size := Vector3(sketch_width, max(feature_depth, 0.2), sketch_height)
	var subtract := CSGCombiner3D.new()
	subtract.name = "Hole_Subtraction"
	var base := CSGBox3D.new()
	base.name = "Base_Solid"
	base.size = base_size
	base.operation = CSGShape3D.OPERATION_UNION
	var cutter := CSGCylinder3D.new()
	cutter.name = "Hole_Cutter"
	cutter.operation = CSGShape3D.OPERATION_SUBTRACTION
	cutter.radius = hole_diameter * 0.5
	cutter.height = base_size.y + 0.08
	cutter.sides = 64
	cutter.position.y = 0
	subtract.add_child(base)
	subtract.add_child(cutter)
	subtract.position.y = base_size.y * 0.5
	model_root.add_child(subtract)
	_register_created(subtract)
	_set_status("Delik kesme önizlemesi oluşturuldu: Ø%.1f mm. Delik ekseni Y yönünde." % (hole_diameter * 1000.0))

func _create_revolved_solid() -> void:
	var profile := [Vector2(0.16, 0.0), Vector2(0.28, 0.08), Vector2(0.28, 0.72), Vector2(0.20, 0.92), Vector2(0.0, 0.92)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 64
	for j in range(profile.size() - 1):
		for i in range(segments):
			var a0 := TAU * float(i) / segments
			var a1 := TAU * float(i + 1) / segments
			var p00 := Vector3(profile[j].x * cos(a0), profile[j].y, profile[j].x * sin(a0))
			var p01 := Vector3(profile[j].x * cos(a1), profile[j].y, profile[j].x * sin(a1))
			var p10 := Vector3(profile[j + 1].x * cos(a0), profile[j + 1].y, profile[j + 1].x * sin(a0))
			var p11 := Vector3(profile[j + 1].x * cos(a1), profile[j + 1].y, profile[j + 1].x * sin(a1))
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	var item := MeshInstance3D.new()
	item.name = "Revolved_Solid_360"
	item.mesh = st.commit()
	item.material_override = _make_material(Color("#b28a58"), 0.45)
	model_root.add_child(item)
	_register_created(item)
	_set_status("360° Revolve önizlemesi oluşturuldu. Örnek dönel profil kullanıldı.")

func _linear_pattern() -> void:
	if not is_instance_valid(selected):
		_set_status("Önce çoğaltılacak katı modeli seç veya oluştur.")
		return
	var source := selected
	for i in range(1, pattern_count):
		var copy := source.duplicate() as Node3D
		copy.name = source.name + "_Linear_" + str(i + 1)
		model_root.add_child(copy)
		copy.position = source.position + Vector3(pattern_spacing * i, 0, 0)
		last_created = copy
	_set_status("Doğrusal çoğaltma: %d adet, X yönünde %.1f mm aralık." % [pattern_count, pattern_spacing * 1000.0])

func _circular_pattern() -> void:
	if not is_instance_valid(selected):
		_set_status("Önce çoğaltılacak katı modeli seç veya oluştur.")
		return
	var source := selected
	var center := Vector3.ZERO
	for i in range(1, pattern_count):
		var copy := source.duplicate() as Node3D
		copy.name = source.name + "_Circular_" + str(i + 1)
		model_root.add_child(copy)
		var angle := deg_to_rad(pattern_angle * float(i) / float(pattern_count))
		var offset := source.position - center
		copy.position = center + Vector3(offset.x * cos(angle) - offset.z * sin(angle), offset.y, offset.x * sin(angle) + offset.z * cos(angle))
		copy.rotation.y = source.rotation.y + angle
		last_created = copy
	_set_status("Dairesel çoğaltma: %d adet, %.1f° toplam açı, Y ekseni." % [pattern_count, pattern_angle])

func _mirror_selected() -> void:
	if not is_instance_valid(selected):
		_set_status("Aynalamak için önce bir katı model seç.")
		return
	var copy := selected.duplicate() as Node3D
	copy.name = selected.name + "_Mirror"
	model_root.add_child(copy)
	copy.position.x = -selected.position.x
	copy.rotation.y = -selected.rotation.y
	last_created = copy
	selected = copy
	_set_status("Model X=0 düzlemine göre aynalandı (nesne kopyası).")

func _register_created(item: Node3D) -> void:
	selected = item
	last_created = item
	_update_info()

func _make_material(color: Color, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.38
	return m

func _delete_selected() -> void:
	if is_instance_valid(selected):
		selected.queue_free()
		selected = null
		info_label.text = "Model seçilmedi"
		_set_status("Seçili model silindi.")
	else:
		_set_status("Silmek için önce bir model seç.")

func _update_info() -> void:
	if is_instance_valid(selected):
		info_label.text = "Seçili: %s  •  Konum: %.1f / %.1f / %.1f m" % [selected.name, selected.position.x, selected.position.y, selected.position.z]
	else:
		info_label.text = "Model seçilmedi • Ölçüler mm"

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	var target := Vector3(0, 0.65, 0)
	var offset := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.position = target + offset
	camera.look_at(target, Vector3.UP)

func _reset_camera() -> void:
	yaw = 0.7
	pitch = -0.45
	distance = 8.0
	_update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			last_touch = event.position
			dragging = true
		else:
			dragging = false
	elif event is InputEventScreenDrag and dragging:
		var delta: Vector2 = event.position - last_touch
		last_touch = event.position
		yaw -= delta.x * 0.008
		pitch = clamp(pitch - delta.y * 0.006, -1.2, 0.15)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = max(3.0, distance - 0.5)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = min(20.0, distance + 0.5)
			_update_camera()
