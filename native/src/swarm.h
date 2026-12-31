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
	// What hits have done to it, see HitEffect: seconds left of each, and how strong it is.
	FIELD(bool, is_affected, false)
	FIELD(double, slowed_for, 0.0)
	FIELD(double, slowed_by, 0.0)
	FIELD(double, marked_for, 0.0)
	FIELD(double, marked_by, 0.0)
	FIELD(double, stunned_for, 0.0)
	FIELD(double, afraid_for, 0.0)
	FIELD(double, steady_for, 0.0)
	// Poison: the damage that is still to come, and how much of it per second. The other is steady,
	// for as long as it lasts. poison_dealt is what both did since the scripts last took note.
	FIELD(double, poison_left, 0.0)
	FIELD(double, poison_rate, 0.0)
	FIELD(double, stung_for, 0.0)
	FIELD(double, stung_by, 0.0)
	FIELD(double, poison_dealt, 0.0)
	bool is_poisoned() const { return poison_left > 0.0 || stung_for > 0.0; }
	double pace() const { return stunned_for > 0.0 ? 0.0 : slowed_for > 0.0 ? 1.0 - slowed_by : 1.0; }
	void recover(double delta);
	void slow(double by, double seconds);
	// Room where it stands, see Swarm::settle. crowds is the share of a cell that it fills.
	FIELD(double, crowds, 1.0)
	FIELD(double, reach, 1.0)
	FIELD(Vector3, foe_at, Vector3())
	FIELD(int, foe_cell, -1)
	FIELD(bool, has_no_room, false)
	FIELD(bool, is_moving_up, false)
	FIELD(bool, is_in_line, false)
	// For the large ones, 0 for the rest: how far before its middle its body ends, and its blows land.
	// backed is how far behind where it stands it is shown, so that they end at what is ahead of it.
	FIELD(double, front, 0.0)
	FIELD(double, arm_length, 0.0)
	FIELD(double, backed, 0.0)
	Vector3 place;
	int stood = 0;
	double in_line_for = 0.0, impatient_for = 0.0;
	bool has_to_wait() const { return has_no_room || is_moving_up; }
	void leave_place() {
		has_no_room = is_moving_up = is_in_line = false;
		stood = 0;
		in_line_for = 0.0;
	}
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
	// Whether poison works on it, and whether it feels less of the cold.
	FIELD(bool, is_living, false)
	FIELD(bool, is_heavy, false)
	godot::Ref<WeaponCore> arm;
	void set_arm(const godot::Ref<WeaponCore> &value) { arm = value; }
	godot::Ref<WeaponCore> get_arm() const { return arm; }
	// Set while it is thrown, or falls dead.
	godot::Ref<FlightCore> flying;
	void set_flying(const godot::Ref<FlightCore> &value) { flying = value; }
	godot::Ref<FlightCore> get_flying() const { return flying; }
	bool is_thrown() const { return flying.is_valid(); }
	Vector3 drawn() const { return Vector3(position.x + lateral_offset.x, 0.0f, position.z + lateral_offset.z); }
	Vector3 shown() const { return drawn() - facing * float(backed); }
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
	godot::Array touch(
			int turn, int turns, double delta, const godot::PackedByteArray &cells,
			const godot::Array &effects);
	void add_mover(const godot::Ref<SwarmBody> &body);
	godot::Array fly_dead(const godot::Array &dead, double delta, const godot::PackedFloat32Array &heights);
	godot::Array settle(
			const godot::PackedByteArray &closed_ground, const godot::PackedInt32Array &building_cells,
			const godot::PackedInt32Array &building_ids, const godot::PackedInt32Array &stands,
			const godot::PackedVector3Array &units_at, const godot::PackedFloat32Array &units_crowd);
	// True if those who wait for room to attack a building fill a cell.
	bool is_jammed(int cell) const { return cell < int(jams.size()) && jams[cell] != 0; }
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
	// Seconds that somebody waits in line, and then goes on whoever is there.
	double line_patience = 8.0, line_break = 2.0;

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

	// Per cell: how full it is, whether nobody can stand there, the building on it, and see is_jammed.
	int rings = 6;
	std::vector<float> filled;
	std::vector<uint8_t> shut, jams;
	std::vector<int> owner, seen;
	int search = 0, settled = 0;

	std::vector<godot::Ref<SwarmBody>> bodies;
	// The same and native buildings, by the square they are in.
	std::vector<godot::Ref<SwarmBody>> sorted;
	std::vector<int> square_start;
	// Who is in the picture, by type.
	std::vector<std::vector<godot::Ref<SwarmBody>>> shown;

	bool is_cliff_between(const Vector3 &from, const Vector3 &to) const;
	template <class F>
	void near(const Vector3 &at, double distance, F each) const;
	int cell_of(const Vector3 &at) const;
	bool is_open_line(const Vector3 &from, const Vector3 &to) const;
	bool can_hit_from(const SwarmBody &body, int cell, Vector3 &at, int &foe) const;
	void find_room(SwarmBody &body, godot::Array &others);
	void move_up(SwarmBody &body, double delta, const float *heights) const;
	void stand_off(SwarmBody &body, double delta, const float *heights) const;
	void follow_flight(SwarmBody &body, double delta, const float *heights) const;
	int pose_of(const SwarmBody &body, const Look &look, double clock, double kicking) const;
	void show(const godot::Ref<SwarmBody> &body, const godot::Rect2 &area, const uint8_t *sight, double clock, double kicking);
	static void write_flying(const SwarmBody &body, const Look &look, float *out);
};

} // namespace quadrillions
