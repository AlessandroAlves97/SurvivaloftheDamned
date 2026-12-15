extends CanvasLayer

const Bindings := preload("res://scripts/player/control_bindings.gd")

var _damage_overlay: ColorRect
var _death_screen: ColorRect
var _death_reason_label: Label
var _death_prompt_label: Label
var _pulse: Tween


func _ready() -> void:
	set_process(false)
	# Flash vermelho de dano (mordida de tubarão, veneno, sufocamento)
	_damage_overlay = ColorRect.new()
	_damage_overlay.name = "DamageOverlay"
	_damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_overlay.color = Color(0.82, 0.04, 0.04, 0.0)
	add_child(_damage_overlay)

	# Tela de Morte (Death Screen) em tela cheia
	_death_screen = ColorRect.new()
	_death_screen.name = "DeathScreen"
	_death_screen.visible = false
	_death_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.color = Color(0.025, 0.055, 0.09, 0.82)
	add_child(_death_screen)

	var center_box := CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.add_child(center_box)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 290)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("0e2231")
	card_style.set_border_width_all(2)
	card_style.border_color = Color(0.85, 0.18, 0.18, 0.9)
	card_style.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel", card_style)
	center_box.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 28)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "VOCÊ MORREU"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 38)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.22, 0.22, 1.0))
	title_lbl.add_theme_constant_override("outline_size", 6)
	title_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	vbox.add_child(title_lbl)

	_death_reason_label = Label.new()
	_death_reason_label.text = "Causa da morte: Desconhecida"
	_death_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_death_reason_label.add_theme_font_size_override("font_size", 20)
	_death_reason_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 1.0))
	vbox.add_child(_death_reason_label)

	var penalty_lbl := Label.new()
	penalty_lbl.text = "Você perdeu os itens que carregava. Os baús continuam intactos."
	penalty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	penalty_lbl.add_theme_font_size_override("font_size", 15)
	penalty_lbl.add_theme_color_override("font_color", Color(0.78, 0.78, 0.82, 0.9))
	vbox.add_child(penalty_lbl)

	_death_prompt_label = Label.new()
	_death_prompt_label.text = "Pressione [ESPAÇO] para renascer"
	_death_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_prompt_label.add_theme_font_size_override("font_size", 22)
	_death_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	_death_prompt_label.add_theme_constant_override("outline_size", 4)
	_death_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	vbox.add_child(_death_prompt_label)


func update_shortcuts(settings: Bindings) -> void:
	_death_prompt_label.text = "Pressione [%s] para renascer" % settings.label("jump")


func flash(strength: float) -> void:
	_damage_overlay.color.a = maxf(strength, _damage_overlay.color.a)
	set_process(true)


func _process(delta: float) -> void:
	_damage_overlay.color.a = move_toward(_damage_overlay.color.a, 0.0, delta * 1.4)
	if _damage_overlay.color.a <= 0.0:
		set_process(false)


func show_death(reason: String) -> void:
	_death_reason_label.text = "Causa da morte: %s" % reason
	_death_screen.show()
	_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_death_prompt_label, "modulate:a", 0.65, 0.95)
	_pulse.tween_property(_death_prompt_label, "modulate:a", 1.0, 0.95)


func reset() -> void:
	if _pulse:
		_pulse.kill()
	_death_prompt_label.modulate = Color.WHITE
	_damage_overlay.color.a = 0.0
	_death_screen.hide()
	set_process(false)
