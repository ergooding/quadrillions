## TechTree — resource with everything that one kind of building can research, in button order
## within each branch.
class_name TechTree
extends Resource

@export var techs: Array[TechData] = []


## The branches it has something of. With more than one, each gets a page of its own.
func branches() -> Array[TechData.Branch]:
	var result: Array[TechData.Branch] = []
	for tech: TechData in techs:
		if tech.branch not in result:
			result.append(tech.branch)
	return result


func in_branch(branch: TechData.Branch) -> Array[TechData]:
	return techs.filter(func(tech: TechData) -> bool: return tech.branch == branch)
