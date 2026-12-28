## Deposit — cells with the same resource that lie close together, such as one forest or one
## outcrop. MapData keeps what is left in each cell, and this the sum of it. MapGenerator finds
## them once a map is done.
class_name Deposit
extends RefCounted

## Cells this far apart still belong to the same one.
const GAP: int = 2

const SAVED: Array[StringName] = [&"resource", &"cells", &"amount", &"full", &"middle"]

var resource: String = ""
var cells: Array[Vector2i] = []
## What is left in all of its cells, and what there was at the start.
var amount: int = 0
var full: int = 0
## The cell nearest to its middle, for its label.
var middle: Vector2i = Vector2i.ZERO
