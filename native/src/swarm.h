// The swarm: what the scripts would have to do for every native in every tick, done for all of them
// in one call. Whoever has something special to do is handed back to HordeManager.
//
// WeaponCore, SwarmBody and FlightCore are the numbers of one weapon, native and flight. Weapon,
// HordeUnit and Flight in GDScript extend them, so both sides use the same ones without copying.
#pragma once

#include "field.h"
#include "flight.h"

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/rect2.hpp>

#include <algorithm>
#include <vector>

namespace quadrillions {

// What weapon.gd says about them.
class WeaponCore : public godot::RefCounted {
	GDCLASS(WeaponCore, godot::RefCounted)
public:
	FIELD(double, cooldown, 0.0)
	FIELD(double, winding, 0.0)
	FIELD(double, haste, 1.0)
	FIELD(double, interval, 1.0)
	FIELD(double, wind_up, 0.0)
	FIELD(bool, has_landed, false)
	void tick(double delta) {
		cooldown = std::max(cooldown - delta * haste, 0.0);
		has_landed = winding > 0.0 && winding <= delta;
		winding = std::max(winding - delta, 0.0);
	}
	bool is_ready() const { return cooldown <= 0.0; }
protected:
	static void _bind_methods();
};

// One native. See horde_unit.gd and flow_body.gd.
class SwarmBody : public godot::RefCounted {
	GDCLASS(SwarmBody, godot::RefCounted)
public:
	FIELD(Vector3, position, Vector3())
	FIELD(Vector3, velocity, Vector3())
	FIELD(double, lane, 0.0)
	FIELD(double, spill, 1.0)
	FIELD(double, steady, 0.0)
	FIELD(double, run, 0.0)
	FIELD(Vector2, heading, Vector2())
	FIELD(double, speed, 3.0)
	FIELD(double, hp, 10.0)
	FIELD(int, state, 0)
	FIELD(double, braced, 0.0)
	FIELD(Vector3, lateral_offset, Vector3())
	FIELD(Vector3, preferred_offset, Vector3())
	FIELD(double, waited, 0.0)
	FIELD(double, stray_wait, 0.0)
	FIELD(double, floor_height, 0.0)
	FIELD(double, walked, 0.0)
	FIELD(double, size, 1.0)
	FIELD(Vector3, facing, Vector3(0, 0, 1))
	FIELD(int, pose, 0)
	FIELD(bool, is_seen, true)
	FIELD(bool, is_affected, false)
	// What it is, from its EnemyData. kind is the number of its type.
	FIELD(int, kind, -1)
	FIELD(double, radius, 0.3)
	FIELD(double, stride, 1.0)
	FIELD(double, most_hp, 1.0)
	// Whether HordeUnit.goes_for, unit_target and territory are set.
	FIELD(bool, is_after, false)
	FIELD(bool, is_at_unit, false)
	FIELD(bool, is_at_home, false)
	// Parts that its type has.
	FIELD(bool, is_mender, false)
	FIELD(bool, is_shooter, false)
	FIELD(bool, is_house, false)
	FIELD(bool, is_shielder, false)
	FIELD(bool, is_splat, false)
	godot::Ref<WeaponCore> arm;
	void set_arm(const godot::Ref<WeaponCore> &value) { arm = value; }
	godot::Ref<WeaponCore> get_arm() const { return arm; }
	// Set while it is thrown, or falls dead.
	godot::Ref<FlightCore> flying;
	void set_flying(const godot::Ref<FlightCore> &value) { flying = value; }
	godot::Ref<FlightCore> get_flying() const { return flying; }
	bool is_thrown() const { return flying.is_valid(); }
	Vector3 drawn() const { return Vector3(position.x + lateral_offset.x, 0.0f, position.z + lateral_offset.z); }
protected:
	static void _bind_methods();
};

class Swarm : public godot::RefCounted {
	GDCLASS(Swarm, godot::RefCounted)

public:
	// HordeUnit.State.
	enum State { MOVING, ATTACKING, DEAD };

	void set_numbers(int size, const godot::Dictionary &numbers);
	void set_ground(const godot::PackedFloat32Array &heights);
	void set_cliffs(const godot::PackedByteArray &cells);
	void set_look(int kind, const godot::Dictionary &look);

	void take(const godot::Array &units);
	void add(const godot::Ref<SwarmBody> &body);
	godot::PackedInt32Array drop_dead();
	godot::Array step(
			double delta, int frame, int turns, const godot::PackedByteArray &has_field,
			bool can_draw, const godot::PackedFloat32Array &heights);
	void add_mover(const godot::Ref<SwarmBody> &body);
	godot::Array fly_dead(const godot::Array &dead, double delta, const godot::PackedFloat32Array &heights);
	void at_home(godot::Array into) const;
	void after_units(godot::Array into) const;

	void sort(const godot::Array &others);
	void around(godot::Array into, const Vector3 &at, double distance) const;
	void within(godot::Array into, const Vector3 &at, double radius) const;
	void closest(godot::Array into, const Vector3 &at, double radius, int most) const;
	void houses(godot::Array into, const Vector3 &at, double distance) const;
	void shielders(godot::Array into, const Vector3 &at, double distance) const;
	godot::Ref<SwarmBody> best_target(
			const Vector3 &from, double height, const godot::Dictionary &attack, int aim,
			const Vector3 &goal) const;

	void look(
			const godot::Array &dead, const godot::Rect2 &area, const godot::PackedByteArray &sight,
			double clock, double kicking);
	godot::PackedInt32Array counts(int kind) const;
	godot::Array buffers(int kind, const godot::PackedInt32Array &rooms) const;
	godot::PackedFloat32Array spots(int kind, double width, double per_cell, int room) const;

	// Those of a type whose turn it is to move, for FlowCore.
	std::vector<std::vector<SwarmBody *>> movers;

protected:
	static void _bind_methods();

private:
	// The poses of one type: where each motion starts and how many it has. See PoseModel.
	struct Look {
		int idle = 0, idles = 1, walk = 0, walks = 1, attack = 0, attacks = 0;
		bool fills = false;
		double back = 0.0, swing = 0.0, scale = 1.0, middle = 0.0, height = 1.0, radius = 0.0;
		std::vector<int> count;
	};

	int size = 0, squares = 0, square = 4, every = 8;
	double beside = 2.0, cliff_rise = 1.5, spread_speed = 2.0, standing = 0.15;
	double idle_time = 4.5, at_rest = 0.35, longest_swing = 0.6;
	godot::PackedFloat32Array ground;
	godot::PackedByteArray cliffs;
	std::vector<Look> looks;

	std::vector<godot::Ref<SwarmBody>> bodies;
	// The same and native buildings, by the square they are in.
	std::vector<godot::Ref<SwarmBody>> sorted;
	std::vector<int> square_start;
	// Who is in the picture, by type.
	std::vector<std::vector<godot::Ref<SwarmBody>>> shown;

	bool is_cliff_between(const Vector3 &from, const Vector3 &to) const;
	template <class F>
	void near(const Vector3 &at, double distance, F each) const;
	void follow_flight(SwarmBody &body, double delta, const float *heights) const;
	int pose_of(const SwarmBody &body, const Look &look, double clock, double kicking) const;
	void show(const godot::Ref<SwarmBody> &body, const godot::Rect2 &area, const uint8_t *sight, double clock, double kicking);
	static void write_flying(const SwarmBody &body, const Look &look, float *out);
};

} // namespace quadrillions
