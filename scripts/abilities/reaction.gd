## Reaction — what happens when two elements meet on one local: it already suffers from one, and then
## something else is done to it. Doctrines bring them, in Creed.reactions, so that a new pair is a new
## file and no code. HordeManager sees to it.
##
## It asks what a local suffers from, not which Element did it, so whatever else slows or poisons
## counts as well.
class_name Reaction
extends Resource

enum State { BURNING, POISONED, SLOWED }
## STUNNED is by something electric, CAUGHT_FIRE only if it didn't burn yet, and BLASTED is killed by
## an explosion.
enum Trigger { STUNNED, CAUGHT_FIRE, BLASTED }

@export var state: State = State.BURNING
@export var trigger: Trigger = Trigger.STUNNED
## Whether what it suffered from is over with that.
@export var uses_up: bool = true

@export_group("What it does")
## How far from it, in cells. It feels all of this itself, if it is still alive.
@export var radius: float = 1.5
@export var damage: float = 0.0
## Of the damage, as ArmorAbility.Damage. Explosive damage can set off BLASTED.
@export var types: PackedInt32Array = []
@export var effect: HitEffect = null
## Throws locals, and nobody else, and shows as an explosion.
@export var push: Push = null

@export_group("Look")
@export var color: Color = Color.WHITE
## Leaves what a hit with this one does: a cloud, icicles or flakes.
@export var leaves: Element = null
