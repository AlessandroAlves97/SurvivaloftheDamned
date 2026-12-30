extends Label

## Shared purse readout in the backpack and at the counter.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color",Color("f5cf81"))
	add_theme_font_size_override("font_size",17)
	set_balance(0)


func set_balance(balance: int, prefix := "") -> void:
	text = prefix + "%d Ouro" % balance
	custom_minimum_size.x = get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+27
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x-custom_minimum_size.x+11,size.y*.5)
	draw_circle(c+Vector2.DOWN,9,Color("805325"),true,-1,true)
	draw_circle(c,8.5,Color("efbb54"),true,-1,true)
	draw_arc(c,6,0,TAU,18,Color("aa6a2b"),1.3,true)
	draw_colored_polygon([c+Vector2.UP*5,c+Vector2.RIGHT*3,c+Vector2.DOWN*5,c+Vector2.LEFT*3],Color("fff0ad"))
