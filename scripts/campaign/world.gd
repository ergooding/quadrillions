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


func is_held() -> bool:
	return status == Status.HELD
