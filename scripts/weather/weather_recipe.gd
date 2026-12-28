## WeatherRecipe — what kind of weather a run has. WeatherMaps makes it from this, the
## map and the run's seed.
class_name WeatherRecipe
extends Resource

@export_group("Wind")
## Speed of the wind over open ground, in cells per second, when calm and at its strongest.
@export var calm_wind: float = 1.0
@export var strong_wind: float = 5.0
## Seconds the wind takes to turn to a clearly different direction or strength.
@export var wind_change_time: float = 420.0
## How much the wind turns aside for hills, and how much faster it is on top of them
## than on low ground, from 0 to 1.
@export var hill_shelter: float = 0.8
@export var ridge_wind: float = 0.6
## How much stronger it blows in heavy rain, as a share.
@export var storm_wind: float = 0.7

@export_group("Clouds")
## Rough size of the areas of clouds that drift in, in cells.
@export var front_size: float = 120.0
## How cloudy it is on average, from 0 to 1, and how far clear and stormy spells go
## from that.
@export var cloudiness: float = 0.38
@export var spell_strength: float = 0.3
## Seconds a spell of clear or stormy weather lasts, roughly.
@export var spell_time: float = 240.0
## Seconds clouds take to go back to what drifts in, after hills and lakes changed them.
@export var recovery_time: float = 30.0
## Clouds that form where wind blows uphill, and dissolve where it blows downhill.
@export var uphill_clouds: float = 0.03
@export var downhill_drying: float = 0.06
## Clouds that form over lakes each second.
@export var lake_clouds: float = 0.005

## How high above the lowest ground the clouds hang, and how thick the thickest are, in
## cells. Only the view from far above shows them.
@export var cloud_height: float = 45.0
@export var cloud_thickness: float = 8.0

@export_group("Rain")
## Clouds thicker than this rain, from 0 to 1.
@export var rain_threshold: float = 0.55
## Seconds rain takes to start and to stop.
@export var rain_delay: float = 6.0
## How quickly rain uses up the clouds it falls from.
@export var rain_drain: float = 0.03
