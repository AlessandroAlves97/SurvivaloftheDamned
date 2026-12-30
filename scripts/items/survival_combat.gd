extends RefCounted

# Only solid terrain and attack targets. Pickups should not shield a predator.
const TARGET_MASK := 1 | 8
const PUNCH_DAMAGE := 8.0
const TOOL_DAMAGE := {"hammer": 16.0, "axe": 18.0, "pickaxe": 14.0}
const TOOL_RANGE := 2.05
const SPEAR_THROW_DAMAGE := 31.0
const MELEE := {
	"tin_sword": Vector2(2.46, 43.0),
	"iron_sword": Vector2(2.72, 58.0),
	"dagger": Vector2(1.90, 40.0),
	"spear": Vector2(3.75, 24.0),
}


static func cast(world: World3D, start: Vector3, finish: Vector3, exclude: RID) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(start, finish, TARGET_MASK, [exclude])
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	return world.direct_space_state.intersect_ray(ray)


static func hit(collider: Node, damage: float, attacker: Node) -> bool:
	if not is_instance_valid(collider):
		return false
	var target: Node = collider.get_parent() if collider is Area3D else collider
	if is_instance_valid(target) and not target.is_queued_for_deletion() and target.has_method("receive_weapon_hit"):
		target.receive_weapon_hit(damage, attacker)
		return true
	return false
