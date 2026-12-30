#include "flight.h"

#include <godot_cpp/variant/utility_functions.hpp>

#include <algorithm>
#include <cmath>

using namespace godot;

namespace quadrillions {

namespace {

struct Numbers {
	double gravity = 0.0, bounce = 0.0, skid = 0.0, off_wall = 0.0, least_bounce = 0.0;
	double friction = 0.0, lies = 0.0, gets_up = 0.0, dead_sinks = 0.0, sink_speed = 0.0;
	double body_bounce = 0.0;
} n;

// Not a plain variable, because it may not outlive Godot.
Callable *asks = nullptr;

// How fast a body turns to the side that it comes to rest on, in radians per second.
constexpr double SETTLES = 10.0;

double toward(double from, double to, double step) {
	return std::abs(to - from) <= step ? to : from + (to > from ? step : -step);
}

double signed_as(float value) {
	return value > 0.0f ? 1.0 : -1.0;
}

int cell(double at) {
	return int(std::floor(at));
}

} // namespace

void FlightCore::_bind_methods() {
	BIND_FIELD(FlightCore, VECTOR3, velocity)
	BIND_FIELD(FlightCore, FLOAT, height)
	BIND_FIELD(FlightCore, VECTOR3, way)
	BIND_FIELD(FlightCore, FLOAT, tilt)
	BIND_FIELD(FlightCore, FLOAT, _margin)
	BIND_FIELD(FlightCore, BOOL, _is_native)
	BIND_FIELD(FlightCore, BOOL, _keeps_line)
	BIND_FIELD(FlightCore, FLOAT, _spin)
	BIND_FIELD(FlightCore, FLOAT, _rest)
	BIND_FIELD(FlightCore, BOOL, _is_down)
	BIND_FIELD(FlightCore, FLOAT, _time)
	BIND_FIELD(FlightCore, FLOAT, _lies)
	BIND_FIELD(FlightCore, FLOAT, dead_lies)
	BIND_FIELD(FlightCore, FLOAT, _tips_from)
	ClassDB::bind_method(D_METHOD("is_flying"), &FlightCore::is_flying);
	ClassDB::bind_method(D_METHOD("is_moving"), &FlightCore::is_moving);
	ClassDB::bind_method(D_METHOD("is_going_on"), &FlightCore::is_going_on);
	ClassDB::bind_method(D_METHOD("is_body_there"), &FlightCore::is_body_there);
	ClassDB::bind_method(D_METHOD("move", "from", "delta"), &FlightCore::move);
	ClassDB::bind_method(D_METHOD("move_dead", "from", "delta"), &FlightCore::move_dead);
	ClassDB::bind_static_method("FlightCore", D_METHOD("set_up", "numbers", "is_open"), &FlightCore::set_up);
}

void FlightCore::set_up(const Dictionary &numbers, const Callable &is_open) {
	n.gravity = numbers["gravity"];
	n.bounce = numbers["bounce"];
	n.skid = numbers["skid"];
	n.off_wall = numbers["off_wall"];
	n.least_bounce = numbers["least_bounce"];
	n.friction = numbers["friction"];
	n.lies = numbers["lies"];
	n.gets_up = numbers["gets_up"];
	n.dead_sinks = numbers["dead_sinks"];
	n.sink_speed = numbers["sink_speed"];
	n.body_bounce = numbers["body_bounce"];
	forget();
	asks = memnew(Callable(is_open));
}

void FlightCore::forget() {
	if (asks != nullptr) {
		memdelete(asks);
		asks = nullptr;
	}
}

bool FlightCore::is_going_on() const {
	return !_is_down || _time < _lies + (_rest > 0.0 ? n.gets_up : 0.0);
}

bool FlightCore::is_body_there() const {
	return !_is_down || _time < dead_lies + n.dead_sinks;
}

Vector3 FlightCore::move(Vector3 from, double delta) {
	if (_is_down && velocity == Vector3()) {
		_time += delta;
		if (_time > _lies) {
			tilt = _rest * std::max(1.0 - (_time - _lies) / n.gets_up, 0.0);
		}
		return from;
	}
	if (_is_down) {
		tilt = toward(tilt, _rest, SETTLES * delta);
		velocity = moved_toward(velocity, Vector3(), n.friction * delta);
	} else {
		velocity.y = float(velocity.y - n.gravity * delta);
		height += velocity.y * delta;
		tilt += _spin * delta;
		if (height <= 0.0) {
			hit_ground();
		}
	}
	return slide(from, delta);
}

Vector3 FlightCore::move_dead(const Vector3 &from, double delta) {
	if (_tips_from > 0.0) {
		return tip_over(from, delta);
	}
	if (is_moving()) {
		return move(from, delta);
	}
	_time += delta;
	tilt = toward(tilt, _rest, SETTLES * delta);
	if (_time > dead_lies) {
		height -= n.sink_speed * delta;
	}
	return from;
}

// Like a pole that falls: slowly at first. The body turns around its middle when it is drawn, so
// that moves ahead, and the feet stay where they are.
Vector3 FlightCore::tip_over(const Vector3 &from, double delta) {
	_spin += n.gravity / (_tips_from * 2.0) * std::sin(tilt) * delta;
	tilt += _spin * delta;
	if (tilt >= _rest) {
		tilt = _rest;
		_spin *= -n.body_bounce;
		if (_spin > -0.8) {
			_tips_from = 0.0;
			_is_down = true;
			_time = 0.0;
			velocity = Vector3();
			return from;
		}
	}
	velocity = moved_toward(velocity, Vector3(), n.friction * 0.4 * delta);
	const Vector3 knocked = velocity;
	velocity += way * float(std::cos(tilt)) * float(_spin) * float(_tips_from);
	const Vector3 result = slide(from, delta);
	velocity = knocked;
	return result;
}

void FlightCore::hit_ground() {
	height = 0.0;
	const double fall = -velocity.y;
	velocity *= float(n.skid);
	velocity.y = 0.0f;
	if (fall >= n.least_bounce) {
		velocity.y = float(fall * n.bounce);
		_spin *= n.skid;
		return;
	}
	_is_down = true;
	_time = 0.0;
	_lies = n.lies * UtilityFunctions::randf_range(0.5, 1.5);
	if (_spin > 0.0) {
		// On its back or its front, whichever is next.
		tilt = Math::fposmod(tilt, Math_TAU);
		_rest = tilt < Math_PI ? Math_PI * 0.5 : Math_PI * 1.5;
	} else {
		_lies = 0.0;
	}
}

// Each direction on its own, as in FlowCore::step. There is only something to look at when its
// edge or its middle gets to another cell.
Vector3 FlightCore::slide(Vector3 from, double delta) {
	if (velocity.x != 0.0f) {
		const double x = from.x + velocity.x * delta, edge = signed_as(velocity.x) * _margin;
		const int ahead = cell(x + edge);
		if ((ahead == cell(from.x + edge) && cell(x) == cell(from.x)) || (is_open(ahead, cell(from.z - _margin)) && is_open(ahead, cell(from.z + _margin)))) {
			from.x = float(x);
		} else {
			velocity.x = float(velocity.x * -n.off_wall);
			if (_keeps_line) {
				velocity.z = float(velocity.z * -n.off_wall);
				return from;
			}
		}
	}
	if (velocity.z != 0.0f) {
		const double z = from.z + velocity.z * delta, edge = signed_as(velocity.z) * _margin;
		const int ahead = cell(z + edge);
		if ((ahead == cell(from.z + edge) && cell(z) == cell(from.z)) || (is_open(cell(from.x - _margin), ahead) && is_open(cell(from.x + _margin), ahead))) {
			from.z = float(z);
		} else {
			velocity.z = float(velocity.z * -n.off_wall);
			if (_keeps_line) {
				velocity.x = float(velocity.x * -n.off_wall);
			}
		}
	}
	return from;
}

bool FlightCore::is_open(int x, int y) const {
	return asks != nullptr && bool(asks->call(x, y, _is_native));
}

} // namespace quadrillions
