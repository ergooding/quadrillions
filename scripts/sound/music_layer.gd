## MusicLayer — one part of a MusicPiece, such as its drums. All layers of a piece are as long as
## each other and run at the same time, and what is going on decides which are heard.
class_name MusicLayer
extends Resource

@export var sound: AudioStreamOggVorbis = null
## How much of it is heard in each mood, from 0 to 1. See BattleMusic.Mood.
@export_range(0.0, 1.0) var calm: float = 0.0
@export_range(0.0, 1.0) var watchful: float = 0.0
@export_range(0.0, 1.0) var battle: float = 0.0


func share_in(mood: BattleMusic.Mood) -> float:
	return [calm, watchful, battle][mood]
