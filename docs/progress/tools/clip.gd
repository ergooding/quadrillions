## Films one wave against a small base, in any version of the game since the first commit.
## Everything is looked up by name, because old versions lack what later ones have.
## make_clip.sh copies this into a copy of the version and runs it.
extends Node

const SECONDS := 8.0
const FPS := 30.0
const WARM_UP := 1.6

var main: Node
var grid: Node
var hall: Vector3
var side := -1.0    # which way the natives come from: -1 west, 1 east


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	side = float(_env("SIDE", "-1"))
	grid = get_node("/root/BuildGrid")
	var terrain := get_node_or_null("/root/Terrain")
	if terrain != null:
		terrain.next_seed = int(_env("SEED", "77"))
	_choose_natives()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(12)
	var spawner: Node = main._horde_manager.get_wave_spawner()
	if spawner != null:
		spawner.set_process(false)
	for part: String in ["DepositLabels"]:    # these follow the real mouse
		if main.has_node(part):
			main.get_node(part).visible = false
	main._placer.set_process(false)
	hall = grid.get_unique("town_hall").position
	_build()
	_army()
	await _frames(int(WARM_UP * FPS))
	_natives(int(_env("NATIVES", "100")))
	await _film()
	get_tree().quit()


## Later maps belong to one civilization, which has to be known before the map is made.
func _choose_natives() -> void:
	var civ := _civilization()
	if civ == null:
		return
	var scripts := {}
	for known: Dictionary in ProjectSettings.get_global_class_list():
		scripts[known["class"]] = known["path"]
	var setup: Object = load(scripts[&"RunSetup"]).skirmish(int(_env("SEED", "77")))
	setup.civilization = civ
	load(scripts[&"GameRun"]).setup = setup


func _civilization() -> Resource:
	return _data("civilizations", _env("CIV", "kingdoms"))


func _env(key: String, otherwise: String) -> String:
	var value := OS.get_environment(key)
	return otherwise if value == "" else value


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _data(folder: String, id: String) -> Resource:
	var path := "res://resources/%s/%s.tres" % [folder, id]
	return load(path) if ResourceLoader.exists(path) else null


# --- the base ----------------------------------------------------------------

func _build() -> void:
	var economy := get_node("/root/Economy")
	if economy.has_method("add"):
		economy.add({"money": 9000, "stone": 9000, "timber": 9000, "organic": 900, "supplies": 90})
	else:
		economy.add_supply(9000)
	# Two walls with gaps at opposite ends, so that the way through is a bend.
	for z in range(-7, 5):
		_put("wall", -9, z)
	for z in range(-4, 8):
		_put("wall", -5, z)
	for at: Array in [[-7, -5], [-7, 0], [-7, 5], [-3, -3], [-3, 3]]:
		_put("tower", at[0], at[1])
	_put("scatter_tower", -7, -2)
	_put("scatter_tower", -7, 2)
	_put("mortar", -3, 0)
	for b: Array in [["barracks", 5, -4], ["factory", 5, 2], ["laboratory", 1, -7], ["habitat", 1, 5], ["habitat", 4, 6], ["gatherer", 5, 0], ["flesh_vat", -2, 6]]:
		_put(b[0], b[1], b[2])


func _put(id: String, x: int, z: int) -> void:
	var data := _data("building_data", id)
	if data == null:
		return
	var cell := Vector2i(int(hall.x) + (x if side < 0.0 else -x - int(data.footprint.x) + 1), int(hall.z) + z)
	if not grid.can_place(cell, data.footprint, data):
		return
	if main._placer.has_method("put_site"):
		var more: Array = [0] if main._placer.get_method_argument_count("put_site") > 2 else []   # its turn
		grid.finish_site(main._placer.put_site.callv([data, cell] + more))
		return
	main._placer._do_place(data, cell)
	if grid.has_method("sites"):
		for site: Node3D in grid.sites().duplicate():
			grid.finish_site(site)


func _army() -> void:
	var manager: Object = main.get("_unit_manager")
	if manager == null:
		return
	for u: Array in [["mauler", -12.0, -5.0], ["mauler", -12.0, 1.0], ["behemoth", -11.0, 7.0], ["spitter", -3.5, -6.0], ["spitter", -3.5, 6.0]]:
		var data := _data("unit_data", u[0])
		if data == null:
			continue
		var at := hall + Vector3(u[1] * -side, 0.0, u[2])
		if not grid.can_place(Vector2i(int(at.x), int(at.z)), Vector2i.ONE, _data("building_data", "wall")):
			continue
		var unit: Object = manager.spawn(data, at, grid.get_unique("town_hall"), at)
		if unit != null and unit.has_method("put_at"):
			unit.put_at(at)


# --- the natives -------------------------------------------------------------

## Who comes: mostly light troops, with some of each other kind the version has.
func _kinds() -> Array:
	var civ := _civilization()
	if civ != null:
		return [0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 2, 0, 0, 0, 5].map(func(role: int) -> Resource: return civ.who(role))
	var kinds := []
	for id: String in ["skitter", "skitter", "skitter", "zombie", "zombie", "slinger", "skitter", "zombie", "hulk"]:
		var data := _data("enemy_data", id)
		if data != null:
			kinds.append(data)
	return kinds


func _natives(count: int) -> void:
	var manager: Node = main._horde_manager
	var kinds := _kinds()
	var wall := _data("building_data", "wall")
	var made := 0
	for i in count:
		for attempt in 30:
			var at := hall + Vector3(randf_range(15.0, 15.0 + sqrt(count) * 0.9) * side, 0.0, randf_range(-6.0, 6.0))
			if not grid.can_place(Vector2i(int(at.x), int(at.z)), Vector2i.ONE, wall):
				continue
			if kinds.is_empty():
				manager._on_spawn_unit(at)
			elif manager.has_method("spawn"):
				manager.spawn(kinds[i % kinds.size()], at)
			else:
				manager._on_spawn_unit(kinds[i % kinds.size()], at)
			made += 1
			break
	print("CLIP natives ", made)


# --- the camera --------------------------------------------------------------

func _film() -> void:
	var from := Engine.get_process_frames()
	var total := int(SECONDS * FPS)
	for i in total:
		_look(smoothstep(0.0, 1.0, float(i) / total))
		_keep_standing()
		await _frames(1)
	print("CLIP frames ", from, " ", Engine.get_process_frames())
	print("CLIP left ", main._horde_manager.units.size())


## Mend the Town Hall when it is badly hurt, so that no clip ends early in a defeat.
func _keep_standing() -> void:
	var town_hall: Node3D = grid.get_unique("town_hall")
	var health: Variant = grid.get("_health")
	if town_hall == null or not health is Dictionary or not health.has(town_hall):
		return
	var most: float = _data("building_data", "town_hall").max_health
	if health[town_hall] < most * 0.4:
		health[town_hall] = most * 0.7


func _look(t: float) -> void:
	var rig: Node3D = main._camera_rig
	var at := hall + Vector3(lerpf(9.0, 5.0, t) * side, 0.0, 1.0)
	var distance := lerpf(27.0, 23.0, t)
	rig.position = at
	if "_zoom_distance" in rig:    # the very first camera only zooms
		rig._zoom_distance = distance
		return
	rig._target_position = at
	rig._target_distance = distance
	rig._target_yaw = deg_to_rad(18.0 * side)
	rig._target_tilt = -6.0
	if t == 0.0:
		rig._distance = distance
		rig._tilt = -6.0
		rig.rotation.y = rig._target_yaw
