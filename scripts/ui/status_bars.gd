extends HBoxContainer

const HEART := preload("res://assets/ui/status/heart.png")
const BUBBLE := preload("res://assets/ui/status/bubble.png")
const DRUMSTICK := preload("res://assets/ui/status/drumstick.png")
const DROPLET := preload("res://assets/ui/status/droplet.png")
const LOW_COLOR := Color(1.0, 0.29, 0.31)

var _health: TextureProgressBar
var _oxygen: TextureProgressBar
var _hunger: TextureProgressBar
var _thirst: TextureProgressBar
var _normal_frame: StyleBoxFlat
var _low_frame: StyleBoxFlat
var _ascent_frame: StyleBoxFlat
var _pulse := 0.0
var ascent_warning := false


func _ready() -> void:
	_normal_frame = _make_frame(Color(0.31, 0.46, 0.58, 0.72))
	_low_frame = _make_frame(LOW_COLOR)
	_ascent_frame = _make_frame(Color.GOLD)
	_ascent_frame.set_border_width_all(2)
	set_process(false)
	_health = _add_status("Vida", HEART)
	_oxygen = _add_status("Oxigênio", BUBBLE)
	_hunger = _add_status("Fome", DRUMSTICK)
	_thirst = _add_status("Sede", DROPLET)


func update_stats(health: float, max_health: float, oxygen: float, max_oxygen: float,
		hunger: float, max_hunger: float, thirst: float, max_thirst: float, ascent_seconds := 0.0) -> void:
	_update_status(_health, health, max_health, Color(0.91, 0.30, 0.39), 25)
	_update_status(_oxygen, oxygen, max_oxygen, Color(0.35, 0.69, 0.96), 12)
	var warn := ascent_seconds > 0.0 and oxygen <= ascent_seconds + 4.0
	if warn != ascent_warning:
		ascent_warning = warn
		set_process(warn)
		_pulse = 0.0
		var frame := _low_frame if oxygen <= max_oxygen * 0.12 else _normal_frame
		_oxygen.get_parent().add_theme_stylebox_override("panel", _ascent_frame if warn else frame)
	_update_status(_hunger, hunger, max_hunger, Color(0.94, 0.63, 0.26), 25)
	_update_status(_thirst, thirst, max_thirst, Color(0.24, 0.80, 0.73), 25)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_pulse += delta
	var hue := LOW_COLOR if _oxygen.value <= 12.0 else Color("ffbf55")
	_ascent_frame.border_color = Color(hue, 0.72 + 0.28 * sin(_pulse * 6.0))


func _make_frame(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.058, 0.09, 0.94)
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(11)
	style.set_content_margin_all(5.0)
	return style


func _add_status(status_name: String, icon: Texture2D) -> TextureProgressBar:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _normal_frame)
	add_child(panel)

	var bar := TextureProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.accessibility_name = status_name
	bar.fill_mode = TextureProgressBar.FILL_BOTTOM_TO_TOP
	bar.nine_patch_stretch = true
	bar.custom_minimum_size = Vector2(48, 48)
	bar.step = 0.0
	bar.texture_under = icon
	bar.texture_progress = icon
	bar.tint_under = Color(0.27, 0.37, 0.47)
	panel.add_child(bar)

	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.07))
	label.add_theme_constant_override("outline_size", 5)
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar


func _update_status(bar: TextureProgressBar, value: float, maximum: float,
		fill_color: Color, low_threshold: int) -> void:
	var percent: float = clampf(value / maximum, 0.0, 1.0) * 100.0 if maximum > 0.0 else 0.0
	var is_low: bool = percent <= low_threshold
	var tint := LOW_COLOR if is_low else fill_color
	if roundi(bar.value) == roundi(percent) and bar.tint_progress == tint:
		return
	bar.value = percent
	bar.tint_progress = tint

	var panel := bar.get_parent() as PanelContainer
	var frame: StyleBoxFlat = _low_frame if is_low else _normal_frame
	if bar == _oxygen and ascent_warning:
		frame = _ascent_frame
	if panel.get_theme_stylebox("panel") != frame:
		panel.add_theme_stylebox_override("panel", frame)

	var label := bar.get_child(0) as Label
	label.text = "%d%%" % roundi(percent)
