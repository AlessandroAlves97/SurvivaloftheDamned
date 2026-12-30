extends Button

const Bindings := preload("res://scripts/player/control_bindings.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")

signal item_dropped(item_id: String, source_slot: int, destination_slot: int)
signal secondary_pressed(item_id: String)
signal storage_double_clicked(item_id: String)

enum StorageSide { NONE, INVENTORY, CONTAINER }

var units := 0
var item_id: String = ""
var hotbar_index: int = -1
var draggable: bool = false
var drop_target: bool = false
var storage_side: StorageSide = StorageSide.NONE
var storage_session: int = 0
var _icon: TextureRect
var _key: Label
var _count: Label
var _normal: StyleBoxFlat
var _hover: StyleBoxFlat
var _selected: StyleBoxFlat


func _ready() -> void:
	_normal = _frame(Color(0.045, 0.085, 0.12), Color(0.19, 0.30, 0.37))
	_hover = _frame(Color(0.081, 0.16, 0.21), Color(0.39, 0.72, 0.78))
	_selected = _frame(Color(0.13, 0.19, 0.22), Color(0.97, 0.79, 0.46), 2)
	add_theme_stylebox_override("pressed", _selected)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	set_highlighted(false)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_icon)
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 5
	_icon.offset_right = -5
	_icon.offset_top = 5
	_icon.offset_bottom = -5

	_key = _counter(HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	_count = _counter(HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_BOTTOM)


var _fraction := -1.0


func set_item(id: String, count_text: String = "", key_hint: String = "", enough: bool = true) -> void:
	var details: Dictionary = Catalog.ITEMS.get(id, {})
	item_id = id
	units = count_text.to_int()
	_fraction = -1.0
	_icon.texture = details.get("icon")
	_key.text = key_hint
	_count.text = count_text
	_count.modulate = Color.WHITE if enough else Color(1.0, 0.51, 0.46)
	_icon.modulate = Color.WHITE if enough else Color(0.74, 0.76, 0.78)
	match item_id:
		"clay": _icon.modulate *= Color(1.65, 0.92, 0.56)
		"empty_canteen": _icon.modulate = Color(0.78, 0.76, 0.73, 0.58)
		"salt_canteen": _icon.modulate = Color(0.64, 1.0, 0.78)
		"canteen": _icon.modulate = Color(0.68, 0.90, 1.0)
	queue_redraw()
	var title: String = details.get("name", "")
	accessibility_name = title if not title.is_empty() else "Slot vazio"
	tooltip_text = "%s\n%s" % [title, details["description"]] if not title.is_empty() else ""


func show_durability(wear = null) -> void:
	var limit := Catalog.durability(item_id)
	if limit <= 0:
		return
	var left: int = wear.current(item_id) if wear != null else limit
	_fraction = float(left) / limit
	tooltip_text += "\nDurabilidade · %d / %d" % [left, limit]


func _draw() -> void:
	if _fraction >= 0.0:
		var bar := Rect2(6, size.y - 6, size.x - 22, 3)
		draw_rect(bar, Color("28363b"))
		bar.size.x *= _fraction
		draw_rect(bar, Color("7fd4b2") if _fraction > 0.25 else Color("ff855b"))
	# A different silhouette for each state, even without colour.
	var center := Vector2(10, size.y - 11)
	match item_id:
		"empty_canteen":
			draw_arc(center, 4, 0, TAU, 14, Color.ANTIQUE_WHITE, 1.5, true)
		"salt_canteen":
			for y in [-2, 2]:
				draw_polyline(PackedVector2Array([center + Vector2(-5,y), center + Vector2(-2,y-1), center + Vector2(2,y+1), center + Vector2(5,y)]), Color.AQUAMARINE, 1.5, true)
		"canteen":
			draw_texture_rect(preload("res://assets/ui/status/droplet.png"), Rect2(center - Vector2(6, 7), Vector2(12, 14)), false, Color.SKY_BLUE)


func set_highlighted(selected: bool) -> void:
	add_theme_stylebox_override("normal", _selected if selected else _normal)
	add_theme_stylebox_override("hover", _selected if selected else _hover)


func _make_custom_tooltip(for_text: String) -> Object:
	if mouse_filter == MOUSE_FILTER_IGNORE or item_id.is_empty() or for_text.strip_edges().is_empty():
		return null
	var panel := PanelContainer.new()
	var style := _frame(Color(0.035, 0.065, 0.095), Color(0.31, 0.49, 0.58))
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	panel.add_child(content)
	var title := Label.new()
	title.text = for_text.get_slice("\n", 0)
	title.add_theme_font_size_override("font_size", 17)
	title.modulate = Color(0.98, 0.83, 0.60)
	content.add_child(title)
	var detail := Label.new()
	detail.text = Bindings.prompt(for_text.substr(title.text.length() + 1))
	detail.custom_minimum_size.x = 254
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 14)
	content.add_child(detail)
	return panel


func _counter(horizontal: HorizontalAlignment, vertical: VerticalAlignment) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = horizontal
	label.vertical_alignment = vertical
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.05))
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 6
	label.offset_right = -6
	label.offset_top = 3
	label.offset_bottom = -3
	return label


func _frame(background: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(0)
	return style


func _gui_input(event: InputEvent) -> void:
	if draggable and not item_id.is_empty() and event is InputEventMouseButton:
		if storage_side != StorageSide.NONE and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
			storage_double_clicked.emit(item_id)
			accept_event()
			return
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			secondary_pressed.emit(item_id)
			accept_event()


func _get_drag_data(_position: Vector2) -> Variant:
	if not draggable or item_id.is_empty():
		return null
	var preview := TextureRect.new()
	preview.texture = _icon.texture
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(64, 64)
	preview.position = -preview.size * 0.5
	set_drag_preview(preview)
	if storage_side != StorageSide.NONE:
		return {"item_id": item_id, "storage_side": storage_side, "storage_session": storage_session, "units": units}
	return {"item_id": item_id, "source_slot": hotbar_index}


static func is_item_drag(data: Variant) -> bool:
	return data is Dictionary and data.get("item_id") is String and data.get("source_slot") is int


func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	return drop_target and is_item_drag(data) and (hotbar_index >= 0 or data.source_slot >= 0)


func _drop_data(_position: Vector2, data: Variant) -> void:
	item_dropped.emit(data.item_id, data.source_slot, hotbar_index)
