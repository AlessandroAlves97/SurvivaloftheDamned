extends RefCounted

const Waters := preload("res://scripts/world/apex_waters.gd")

## One survey sample per terrain vertex. Unvisited water and land have the
## same empty pixel. Only the pages reached during this voyage are allocated.
const STEP := 2.0
const RADIUS := 13
const PAGE := 64
const ATLAS := 512

class BossSite:
	var center: Vector2
	var radius: float
	var title: String
	var apex: bool


var bosses: Dictionary[String, BossSite] = {}
var _pages: Dictionary[Vector2i, Image] = {}
var _last := Vector2i.MAX
var discovered: Array[String] = []
var bounds := Rect2()
var revision := 0


func _init() -> void:
	for id: String in Waters.CENTERS:
		register_boss(id, Waters.NAMES[id], Waters.CENTERS[id], Waters.TERRITORY, true)


## Register before restoring a voyage, independently of the creature's spawn.
func register_boss(id: String, title: String, center: Vector2, radius: float, apex := false) -> void:
	var site := BossSite.new()
	site.center = center
	site.radius = radius
	site.title = title
	site.apex = apex
	bosses[id] = site


func survey(position: Vector2, sample_height: Callable, sea_level: float) -> void:
	var center := Vector2i((position / STEP).round())
	if center == _last:
		return
	_last = center
	for y in range(-RADIUS, RADIUS + 1):
		var width := floori(sqrt(float(RADIUS * RADIUS - y * y)))
		for x in range(-width, width + 1):
			var cell := center + Vector2i(x, y)
			var key := _page_key(cell)
			if not _pages.has(key):
				_pages[key] = Image.create_empty(PAGE, PAGE, false, Image.FORMAT_RG8)
			var page := _pages[key]
			var pixel := cell - key * PAGE
			if page.get_pixelv(pixel).g > 0.0:
				continue
			var world := Vector2(cell) * STEP
			var height := float(sample_height.call(world.x, world.y)) - sea_level
			# Reserve most of the palette for shallow water and the shoreline.
			var tone := 0.5 + (height + 6.0) / (288.0 if height < -6.0 else 32.0)
			page.set_pixelv(pixel, Color(clampf(tone, 0.0, 1.0), 1.0, 0.0))
			bounds = Rect2(world, Vector2.ZERO) if revision == 0 else bounds.expand(world)
			revision += 1

	for id: String in bosses:
		var site := bosses[id]
		if not discovered.has(id) and position.distance_to(site.center) <= site.radius:
			discovered.append(id)
			bounds = bounds.expand(site.center)
			revision += 1


func known(position: Vector2) -> bool:
	var cell := Vector2i((position / STEP).round())
	var key := _page_key(cell)
	return _pages.has(key) and _pages[key].get_pixelv(cell - key * PAGE).g > 0.0


func _page_key(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PAGE).floor())


func atlas_origin(center: Vector2) -> Vector2i:
	return (Vector2i((center / (STEP * PAGE)).round()) - Vector2i.ONE * (ATLAS / (2 * PAGE))) * PAGE


func render_pages(target: Image, origin: Vector2i) -> void:
	target.fill(Color.BLACK)
	var rect := Rect2i(0, 0, PAGE, PAGE)
	for y in range(0, ATLAS, PAGE):
		for x in range(0, ATLAS, PAGE):
			var offset := Vector2i(x, y)
			var key := _page_key(origin + offset)
			if _pages.has(key):
				target.blit_rect(_pages[key], rect, offset)


func snapshot() -> Dictionary:
	var pages := []
	for key: Vector2i in _pages:
		var cells := _pages[key].get_data().compress(FileAccess.COMPRESSION_DEFLATE)
		pages.append([key.x, key.y, Marshalls.raw_to_base64(cells)])
	return {"apex": discovered.duplicate(), "pages": pages, "bounds": [bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]}


func restore(data: Dictionary) -> void:
	_pages.clear()
	_last = Vector2i.MAX
	var b: Array = data.bounds
	bounds = Rect2(b[0], b[1], b[2], b[3])
	for page: Array in data.pages:
		var bytes := Marshalls.base64_to_raw(page[2]).decompress(PAGE * PAGE * 2, FileAccess.COMPRESSION_DEFLATE)
		if bytes.size() == PAGE * PAGE * 2:
			_pages[Vector2i(page[0], page[1])] = Image.create_from_data(PAGE, PAGE, false, Image.FORMAT_RG8, bytes)
	discovered.clear()
	# The original voyage format stores discovered IDs under "apex".
	# Only older charts without that list infer an Apex from surveyed terrain.
	var saved: Array = data.get("apex", [])
	for id: String in bosses:
		var center := bosses[id].center
		if id in saved or (not data.has("apex") and bosses[id].apex and known(center)):
			discovered.append(id)
			bounds = bounds.expand(center)
	revision += 1
