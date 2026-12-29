## WaveCheck — so many waves have set out, and none of them is a threat any more: nobody is left,
## or after a while only some who have stayed behind far from the Town Hall.
class_name WaveCheck
extends TutorialCheck

@export var waves: int = 1
## Seconds after the wave has set out from which on only natives within so many cells of the Town
## Hall count.
@export var patience: float = 90.0
@export var threat_distance: float = 50.0


func is_done(tutorial: Tutorial) -> bool:
	var spawner := tutorial.horde_manager.get_wave_spawner()
	if spawner.is_done():
		return true   # nobody is left who could come
	if spawner.current_wave_index() < waves:
		return false
	if tutorial.horde_manager.raider_count() == 0:
		return true
	var has_waited := (
		spawner.current_wave_index() > waves
		or spawner.time_to_next_wave() < spawner.current_wave().delay_before - patience)
	if not has_waited or spawner.is_spawning():
		return false
	var home := Vector3(tutorial.map.home.x, 0.0, tutorial.map.home.y)
	return not tutorial.horde_manager.units.any(func(unit: HordeUnit) -> bool:
		return unit.territory == null and unit.position.distance_to(home) < threat_distance)
