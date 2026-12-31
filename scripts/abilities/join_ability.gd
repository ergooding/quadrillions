## JoinAbility — a building that touches a wall becomes a part of it: it is as tough as one, and
## natives leave it for last like one. It also counts if it touches a tower that touches a wall. For
## buildings: Masonry says which ones are joined, for BuildGrid and FlowLayout.
class_name JoinAbility
extends Ability


## Whether a type of building can join a wall: this or null.
static func of(data: EntityData) -> JoinAbility:
	return data.find_ability(JoinAbility) as JoinAbility
