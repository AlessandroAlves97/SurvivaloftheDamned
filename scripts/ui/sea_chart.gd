extends Control

const Bindings := preload("res://scripts/player/control_bindings.gd")

const Logbook := preload("res://scripts/world/chart_log.gd")
const PAPER := preload("res://shaders/sea_chart.gdshader")
const INK := Color("412b1d")
const RUST := Color("a13922")
const NAVY := Color("183d40")
const CREAM := Color("ffecbe")
const FOOTER := 50.0

var _center_key := "Espaço"
var _close_key := "M"
var logbook := Logbook.new()
var marks := PackedVector2Array()
var _paper := ColorRect.new()
var _material := ShaderMaterial.new()
var _atlas: Image
var _texture: ImageTexture
var _origin := Vector2i.MAX
var _revision := -1
var _player := Vector2.ZERO
var _raft := Vector2.INF
var _heading := Vector2.ZERO
var _center := Vector2.ZERO
var _follow := true
var _dragging := false
var _cursor := Vector2.INF
var _zoom := 6.4
var _scale := 1.0
var _sheet := Vector2.ZERO
var _serif := SystemFont.new()
var _italic := SystemFont.new()


func _ready() -> void:
	_serif.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Liberation Serif", "serif"])
	_italic.font_names = _serif.font_names
	_italic.font_italic = true
	var shade := ColorRect.new()
	shade.color = Color(0.018, 0.034, 0.048, 0.81)
	_material.shader = PAPER
	_paper.material = _material
	for layer in [shade, _paper]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.show_behind_parent = true
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_exited.connect(_clear_cursor)
	hidden.connect(_clear_cursor)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if size.x < 1 or size.y < 1:
		return
	_scale = minf(size.x / 1152.0, size.y / 648.0)
	_sheet = size / _scale - Vector2.DOWN * FOOTER
	_paper.offset_bottom = -FOOTER * _scale
	_material.set_shader_parameter("sheet_size", _sheet)
	_zoom = maxf(_zoom, _min_zoom())
	if visible:
		_refresh()


func _min_zoom() -> float:
	return maxf(_sheet.x, _sheet.y) / 820.0


func observe(player: Node3D, height_at: Callable, sea_level: float) -> void:
	var pos := player.global_position
	var old_player := _player
	_player = Vector2(pos.x, pos.z)
	logbook.survey(_player, height_at, sea_level)
	if not visible:
		return
	if _follow and _center != _player:
		_center = _player
		_refresh()
	elif _revision != logbook.revision:
		_refresh()
	elif old_player != _player:
		queue_redraw()
	var old_raft := _raft
	_raft = Vector2.INF
	if player.raft:
		var boat: Vector3 = player.raft.global_position
		var point := Vector2(boat.x, boat.z)
		if logbook.known(point):
			_raft = point
	var facing := -player.global_basis.z
	var direction := Vector2(facing.x, facing.z) if int(player.inventory.get("compass", 0)) > 0 else Vector2.ZERO
	if _heading != direction or old_raft != _raft:
		_heading = direction
		queue_redraw()


func open() -> void:
	_dragging = false
	show()
	recenter()


func recenter() -> void:
	_follow = true
	_center = _player
	_refresh()


func _refresh() -> void:
	var origin := logbook.atlas_origin(_center)
	if origin != _origin or _revision != logbook.revision:
		_origin = origin
		_revision = logbook.revision
		if not _atlas:
			_atlas = Image.create_empty(Logbook.ATLAS, Logbook.ATLAS, false, Image.FORMAT_RG8)
		logbook.render_pages(_atlas, origin)
		if not _texture:
			_texture = ImageTexture.create_from_image(_atlas)
			_material.set_shader_parameter("survey", _texture)
		else:
			_texture.update(_atlas)
	var middle := (_center / Logbook.STEP - Vector2(origin) + Vector2.ONE * 0.5) / Logbook.ATLAS
	_material.set_shader_parameter("atlas_center", middle)
	_material.set_shader_parameter("atlas_scale", 1.0 / (_zoom * Logbook.STEP * Logbook.ATLAS))
	_material.set_shader_parameter("pixels_per_m", _zoom)
	_material.set_shader_parameter("grid_offset", _center.posmod(25.0))
	_material.set_shader_parameter("wave_offset", _center.posmodv(Vector2(192, 144)))
	queue_redraw()


func _to_sheet(world: Vector2) -> Vector2:
	return _sheet * 0.5 + (world - _center) * _zoom


