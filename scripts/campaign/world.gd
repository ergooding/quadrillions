## World — one world of the sector in a campaign.
class_name World
extends RefCounted

enum Status { NATIVE, HELD }

var name: String = ""
var type: WorldType = null
## Who the natives are.
var civilization: Civilization = null
## 0 is the outermost, where a campaign starts.
var ring: int = 0
## Its place within the ring.
var place: int = 0
var run_seed: int = 0
var mission: MissionData = null
## Worlds further in that can be reached from it, by their number.
var links: Array[int] = []
var status: Status = Status.NATIVE
## The infrastructure built on it, or null.
var asset: FactionAsset = null
## The mission that puts down the uprising on it, or null if there is none.
var uprising: MissionData = null
## True once it was captured, even if it was lost since.
var was_captured: bool = false


func is_held() -> bool:
	return status == Status.HELD


func is_rising() -> bool:
	return uprising != null


## The mission of the next expedition there.
func next_mission() -> MissionData:
	return uprising if is_rising() else mission


## The faction holds it from now on.
func capture() -> void:
	status = Status.HELD
	was_captured = true
	uprising = null


## It goes back to the natives, with what was built on it.
func lose() -> void:
	status = Status.NATIVE
	asset = null
	uprising = null
