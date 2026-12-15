extends Node3D

const Art := preload("res://scripts/items/nautical_art.gd")


func _ready() -> void:
	for piece: StringName in [&"CarvedWoodHandle", &"KnappedStoneHead", &"FiberWrap1"]:
		Art.attach(self, piece).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
