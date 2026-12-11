extends RefCounted

const TARGET_MASK := 11
const SPEAR_THROW_DAMAGE := 31.0
const MELEE := {
	"dagger": Vector2(1.90, 40.0),
	"spear": Vector2(3.75, 24.0),
}


static func cast(world: World3D, start: Vector3, finish: Vector3, exclude: RID) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(start, finish, TARGET_MASK, [exclude])
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	return world.direct_space_state.intersect_ray(ray)


static func hit(collider: Node, damage: float, attacker: Node) -> void:
	if not is_instance_valid(collider):
		return
	var target: Node = collider.get_parent() if collider is Area3D else collider
	if is_instance_valid(target) and not target.is_queued_for_deletion() and target.has_method("receive_weapon_hit"):
		target.receive_weapon_hit(damage, attacker)
