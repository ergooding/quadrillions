## TechTree — resource with every technology of a run, in button order within each branch.
class_name TechTree
extends Resource

@export var techs: Array[TechData] = []

## True if every branch has a page of its own. False for a few technologies that a building
## offers directly.
@export var has_pages: bool = true


func in_branch(branch: TechData.Branch) -> Array[TechData]:
	return techs.filter(func(tech: TechData) -> bool: return tech.branch == branch)