func _to_world(point: Vector2) -> Vector2:
	return _center + (point - _sheet * 0.5) / _zoom


func _pan(target: Vector2) -> void:
	_follow = false
	_center = target.clamp(logbook.bounds.position, logbook.bounds.end)
	_refresh()


func _clear_cursor() -> void:
	_cursor = Vector2.INF
	queue_redraw()


func _hover_site() -> String:
	if _cursor.is_finite() and not _dragging:
		for id: String in logbook.discovered:
			var pin := _territory_pin(logbook.bosses[id])
			if pin.distance_squared_to(_cursor / _scale) <= 18.0 * 18.0:
				return id
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var old_site := _hover_site()
		_cursor = event.position
		if _dragging:
			_pan(_center - event.relative / (_scale * _zoom))
			accept_event()
		elif old_site != _hover_site():
			queue_redraw()
		return
	if not event is InputEventMouseButton:
		return
	_cursor = event.position
	var point: Vector2 = event.position / _scale
	if event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed and _inside(point)
		queue_redraw()
	if not event.pressed or not _inside(point):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			var world := _to_world(point)
			_zoom = clampf(_zoom * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), _min_zoom(), 18.0)
			_pan(_center + world - _to_world(point))
		MOUSE_BUTTON_RIGHT:
			_toggle_mark(point)
	accept_event()


func _toggle_mark(point: Vector2) -> void:
	for i in marks.size():
		if _to_sheet(marks[i]).distance_to(point) <= 15.0:
			marks.remove_at(i)
			queue_redraw()
			return
	var world := _to_world(point)
	if logbook.known(world):
		marks.append(world)
		queue_redraw()


func _inside(p: Vector2) -> bool:
	return Rect2(Vector2(63, 99), _sheet - Vector2(126, 196)).has_point(p)


func _draw() -> void:
	if not visible or _sheet == Vector2.ZERO:
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * _scale)
	_frame()
	for mark in marks:
		var point := _to_sheet(mark)
		if _inside(point):
			_cross(point)
	if _raft.is_finite():
		var boat := _to_sheet(_raft)
		if _inside(boat) and boat.distance_to(_to_sheet(_player)) > 24.0:
			_anchor(boat)
	var legend := "Apex"
	for id: String in logbook.discovered:
		var site := logbook.bosses[id]
		_territory(site)
		if not site.apex:
			legend = "Chefes"
	var here := _to_sheet(_player)
	if _inside(here):
		_position(here, _heading)
	_guides(legend)
	var id := _hover_site()
	if not id.is_empty():
		_boss_card(logbook.bosses[id])


func _label(at: Vector2, title: String, height: int, color := INK, font: Font = _serif) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, (at - Vector2(width * 0.5, 0)).round(), title, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _diamond(at: Vector2, size_px: float, color := INK) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2.UP * size_px, at + Vector2.RIGHT * size_px,
		at + Vector2.DOWN * size_px, at + Vector2.LEFT * size_px]), color)


func _frame() -> void:
	var area := Rect2(44, 39, _sheet.x - 88, _sheet.y - 78)
	draw_rect(area, INK, false, 2.0)
	draw_rect(area.grow(-6), INK, false, 1.15, true)
	draw_rect(area.grow(-10), Color(INK, .53), false, 1.0, true)
	for o in [area.position, area.end]:
		var sign_dir := 1 if o == area.position else -1
		for axis in [Vector2.RIGHT, Vector2.DOWN]:
			var count := roundi(area.size.dot(axis) / 22.)
			for i in range(1, count, 2):
				var a: Vector2 = o + axis * sign_dir * area.size.dot(axis) * i / count + (Vector2.ONE - axis) * sign_dir * 3
				draw_line(a, a + axis * sign_dir * area.size.dot(axis) / count, INK, 5)
		for corner in [o, Vector2(o.x, _sheet.y - o.y)]:
			_diamond(corner, 9)
			_diamond(corner, 4, CREAM)
	var mid := _sheet.x * .5
	for side in [-1.0, 1.0]:
		var p := Vector2(mid + side * 120, 75)
		draw_line(p, p + Vector2(side * 109, 0), Color(INK, 0.72), 1.2, true)
		_diamond(p, 4)
		_diamond(p + Vector2(side * 96, 0), 3)
	_label(Vector2(mid, 85), "Carta Náutica", 32, INK, _italic)
	var rose := Vector2(146, 147)
	if _margin_empty(rose, Vector2(63, 63)):
		_rose(rose, area.grow(-13))
	_distance_scale(Vector2(_sheet.x - 151, 85))
	_ship(Vector2(_sheet.x - 165, _sheet.y - 103))


