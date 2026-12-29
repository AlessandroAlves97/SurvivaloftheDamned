extends RefCounted

## Life pool shared by combatants. Restoring a save never fires death rewards.
signal damaged(amount: float, attacker: Node)
signal died(attacker: Node)

var maximum: float
var current: float


func _init(limit: float) -> void:
	maximum = maxf(1.0, limit)
	current = maximum


func restore(value: float) -> void:
	current = clampf(value, 0.0, maximum)


func hit(amount: float, attacker: Node) -> void:
	if current <= 0.0 or amount <= 0.0 or not is_finite(amount):
		return
	var applied := minf(amount, current)
	current -= applied
	if current <= 0.0:
		died.emit(attacker)
	else:
		damaged.emit(applied, attacker)
