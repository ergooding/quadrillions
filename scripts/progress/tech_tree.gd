## TechTree — resource with everything that one kind of building can research, in button order
## within each branch.
class_name TechTree
extends Resource

@export var techs: Array[TechData] = []


## More than this many don't fit beside what else a building can do.
const MOST_WITHOUT_PAGE: int = 5


## True if each branch gets a page of its own.
func has_pages() -> bool:
	return branches().size() > 1 or techs.size() > MOST_WITHOUT_PAGE


## The branches it has something of.
func branches() -> Array[TechData.Branch]:
	var result: Array[TechData.Branch] = []
	for tech: TechData in techs:
		if tech.branch not in result:
			result.append(tech.branch)
	return result


func in_branch(branch: TechData.Branch) -> Array[TechData]:
	return techs.filter(func(tech: TechData) -> bool: return tech.branch == branch)
