## UnitData — resource describing one type of unit the player can train.
## Add a type by creating a .tres in res://resources/unit_data/ and listing it in
## the TrainAbility of a building's data file. No code changes needed.
class_name UnitData
extends EntityData

## Seconds it takes to train.
@export var train_time: float = 10.0

## How many it consists of. They are ordered as one, share max_health, and each of them
## attacks. With more than one it is a squad; see Squad.
@export var members: int = 1

## How much of the supplies it takes up for as long as it lives.
@export var population: int = 1

## It goes after enemies that come this close to its post. One with a BlockAbility only
## does so on its way.
@export var guard_range: float = 8.0

## Radius of its body, and of the capsule it is without a model.
@export var radius: float = 0.35