func _rose(c: Vector2, box: Rect2) -> void:
	var sepia := Color(INK, .77)
	for i in 32:
		var direction := Vector2.UP.rotated(i * TAU / 32.0)
		if i % 2 == 0:
			var reach := _sheet.length()
			for axis in 2:
				if not is_zero_approx(direction[axis]):
					var edge := box.end[axis] if direction[axis] > 0 else box.position[axis]
					reach = minf(reach, (edge - c[axis]) / direction[axis])
			draw_line(c + direction * 64., c + direction * reach, Color(INK, .15), 1., true)
		draw_line(c + direction * (42 if i % 2 else 39), c + direction * 47, sepia, 1.1, true)
	for radius in [38, 47, 50]:
		draw_arc(c, radius, 0, TAU, 96, sepia, 1.1, true)
	for i in 8:
		var d := Vector2.UP.rotated((i + 1) * TAU / 8.0)
		var length_px := 35 if i % 2 == 0 else 56
		var tip := c + d * length_px
		var flank := d.orthogonal() * (5.5 if i % 2 == 0 else 9.0)
		var pigment := RUST if i == 7 else INK
		draw_colored_polygon(PackedVector2Array([c - flank, tip, c]), pigment)
		draw_colored_polygon(PackedVector2Array([c + flank, tip, c]), CREAM)
		draw_polyline(PackedVector2Array([c - flank, tip, c + flank]), pigment, 1.2, true)
	draw_circle(c, 6, INK)
	draw_circle(c, 3, CREAM)
	for i in 4:
		var pos := c + Vector2.UP.rotated(i * PI * .5) * 67.
		_label(pos + Vector2.DOWN * 6, ["N", "L", "S", "O"][i], 19, RUST if i == 0 else INK)


func _distance_scale(c: Vector2) -> void:
	var meters := 10
	if _zoom < 2.8:
		meters = 50
	elif _zoom < 5.6:
		meters = 25
	elif _zoom > 12.:
		meters = 5
	var length_px := meters * _zoom
	var bar := Rect2(c.x - length_px * .5, c.y, length_px, 5)
	draw_rect(bar, CREAM)
	draw_rect(bar, INK, false, 1.3)
	for i in 4:
		draw_rect(Rect2(bar.position + Vector2.RIGHT * i * length_px / 4., Vector2(length_px / 8., 5.)), INK)
	_label(c - Vector2(0, 6), "%d m" % meters, 16)


func _position(c: Vector2, direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		var side := direction.orthogonal() * 6
		var tip := c + direction * 21
		draw_colored_polygon(PackedVector2Array([c - side, tip, c + side]), RUST)
		draw_polyline(PackedVector2Array([c - side, tip, c + side]), CREAM, 2, true)
	draw_circle(c, 9, INK, true, -1, true)
	draw_circle(c, 8, CREAM, true, -1, true)
	draw_circle(c, 5.5, RUST, true, -1, true)


# Use the same logical coordinates for drawing and for pointer hit detection.
func _territory_pin(site: Logbook.BossSite) -> Vector2:
	var pin := _to_sheet(site.center)
	var here := _to_sheet(_player)
	var area := Rect2(Vector2(82, 116), _sheet - Vector2(164, 238))
	if not area.has_point(pin):
		if not _follow or _player.distance_to(site.center) > site.radius:
			return Vector2.INF
		var ray := pin - here
		var reach := area.end - here
		var ratio := maxf(absf(ray.x) / reach.x, absf(ray.y) / reach.y)
		return here + ray / maxf(1.0, ratio)
	if pin.distance_to(here) < 42.0:
		var offset := -49.0 if pin.y <= here.y else 49.0
		if pin.y + offset < area.position.y or pin.y + offset > area.end.y:
			pin.x += 49.0 if pin.x < _sheet.x * 0.5 else -49.0
		else:
			pin.y += offset
	return pin


func _territory(site: Logbook.BossSite) -> void:
	var pin := _territory_pin(site)
	if not pin.is_finite():
		return
	var actual := _to_sheet(site.center)
	if not actual.is_equal_approx(pin):
		if actual.distance_to(_to_sheet(_player)) < 42.0:
			draw_line(actual, pin, INK, 1.6, true)
		else:
			var dir := pin.direction_to(actual)
			var flank := dir.orthogonal() * 6
			draw_colored_polygon([pin + dir * 28, pin + dir * 18 + flank, pin + dir * 18 - flank], Color.BLACK)
	_skull(pin, 1.0)


func _skull(c: Vector2, factor: float) -> void:
	draw_set_transform(c * _scale, 0, Vector2.ONE * factor * _scale)
	var outline := PackedVector2Array([
		Vector2(-7, 14), Vector2(-8, 8), Vector2(-12, 7), Vector2(-14, 3),
		Vector2(-14, -5), Vector2(-12, -10), Vector2(-7, -14), Vector2(0, -15),
		Vector2(7, -14), Vector2(12, -10), Vector2(14, -5), Vector2(14, 3),
		Vector2(12, 7), Vector2(8, 8), Vector2(7, 14), Vector2(-7, 14)])
	draw_colored_polygon(outline, Color.WHITE)
	draw_polyline(outline, Color.BLACK, 2.5, true)
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(6.0 * side, 0), 4.1, Color.BLACK, true, -1, true)
		draw_line(Vector2(side * 2.4, 9), Vector2(side * 2.4, 14), Color.BLACK, 1.8, true)
	draw_colored_polygon([Vector2(0, 2), Vector2(-2.4, 7), Vector2(2.4, 7)], Color.BLACK)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * _scale)


