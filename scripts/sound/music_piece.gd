## MusicPiece — music that follows the fight: layers that are blended. The files are in
## resources/sound_data/music/, and art/music.py makes what they play. BattleMusic plays it.
class_name MusicPiece
extends Resource

@export var title: String = ""
@export var layers: Array[MusicLayer] = []
