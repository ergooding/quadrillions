## NativeGroup — resource describing natives that hold a post out in the world, in a Territory.
## Map recipes list them, and MapGenerator picks which live where.
class_name NativeGroup
extends Resource

## Where they can live: closer to the middle of the map, further out, or beside a settlement.
enum Zone { NEAR, FAR, SETTLEMENT }

@export var display_name: String = ""
@export_multiline var description: String = ""
@export var zone: Zone = Zone.NEAR
## Who is there, on a world with a danger of 1. The civilization of the world says what that is.
@export var members: Array[GroupMember] = []
## How far their territory reaches, in cells.
@export var radius: float = 8.0
## They never live closer to the Town Hall than this, in cells to the edge of their territory.
## The map's territory_distance holds for everybody.
@export var home_distance: float = 0.0
## How often they are picked, compared with others of the same zone.
@export var frequency: float = 1.0
