## FlowBody — something that is carried along by a FlowField.
class_name FlowBody
extends RefCounted

## World-space position (XZ movement; Y stays 0, see Terrain).
var position: Vector3 = Vector3.ZERO

## What it is moving at now, in units/second. It takes time to turn, which makes
## bodies swing wide around corners.
var velocity: Vector3 = Vector3.ZERO

## Which part of the stream it keeps to, from 0 to 1. Bodies in different lanes swing
## from side to side at different times, which spreads them out.
var lane: float = 0.0

## How willing it is to go around a crowd, from 0 to 1. The lowest ones go first; see
## FlowField.detour_share.
var spill: float = 1.0

## Seconds for which it goes straight on because it ran into something.
var steady: float = 0.0

## How far it has gone straight on, and which way that is. See ChargeAbility.
var run: float = 0.0
var heading: Vector2 = Vector2.ZERO

## How fast it moves on plain ground, in units/second.
var speed: float = 3.0
