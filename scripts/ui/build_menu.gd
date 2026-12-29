extends Control

signal chosen(id: String)

const Rules := preload("res://scripts/structures/build_rules.gd")
const Art := preload("res://scripts/structures/shelter_art.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const TITLE := preload("res://assets/ui/menu/Cinzel.ttf")
const GOLD := Color("ecc787")
const PALE := Color("ede7d7")
const MUTED := Color("b8c9c7")
const PANEL_SIZE := Vector2(900,424)

var _panel: PanelContainer
var _amounts := {}


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_fit)
	var shade := ColorRect.new()
	shade.color = Color(0.01,0.025,0.036,0.58)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func present(inventory: Dictionary) -> void:
	show()
	if not _panel:
		_panel = PanelContainer.new()
		_create_panel()
	for label: Label in _amounts:
		var unit: String = _amounts[label]
		var owned: int = inventory.get(unit,0)
		label.modulate = PALE if owned >= int(label.text) else Color("ff9275")
	_fit()


func _fit() -> void:
	if not _panel:
		return
	var factor := minf(1.0, minf((size.x-26)/PANEL_SIZE.x, (size.y-26)/PANEL_SIZE.y))
	_panel.scale = Vector2.ONE * maxf(0.1, factor)
	_panel.position = ((size - PANEL_SIZE * _panel.scale) * 0.5).round()


func _style(bg: Color, stroke: Color, radius := 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_border_width_all(1)
	box.border_color = stroke
	box.set_corner_radius_all(radius)
	return box


func _text(parent: Control, value: String, pos: Vector2, rect: Vector2, pixels: int, tint: Color, heading := false) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.size = rect
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if heading:
		label.add_theme_font_override("font", TITLE)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label


func _button(parent: Control, id: String, pos: Vector2, rect: Vector2) -> Button:
	var button := Button.new()
	button.position = pos
	button.size = rect
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal",_style(Color("172930"),Color("435556")))
	button.add_theme_stylebox_override("hover",_style(Color("2b3838"),GOLD))
	button.add_theme_stylebox_override("pressed",_style(Color("433828"),GOLD))
	button.pressed.connect(func(): chosen.emit(id))
	parent.add_child(button)
	return button


func _create_panel() -> void:
	add_child(_panel)
	_panel.size = PANEL_SIZE
	_panel.add_theme_stylebox_override("panel", _style(Color("0d191ffb"), Color("b29160"), 10))
	var body := Control.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.add_child(body)
	_text(body,"Construção",Vector2(0,12),Vector2(898,38),29,GOLD,true)
	_text(body,"Madeira e palha   ·   Escolha uma peça e mire onde deseja encaixá-la",Vector2(0,50),Vector2(898,24),15,MUTED)
	var n := 0
	for id: String in Rules.NAMES:
		var card := _button(body,id,Vector2(24+n*172,90),Vector2(162,196))
		_thumbnail(card,id)
		_text(card,Rules.NAMES[id],Vector2(0,121),Vector2(162,30),18,PALE)
		var x := 35
		for unit: String in Rules.COST[id]:
			var icon := TextureRect.new()
			icon.texture = Catalog.ITEMS[unit].icon
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			icon.size = Vector2(26,26)
			icon.position = Vector2(x,157)
			card.add_child(icon)
			var label := _text(card,str(Rules.COST[id][unit]),Vector2(x+26,156),Vector2(18,28),16,Color.WHITE)
			_amounts[label] = unit
			x += 52
		n += 1
	var improve := _button(body,"upgrade",Vector2(24,300),Vector2(850,70))
	_text(improve,"Melhorar estrutura",Vector2(0,6),Vector2(850,27),18,GOLD,true)
	var steps := PackedStringArray()
	for i in Rules.UPGRADES.size():
		steps.append("%s (%s)" % [Rules.GRADES[i+1], Rules.price(Rules.UPGRADES[i])])
	_text(improve,"   ›   ".join(steps),Vector2(0,35),Vector2(850,24),14,PALE)
	_text(body,"[Esc]  Cancelar e voltar ao martelo",Vector2(0,381),Vector2(898,24),14,MUTED)


# Render the real meshes only once, without a second copy of the game world.
func _thumbnail(card: Button, id: String) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(300,222)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(view)
	var model := MeshInstance3D.new()
	model.mesh = Art.mesh(id,0)
	view.add_child(model)
	if id == "door":
		var leaf := MeshInstance3D.new()
		leaf.mesh = Art.mesh("leaf",0)
		model.add_child(leaf)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,32,0)
	sun.light_energy = 1.55
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ffe7c5")
	camera.environment.ambient_light_energy = 0.55
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.92
	var center := model.mesh.get_aabb().get_center()
	var flat := id in ["floor","roof"]
	view.add_child(camera)
	camera.look_at_from_position(center+Vector3(4.2 if flat else 3.2, 6.4 if flat else 2.8,8),center)
	var image := TextureRect.new()
	image.texture = view.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = Vector2(150,111)
	image.position = Vector2(6,10)
	image.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(image)
