## CommandData — something every building of a kind can be told to do, besides training,
## upgrading and so on. BuildingActions lists them and main.gd carries them out.
class_name CommandData
extends EntityData

enum Kind {
	REPAIR,   ## restore its health, or stop that; see Repairs
	AIM,      ## go for another kind of target; see TowerSystem
	RALLY,    ## wait for a click that says where its units gather
	WALK,     ## wait for a click that says where it walks to
	GOVERN,   ## open the GovernmentWindow
	LOWER,    ## go down into the ground, so that everybody can pass; see Lowering
	RAISE,    ## come up again
	LOWER_JOINED,   ## go down with all that are joined to it
	RAISE_JOINED,   ## come up with all that are joined to it
	CLEAR_ELEMENT,  ## lose its element, which makes room for another; see Improvements
}

@export var kind: Kind = Kind.REPAIR
