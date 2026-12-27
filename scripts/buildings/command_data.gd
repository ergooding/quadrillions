## CommandData — something every building of a kind can be told to do, besides training,
## upgrading and so on. BuildingActions lists them and main.gd carries them out.
class_name CommandData
extends EntityData

enum Kind {
	REPAIR,   ## restore its health, or stop that; see Repairs
	AIM,      ## go for another kind of target; see TowerSystem
}

@export var kind: Kind = Kind.REPAIR
