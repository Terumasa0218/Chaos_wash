extends Node
class_name DishConfig
## Static-ish helpers for dish variants. Variant = StringName.

const VARIANTS := {
	&"plate":       { "mesh": "res://assets/meshes/dish_plate.glb",    "base_score": 100, "mass": 0.5, "color": Color(1, 1, 1)},
	&"bowl":        { "mesh": "res://assets/meshes/dish_bowl.glb",     "base_score": 120, "mass": 0.4, "color": Color(1, 1, 1)},
	&"mug":         { "mesh": "res://assets/meshes/dish_mug.glb",      "base_score": 150, "mass": 0.35, "color": Color(1, 1, 1)},
	&"natto":       { "mesh": "res://assets/meshes/dish_natto.glb",    "base_score": 250, "mass": 0.4, "color": Color(0.8, 0.7, 0.3), "sticky": true},
	&"hot":         { "mesh": "res://assets/meshes/dish_hot.glb",      "base_score": 220, "mass": 0.45, "color": Color(1.2, 0.5, 0.3), "hot": true},
	&"matryoshka":  { "mesh": "res://assets/meshes/dish_plate.glb",    "base_score": 300, "mass": 0.5, "color": Color(0.9, 0.75, 1.0), "matryoshka": true},
	&"gold":        { "mesh": "res://assets/meshes/dish_gold.glb",     "base_score": 800, "mass": 0.8, "color": Color(1.1, 0.9, 0.2), "golden": true},
	&"cursed":      { "mesh": "res://assets/meshes/dish_cursed.glb",   "base_score": 400, "mass": 0.6, "color": Color(0.4, 0.1, 0.6), "cursed": true},
	&"living":      { "mesh": "res://assets/meshes/dish_plate.glb",    "base_score": 350, "mass": 0.3, "color": Color(0.5, 1.0, 0.6), "living": true},
}


static func variant_ids() -> Array:
	return VARIANTS.keys()


static func config_for(variant: StringName) -> Dictionary:
	if VARIANTS.has(variant):
		return VARIANTS[variant]
	return VARIANTS[&"plate"]


static func is_flag(variant: StringName, flag: String) -> bool:
	var cfg := config_for(variant)
	return bool(cfg.get(flag, false))


static func base_score(variant: StringName) -> int:
	return int(config_for(variant).get("base_score", 100))


static func mesh_path(variant: StringName) -> String:
	return String(config_for(variant).get("mesh", "res://assets/meshes/dish_plate.glb"))


static func tint(variant: StringName) -> Color:
	return Color(config_for(variant).get("color", Color.WHITE))


static func pick_variant_for_phase(phase: int, rng: RandomNumberGenerator) -> StringName:
	var pool: Array = []
	# phase: 1=peaceful 2=chaos 3=hell (GameState.Phase enum shifted; we map in director)
	match phase:
		1:
			pool = [&"plate", &"plate", &"plate", &"bowl", &"bowl", &"mug", &"natto"]
		2:
			pool = [&"plate", &"bowl", &"mug", &"natto", &"hot", &"matryoshka", &"gold"]
		3:
			pool = [&"plate", &"bowl", &"mug", &"natto", &"hot", &"matryoshka", &"gold", &"cursed", &"living"]
		_:
			pool = [&"plate"]
	return pool[rng.randi_range(0, pool.size() - 1)]
