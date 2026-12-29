extends RefCounted

const Catalog := preload("res://scripts/items/item_catalog.gd")
const FruitModels := preload("res://scripts/items/fruit_models.gd")
# One fruit from the centre of the Blender bunch in stores.glb.
const BANANA := preload("res://assets/models/raft/banana_single.res")
const BITE := 0.48
const DURATION := 0.92

var item := ""
var elapsed := 0.0


static func edible(id: String) -> bool:
	return Catalog.FRUITS.has(id) or Catalog.SEAFOOD.has(id)


func start(id: String) -> void:
	item = id
	elapsed = 0.0


# Return the item just once, even if a slow frame crosses both keyframes.
func advance(delta: float) -> String:
	if item.is_empty():
		return ""
	var before := elapsed
	elapsed += delta
	var consumed := item if before < BITE and elapsed >= BITE else ""
	if elapsed >= DURATION:
		start("")
	return consumed


func bitten() -> bool:
	return not item.is_empty() and elapsed >= BITE


func lift() -> float:
	return smoothstep(0.035, BITE - 0.05, elapsed) * (1.0 - smoothstep(0.56, DURATION, elapsed))


static func fit_fruit(model: MeshInstance3D, id: String) -> void:
	# The skin wraps toward local -Y. Keep the object in the palm's frame as
	# the wrist rolls, including during the transition from a swimming stroke.
	model.mesh = BANANA if id == "banana" else FruitModels.model(id)
	match id:
		"banana":
			model.material_override = FruitModels.model(id).surface_get_material(0)
			model.basis = (Basis(Vector3.BACK, deg_to_rad(-63)) * Basis(Vector3.UP, deg_to_rad(150))).scaled(Vector3.ONE * 0.52)
			model.position = Vector3(0, -0.037, -0.066) - model.basis * Vector3(0, 0.082, 0)
		"coconut":
			model.position = Vector3(-0.001, -0.064, -0.068)
			model.rotation_degrees = Vector3(28, 23, 168)
			model.scale = Vector3.ONE * 0.32
		"apple":
			model.position = Vector3(0.002, -0.055, -0.068)
			model.rotation_degrees = Vector3(-7, -10, 160)
			model.scale = Vector3.ONE * 0.36


static func curl(id: String) -> float:
	match id:
		"shark_meat", "cooked_shark_meat": return -9.0
		"coconut": return -23.0
		"banana": return -42.0
		"apple": return -30.0
	return -31.0
