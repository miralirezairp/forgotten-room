extends Node3D

const GOLD := Color(0.78, 0.56, 0.24)
const BLUE := Color(0.12, 0.34, 0.52)
var solved := false
var drawer_open := false
var key_found := false
var digits := [0, 0, 0]
var status_label: Label
var code_buttons: Array[Button] = []
var inspect_panel: PanelContainer
var camera: Camera3D

func _ready() -> void:
	_build_room()
	_build_ui()
	_set_status("نامه روی میز را بررسی کن. شاید سرنخی در آن باشد.")

func _mat(color: Color, metallic := 0.0, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, name := "Object") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)
	return instance

func _build_room() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.016, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.23, 0.29)
	env.ambient_light_energy = 0.45
	world.environment = env
	add_child(world)

	_box(self, Vector3(12, 0.25, 12), Vector3(0, -1.2, 0), _mat(Color(0.055,0.06,0.075)), "Floor")
	_box(self, Vector3(12, 7, 0.25), Vector3(0, 2.2, -5.8), _mat(Color(0.035,0.042,0.06)), "BackWall")
	_box(self, Vector3(0.25, 7, 12), Vector3(-5.8, 2.2, 0), _mat(Color(0.045,0.05,0.067)), "LeftWall")
	_box(self, Vector3(0.25, 7, 12), Vector3(5.8, 2.2, 0), _mat(Color(0.045,0.05,0.067)), "RightWall")

	_box(self, Vector3(4.5, 0.22, 2.1), Vector3(0, -0.05, -1.0), _mat(Color(0.12,0.075,0.045)), "DeskTop")
	for x in [-1.9, 1.9]:
		for z in [-1.75, -0.25]:
			_box(self, Vector3(0.16, 1.15, 0.16), Vector3(x, -0.68, z), _mat(Color(0.075,0.05,0.035)), "DeskLeg")

	var chest_mat := _mat(Color(0.09,0.065,0.045), 0.18)
	_box(self, Vector3(1.65, 0.72, 1.0), Vector3(0, 0.48, -1.0), chest_mat, "PuzzleChest")
	_box(self, Vector3(1.72, 0.10, 1.06), Vector3(0, 0.88, -1.0), _mat(Color(0.16,0.105,0.055), 0.45), "ChestTrim")
	_box(self, Vector3(0.18, 0.22, 0.08), Vector3(0, 0.47, -0.46), _mat(GOLD, 0.75, 0.25), "LockPlate")

	_box(self, Vector3(1.15, 0.035, 0.72), Vector3(-1.25, 0.09, -1.0), _mat(Color(0.72,0.64,0.45)), "Letter")
	_box(self, Vector3(0.05, 0.045, 0.05), Vector3(-1.25, 0.13, -1.0), _mat(Color(0.45,0.06,0.04)), "WaxSeal")
	_box(self, Vector3(0.38, 0.06, 0.38), Vector3(1.25, 0.12, -1.0), _mat(GOLD, 0.8, 0.28), "Emblem")

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.8, -1.3)
	lamp.light_color = Color(1.0, 0.66, 0.34)
	lamp.light_energy = 2.0
	lamp.omni_range = 8.0
	add_child(lamp)

	var blue_light := OmniLight3D.new()
	blue_light.position = Vector3(4.8, 1.6, -3.0)
	blue_light.light_color = BLUE
	blue_light.light_energy = 1.2
	blue_light.omni_range = 5.0
	add_child(blue_light)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.55, 4.2)
	camera.rotation_degrees = Vector3(-8, 0, 0)
	camera.current = true
	add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top := Label.new()
	top.text = "F O R G O T T E N   R O O M     /     فصل اول: اتاق خاموش"
	top.position = Vector2(28, 22)
	top.add_theme_font_size_override("font_size", 20)
	top.add_theme_color_override("font_color", GOLD)
	root.add_child(top)

	status_label = Label.new()
	status_label.position = Vector2(28, 66)
	status_label.size = Vector2(700, 58)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color(0.86,0.84,0.78))
	root.add_child(status_label)

	var bottom := HBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.position = Vector2(20, -86)
	bottom.size = Vector2(-40, 64)
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)

	_add_button(bottom, "بررسی نامه", _inspect_letter)
	_add_button(bottom, "نشان سه‌گانه", _inspect_emblem)
	_add_button(bottom, "کشوی مخفی", _open_drawer)
	_add_button(bottom, "راهنما", _show_hint)

	var lock_box := PanelContainer.new()
	lock_box.position = Vector2(0.5, 0.5)
	lock_box.set_anchors_preset(Control.PRESET_CENTER)
	lock_box.position = Vector2(-170, -90)
	lock_box.custom_minimum_size = Vector2(340, 180)
	lock_box.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(lock_box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	lock_box.add_child(vb)
	var lock_title := Label.new()
	lock_title.text = "قفل مکانیکی سه‌رقمی"
	lock_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_title.add_theme_color_override("font_color", GOLD)
	lock_title.add_theme_font_size_override("font_size", 20)
	vb.add_child(lock_title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	for i in range(3):
		var b := Button.new()
		b.custom_minimum_size = Vector2(72, 60)
		b.text = "0"
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(_spin_digit.bind(i))
		row.add_child(b)
		code_buttons.append(b)
	var unlock := Button.new()
	unlock.text = "باز کردن قفل"
	unlock.custom_minimum_size = Vector2(0, 42)
	unlock.pressed.connect(_try_code)
	vb.add_child(unlock)

func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.025,0.032,0.045,0.96)
	s.border_color = Color(GOLD, 0.8)
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func _add_button(parent: HBoxContainer, caption: String, action: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(150, 54)
	b.pressed.connect(action)
	parent.add_child(b)

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _inspect_letter() -> void:
	_set_status("نامه: «وقتی سه نشانه در یک راستا قرار گرفتند، عدد آغاز را به خاطر بسپار.» گوشه نامه عدد ۴ را نشان می‌دهد.")

func _inspect_emblem() -> void:
	_set_status("نشان سه‌گانه سه حلقه دارد؛ ترتیب آن‌ها از کوچک به بزرگ خوانده می‌شود. عدد میانی ۱ است.")

func _open_drawer() -> void:
	if drawer_open:
		_set_status("کشو باز است. کلید برنجی را برداشته‌ای.")
		return
	drawer_open = true
	key_found = true
	_set_status("با فشار دادن نشان، کشوی مخفی باز شد. یک کلید برنجی پیدا کردی؛ عدد پایانی ۷ است.")

func _show_hint() -> void:
	_set_status("سرنخ‌ها را کنار هم بگذار: نامه ۴، نشان ۱، کشوی مخفی ۷. رمز قفل ۴۱۷ است.")

func _spin_digit(index: int) -> void:
	digits[index] = (digits[index] + 1) % 10
	code_buttons[index].text = str(digits[index])

func _try_code() -> void:
	if digits == [4, 1, 7]:
		if not solved:
			solved = true
			_set_status("تق! قفل آزاد شد. کلید برنجی را در جایگاه قرار بده... درِ جعبه باز شد. پایان بخش اول.")
			var glow := OmniLight3D.new()
			glow.position = Vector3(0, 1.2, -1.0)
			glow.light_color = GOLD
			glow.light_energy = 3.0
			glow.omni_range = 4.0
			add_child(glow)
	else:
		_set_status("قفل تکان نخورد. اعداد را دوباره بررسی کن.")
