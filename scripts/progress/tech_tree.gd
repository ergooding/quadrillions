## TechTree — resource with every technology of a run, in button order within each branch.
class_name TechTree
extends Resource

@export var techs: Array[TechData] = []


func in_branch(branch: TechData.Branch) -> Array[TechData]:
	return techs.filter(func(tech: TechData) -> bool: return tech.branch == branch)
