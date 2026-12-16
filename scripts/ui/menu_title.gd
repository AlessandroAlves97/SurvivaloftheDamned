extends Control

const FACE := preload("res://assets/ui/menu/Cinzel.ttf")
const INK := Color("f7eeda")
const CENTER := 250.0


func _line(words: String, y: float, width: float, pt: int, weight: int, tracking: int) -> void:
	var font := FontVariation.new()
	font.base_font = FACE
	font.variation_opentype = {2003265652: weight} # wght
	font.spacing_glyph = tracking
	var length := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x - tracking
	draw_set_transform(Vector2(CENTER - width * 0.5, y), 0.0, Vector2(width / length, 1.0))
	draw_string(font, Vector2.ZERO, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_line("SURVIVAL", 60.0, 365.0, 70, 560, 4)
	_line("OF THE", 91.0, 97.0, 18, 600, 4)
	_line("DAMNED", 157.0, 365.0, 76, 600, 6)
	for side in [-1.0, 1.0]:
		var tip := Vector2(CENTER + 71.0 * side, 84)
		var end := Vector2(CENTER + 174.0 * side, 84)
		draw_colored_polygon(PackedVector2Array([tip + Vector2.UP, tip + Vector2.DOWN, end]), INK)
		var knot := tip - Vector2(7 * side, 0)
		draw_colored_polygon(PackedVector2Array([knot + Vector2.LEFT * 5, knot + Vector2.UP * 2.5,
				knot + Vector2.RIGHT * 5, knot + Vector2.DOWN * 2.5]), INK)