func _boss_card(site: Logbook.BossSite) -> void:
	var pin := _territory_pin(site)
	var width := _serif.get_string_size(site.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var half := Vector2(maxf(112, width * 0.5 + 18), 36)
	var direction := 1.0 if pin.x >= _to_sheet(_player).x else -1.0
	var reach := half.x * 2 + 27
	if pin.x + direction * reach > _sheet.x - 65 or pin.x + direction * reach < 65:
		direction = -direction
	var c := pin + Vector2(direction * (half.x + 27), 0)
	c.y = clampf(c.y, 102 + half.y, _sheet.y - 108 - half.y)
	var box := Rect2(c - half, half * 2)
	draw_rect(Rect2(box.position + Vector2(3, 4), box.size), Color("1b110c48"))
	draw_rect(box, Color("251b14"))
	draw_rect(box.grow(-4), Color("b69867"), false, 1.0, true)
	var gold := Color("e0be80")
	for side in [-1.0, 1.0]:
		var p := c + Vector2((half.x - 26) * side, -13)
		draw_line(p, p - Vector2(16 * side, 0), gold, 1, true)
		_diamond(p, 2.5, gold)
	_label(c + Vector2(0, -8), "TERRITÓRIO APEX" if site.apex else "CHEFE", 13, gold)
	_label(c + Vector2(0, 19), site.title, 22, CREAM)


func _anchor(c: Vector2) -> void:
	for color in [CREAM, NAVY]:
		var thick := 4.8 if color == CREAM else 2.3
		draw_arc(c + Vector2.UP * 8, 3, 0, TAU, 16, color, thick, true)
		draw_line(c - Vector2(0, 6), c + Vector2(0, 9), color, thick, true)
		draw_line(c - Vector2(6, 3), c + Vector2(6, -3), color, thick, true)
		draw_arc(c, 9, .15, PI - .15, 18, color, thick, true)
		for sign_dir in [-1, 1]:
			_diamond(c + Vector2(sign_dir * 9, 2), thick, color)


func _cross(c: Vector2) -> void:
	for dir in [Vector2(9, 10), Vector2(10, -8)]:
		draw_line(c - dir, c + dir, CREAM, 5, true)
	for dir in [Vector2(9, 10), Vector2(10, -8)]:
		draw_line(c - dir, c + dir, RUST, 3.3, true)


func update_shortcuts(settings: Bindings) -> void:
	_center_key = settings.label("jump")
	_close_key = settings.label("toggle_map")
	queue_redraw()


func _guides(legend: String) -> void:
	var mid := _sheet.x * .5
	var y := _sheet.y - 76
	if not logbook.discovered.is_empty():
		mid -= 58
		_skull(Vector2(mid + 208, y), 0.69)
		_label(Vector2(mid + 257, y + 6), legend, 18, RUST, _italic)
	_position(Vector2(mid - 167, y), Vector2.ZERO)
	_anchor(Vector2(mid - 60, y))
	_cross(Vector2(mid + 88, y))
	_label(Vector2(mid - 126, y + 6), "Você", 18, INK, _italic)
	_label(Vector2(mid - 5, y + 6), "Jangada", 18, INK, _italic)
	_label(Vector2(mid + 139, y + 6), "Marca", 18, INK, _italic)
	var font := get_theme_default_font()
	var hints := ["Arrastar", "Mover", "Roda", "Zoom", "Botão direito", "Marcar", _center_key, "Centralizar", _close_key + " / Esc", "Fechar"]
	var widths := PackedFloat32Array()
	var total := -32.0
	for i in hints.size():
		var w := font.get_string_size(hints[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + (30 if i % 2 == 0 else 32)
		widths.append(w)
		total += w
	var left := (_sheet.x - total) * .5
	for i in hints.size():
		var key := i % 2 == 0
		var w := widths[i] - (10 if key else 32)
		if key:
			draw_rect(Rect2(left, _sheet.y + 1, w, 30), Color(CREAM, 0.52), false, 1.0)
		_label(Vector2(left + w * .5, _sheet.y + 22), hints[i], 16, CREAM if key else Color.WHITE, font)
		left += widths[i]


# Leave room for the chart when the voyage crosses a margin illustration.
func _margin_empty(c: Vector2, half: Vector2) -> bool:
	for x in range(-int(half.x), int(half.x) + 1, 16):
		for y in range(-int(half.y), int(half.y) + 1, 16):
			if logbook.known(_to_world(c + Vector2(x, y))):
				return false
	return true


func _ship(c: Vector2) -> void:
	if not _margin_empty(c - Vector2(0, 48), Vector2(80, 56)):
		return
	draw_set_transform(c * _scale, 0, Vector2.ONE * _scale)
	var sepia := Color(INK, .71)
	var faded := Color(INK, .46)
	var hull := PackedVector2Array([Vector2(-53,-26),Vector2(-38,-26),Vector2(-32,-20),
		Vector2(36,-18),Vector2(63,-27),Vector2(41,-4),Vector2(-29,-4),Vector2(-47,-12)])
	draw_colored_polygon(hull, sepia)
	draw_polyline(PackedVector2Array([Vector2(-47,-19),Vector2(-29,-12),Vector2(38,-11),Vector2(52,-18)]), CREAM,1.2,true)
	for i in 10:
		draw_circle(Vector2(-31 + 7 * i, -8), 1.2, CREAM)
	draw_line(Vector2(38,-19), Vector2(77,-37), sepia, 1.7, true)
	for i in 3:
		var x := i * 32 - 34
		var h: int = [66, 100, 78][i]
		draw_line(Vector2(x,-h),Vector2(x,-17),sepia,2.0,true)
		draw_line(Vector2(x,-h+4), Vector2(x+39,-21), faded,1.0,true)
		draw_line(Vector2(x,-h+3), Vector2(x-26,-23), faded,1.0,true)
		draw_colored_polygon(PackedVector2Array([Vector2(x,-h), Vector2(x-18,-h+4), Vector2(x,-h+7)]), sepia)
		var tiers := 3 if i == 1 else 2
		for j in tiers:
			var height := float(h - 35) / tiers
			var y := -h + 12 + j * height
			var a := Vector2(x, y)
			var w := 8 + 2 * j
			var sail := PackedVector2Array([a + Vector2(-w,0), a + Vector2(w,1),
				a + Vector2(w+4,height*.45), a + Vector2(w+2,height-1),
				a + Vector2(-1,height-4), a + Vector2(-w,height-2), a + Vector2(-w+3,height*.5), a + Vector2(-w,0)])
			draw_colored_polygon(sail, Color("e3c48d"))
			draw_polyline(sail, sepia, 1.4, true)
			for k in 4:
				draw_line(a + Vector2(-w+2+k*3,2), a + Vector2(-w+4+k*3,7-k), faded,1.,true)
	for i in 26:
		var p := Vector2(sin(i * 37.) * 59. - 13, 3 + sin(i * 2.46) * 6)
		draw_line(p, p + Vector2(12 + i % 5 * 5, .6), faded, 1.1, true)
	for p in [Vector2(-60,-77),Vector2(-77,-64),Vector2(50,-92)]:
		draw_polyline(PackedVector2Array([p-Vector2(7,3),p-Vector2(2,2),p,p+Vector2(3,-4),p+Vector2(8,-5)]),sepia,1.3,true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * _scale)
