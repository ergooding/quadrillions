## BuildAreaPreview — shows on the ground where the player can build: a line around the area
## while planning, and everything outside it dimmed while placing. Also shows what sites and
## the building being placed are going to add to it. ground.gdshader does the drawing.
class_name BuildAreaPreview
extends Node

const SIZE: int = BuildGrid.GRID_SIZE
## How a cell is stored in the texture. The same steps are in ground.gdshader.
const OUTSIDE: int = 0
const PLANNED: int = 128
const INSIDE: int = 255
## How quickly the ground outside is dimmed, per second.
const FADE_SPEED: float = 6.0

# Injected by main.gd before add_child.
var build_area: BuildArea = null
var placer: BuildingPlacer = null
var ground_material: ShaderMaterial = null

var _texture: ImageTexture = null
var _outdated: bool = true
# The buildings being placed that will add to the area, as [data, center].
var _planned: Array = []
var _dimmed: float = 0.0


func _ready() -> void:
	_texture = ImageTexture.create_from_image(Image.create(SIZE, SIZE, false, Image.FORMAT_R8))
	ground_material.set_shader_parameter("build_area", _texture)
	build_area.changed.connect(_mark_outdated)
	placer.plan_changed.connect(_on_plan_changed)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _mark_outdated())
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _mark_outdated())


func _process(delta: float) -> void:
	_dimmed = move_toward(_dimmed, 1.0 if placer.is_placing() else 0.0, delta * FADE_SPEED)
	ground_material.set_shader_parameter("placing", _dimmed)
	if _outdated:
		_outdated = false
		_draw()


func _mark_outdated() -> void:
	_outdated = true


func _on_plan_changed() -> void:
	var planned: Array = []
	for building: PlannedBuilding in placer.plan:
		# Not where it can't stand, but do show it while there is not enough to pay for it.
		if building.status != PlannedBuilding.Status.BLOCKED and TerritoryAbility.of(building.data) != null:
			planned.append([building.data, building.center()])
	if planned != _planned:
		_planned = planned
		_mark_outdated()


func _draw() -> void:
	var pixels := PackedByteArray()
	pixels.resize(SIZE * SIZE)
	var coming := _planned.duplicate()
	for site: Node3D in BuildGrid.sites():
		coming.append([site.get_meta("building_data"), site.position])
	for building: Array in coming:
		for cell: Vector2i in BuildArea.territory_of(building[0], building[1]):
			pixels[cell.y * SIZE + cell.x] = PLANNED
	var cells := build_area.cells()
	for i: int in range(cells.size()):
		if cells[i] == 1:
			pixels[i] = INSIDE
	_texture.update(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, pixels))
