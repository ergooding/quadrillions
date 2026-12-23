## FlowBody — something that is carried along by a FlowField.
class_name FlowBody
extends RefCounted

## World-space position (XZ movement; Y stays at ground level).
var position: Vector3 = Vector3.ZERO

## What it is moving at now, in units/second. It takes time to turn, which makes
## bodies swing wide around corners.
var velocity: Vector3 = Vector3.ZERO

## How fast it moves on plain ground, in units/second.
var speed: float = 3.0
