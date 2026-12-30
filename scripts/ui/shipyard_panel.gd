extends Control

const Plans := preload("res://scripts/structures/ship_plans.gd")
const Yard := preload("res://scripts/structures/shipyard.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const GOLD := Color("ffda8b")
const INK := Color("122432")
const FADED := Color("9cb7c3")
const IVORY := Color("f0e4cc")
const SEA := Color("64c3c2")
var player
var level := 1
var build := Button.new()
var note := Label.new()
var _delay := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(640,310)
	add_child(build)
	build.focus_mode = Control.FOCUS_NONE
	build.add_theme_color_override("font_color",GOLD)
	build.pressed.connect(_launch)
	add_child(note)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size",14)
	note.modulate = IVORY
	visibility_changed.connect(refresh)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_delay -= delta
		if _delay <= 0:
			refresh()


func refresh() -> void:
	if not player or not player.raft or not is_visible_in_tree():
		return
	_delay = .4
	var current: int = player.raft.tier
	level = mini(Plans.LAST, current+1)
	var reason := Yard.barrier(player)
	note.text = reason if reason else "O casco incorpora o convés. Móveis sem espaço voltam para a mochila."
	build.disabled = not reason.is_empty()
	build.text = "Porte máximo" if current == Plans.LAST else "Construir " + Plans.NAMES[level]
	queue_redraw()


func _launch() -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	var message := Yard.upgrade(player,level)
	if message.is_empty():
		refresh()
		return
	player._close_all_submenus()
	player._refresh_items()
	player._show_feedback(message)


func _label(text: String, at: Vector2, tint: Color, points: int, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(),at,text,align,width,points,tint)


func _draw() -> void:
	if not player or not player.raft:
		return
	var current: int = player.raft.tier
	var w := size.x
	var split := floorf(w*.52)
	var bottom := size.y
	build.position = Vector2(split+16,bottom-83)
	build.size = Vector2(w-split-32,37)
	note.position = Vector2(0,bottom-32)
	note.size = Vector2(w,25)
	draw_rect(Rect2(0,0,w,bottom),INK)
	for i in 4:
		var x := w*(i+.5)/4
		var tint := GOLD if i == level else (SEA if i <= current else FADED)
		draw_line(Vector2(w*i/4,35),Vector2(w*(i+1)/4,35),tint.darkened(.46))
		draw_circle(Vector2(x,35),4,tint)
		_label(Plans.NAMES[i],Vector2(x-w/8,23),tint,16,w/4,HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(split,55),Vector2(split,bottom-52),FADED.darkened(.59))
	_profile(Vector2(split*.5,168))
	var dims := 2.0*Plans.half(level)
	var text := ("Convés de %.1f × %.1f m" % [dims.x,dims.y]).replace(".",",")
	_label(text,Vector2(0,211),IVORY,17,split,HORIZONTAL_ALIGNMENT_CENTER)
	_label("Porão de carga   ·   +1 baú" if current < Plans.LAST else "Porão de carga",Vector2(0,235),SEA,15,split,HORIZONTAL_ALIGNMENT_CENTER)
	var progress: String = "Módulos instalados   %d / 4" % player.raft.module_count() if not current else "A bordo   ·   " + Plans.NAMES[current]
	_label(progress,Vector2(0,261),FADED,14,split,HORIZONTAL_ALIGNMENT_CENTER)
	if current < Plans.LAST:
		var y := 66.0
		for id in Plans.COSTS[level]:
			var n: int = player.inventory.get(id,0)
			var need: int = Plans.COSTS[level][id]
			var tint := SEA if n >= need else Color("ffa384")
			draw_texture_rect(Catalog.ITEMS[id].icon,Rect2(split+18,y-15,29,29),false)
			_label(Catalog.ITEMS[id].name,Vector2(split+55,y+5),IVORY,15)
			_label("%d / %d" % [n,need],Vector2(w-103,y+5),tint,15,85,HORIZONTAL_ALIGNMENT_RIGHT)
			y += 33
	else:
		_label("Brigue",Vector2(split+22,92),GOLD,23)
		_label("Use a escotilha para descer.",Vector2(split+22,132),IVORY,15)
		_label("Volte pela escada do porão.",Vector2(split+22,161),IVORY,15)
	draw_line(Vector2(15,bottom-39),Vector2(w-15,bottom-39),FADED.darkened(.62))


# Small naval elevation, drawn directly on the chart with no extra viewport.
func _profile(p: Vector2) -> void:
	var l := 74.0+level*14
	var peak := p+Vector2(l*.36,-87-level*6)
	for i in 4:
		draw_line(p+Vector2(-l-20+i*9,9+i*5),p+Vector2(l+20-i*9,9+i*5),SEA.darkened(.27+i*.13))
	var bow := p+Vector2(l+24,-37)
	draw_line(peak,bow,FADED)
	draw_line(peak,p+Vector2(-l,-14),FADED)
	for i in (1 if level == 1 else 2):
		var top := peak + Vector2(-l*.8*i,10*i)
		draw_line(top,Vector2(top.x,p.y-10),GOLD,2)
		draw_line(top,top+Vector2(-24,4),GOLD,3)
		draw_line(top+Vector2(-36,10),top+Vector2(37,10),GOLD,2)
		draw_colored_polygon(PackedVector2Array([top+Vector2(-31,12),top+Vector2(32,12),top+Vector2(26,34),top+Vector2(-33,34)]),IVORY)
		draw_colored_polygon(PackedVector2Array([top+Vector2(-33,37),top+Vector2(27,37),top+Vector2(33,59),top+Vector2(-38,59)]),IVORY.darkened(.17))
	draw_line(bow,p+Vector2(l*.64,-12),GOLD,2)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-l,-23),p+Vector2(-l*.66,-15),p+Vector2(l*.69,-15),p+Vector2(l,-22),p+Vector2(l*.78,5),p+Vector2(-l*.87,5)]),GOLD)
	for i in 9:
		draw_circle(p+Vector2((i-4)*l*.175,-7),2.2,INK)
