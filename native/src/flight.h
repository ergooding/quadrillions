// FlightCore: how somebody who was thrown moves. scripts/abilities/flight.gd wraps it and says what
// everything is for. It holds all numbers that can be tuned.
#pragma once

#include "field.h"

#include <godot_cpp/variant/callable.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace quadrillions {

class FlightCore : public godot::RefCounted {
	GDCLASS(FlightCore, godot::RefCounted)

public:
	FIELD(Vector3, velocity, Vector3())
	FIELD(double, height, 0.0)
	FIELD(Vector3, way, Vector3())
	FIELD(double, tilt, 0.0)
	FIELD(double, _margin, 0.25)
	FIELD(bool, _is_native, false)
	FIELD(bool, _keeps_line, false)
	FIELD(double, _spin, 0.0)
	FIELD(double, _rest, 0.0)
	FIELD(bool, _is_down, false)
	FIELD(double, _time, 0.0)
	FIELD(double, _lies, 0.0)
	FIELD(double, dead_lies, 0.0)
	FIELD(double, _tips_from, 0.0)

	bool is_flying() const { return !_is_down; }
	bool is_moving() const { return !_is_down || velocity != Vector3(); }
	bool is_going_on() const;
	bool is_body_there() const;
	Vector3 move(Vector3 from, double delta);
	Vector3 move_dead(const Vector3 &from, double delta);

	// is_open says whether one can be on a cell: is_open(x, y, is_native). It is only asked when
	// somebody gets to another cell.
	static void set_up(const godot::Dictionary &numbers, const godot::Callable &is_open);
	static void forget();

protected:
	static void _bind_methods();

private:
	Vector3 tip_over(const Vector3 &from, double delta);
	void hit_ground();
	Vector3 slide(Vector3 from, double delta);
	bool is_open(int x, int y) const;
};

} // namespace quadrillions
