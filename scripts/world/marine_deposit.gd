extends StaticBody3D

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Debris := preload("res://scripts/effects/harvest_debris.gd")
const HITS := {"stone": 4, "copper": 5, "tin": 6, "coal": 3, "iron": 6, "titanium": 6}
const REQUIRED := {"iron": 1, "titanium": 3}
const RENEW_SECONDS := 600.0
const Ore := preload("res://scripts/world/ore_mesh.gd")
const Seam := preload("res://scripts/world/ore_seam.gd")

var seam: Seam
var mineral: String
var key: String
var remaining: int
var _yield_seed: int
var _state: Dictionary
var _clock: Callable
var _visual := MeshInstance3D.new()
var _collider := CollisionShape3D.new()


func setup(id: String, resource: String, state: Dictionary, clock: Callable) -> void:
	key = id
	# Use the original floor rotation for loot before aligning to the wall.
	_yield_seed = hash([key, rotation.y]) & 0x7fffffff
	if seam != null:
		rotation.y = 0
	mineral = resource
	_state = state
	_clock = clock
	name = "Deposit_" + id
	add_to_group("marine_deposit")
	collision_mask = 0
	if seam == null:
		_visual.mesh = Ore.sample(resource, 1 + id.hash() % 3)
		_collider.shape = SphereShape3D.new()
	_visual.visibility_range_end = 52.0
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	add_child(_collider)


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	var record: Dictionary = _state.get(key, {})
	if record.has("due") and record.due <= _clock.call():
		_state.erase(key)
		record = {}
	var total: int = HITS.get(mineral, 1)
	remaining = record.get("left", total)
	visible = remaining > 0
	collision_layer = 3 if visible else 0
	set_physics_process(not visible)
	if not visible:
		return
	var fraction := float(remaining) / total
	if seam != null:
		_visual.mesh = seam.mesh(fraction)
		_collider.shape = _visual.mesh.create_trimesh_shape()
	else:
		var size := 0.60 + 0.40 * fraction
		_visual.scale = Vector3.ONE * size
		(_collider.shape as SphereShape3D).radius = size * 0.69


func _physics_process(_delta: float) -> void:
	if not _state.has(key) or _clock.call() >= _state[key].due:
		_refresh()


func get_interaction_prompt() -> String:
	var requirement := "Use a picareta"
	if REQUIRED.has(mineral):
		var metal := "cobre" if mineral == "iron" else "ferro"
		requirement = "Requer equipamento avançado · picareta de %s ou melhor" % metal
	return "%s · %s" % [Catalog.ITEMS[mineral].name, requirement]


func get_tool_prompt() -> String:
	return "[Clique Esq.] Minerar " + Catalog.ITEMS[mineral].name.to_lower()


func can_take_tool_hit(tool: String) -> bool:
	return remaining > 0 and Catalog.kind(tool) == "pickaxe" and HITS.has(mineral) and Catalog.grade(tool) >= REQUIRED.get(mineral, 0)


func take_tool_hit(tool: String, player: Node3D, impact: Vector3) -> void:
	if not can_take_tool_hit(tool):
		return
	Debris.scatter(get_parent(), Ore.sample(mineral), impact, 4, 0.11, _yield_seed + remaining)
	var strength := Catalog.power(tool)
	if remaining > strength:
		_state[key] = {"left": remaining - strength}
	else:
		_state[key] = {"left": 0, "due": _clock.call() + RENEW_SECONDS}
		var amount: int = {"stone": 3, "coal": 5}.get(mineral, 2) + _yield_seed % 2
		player.receive_resources({mineral: amount}, "+%d %s" % [amount, Catalog.ITEMS[mineral].name.to_lower()])
	_refresh()


func punch_penalty() -> int:
	return 4
