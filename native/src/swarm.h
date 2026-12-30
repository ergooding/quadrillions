// PROTOTYPE. SwarmBody has what one native does, as plain numbers that C++ can read without asking
// GDScript, and Swarm does for all of them what every one of them needs in every tick.
#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <vector>

namespace quadrillions {
using godot::MAX;
using godot::MIN;
using godot::Vector2;
using godot::Vector3;

#define FIELD(type, name, start) \
	type name = start; \
	void set_##name(type value) { name = value; } \
	type get_##name() const { return name; }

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
		cooldown = MAX(cooldown - delta * haste, 0.0);
		has_landed = winding > 0.0 && winding <= delta;
		winding = MAX(winding - delta, 0.0);
	}
	bool is_ready() const { return cooldown <= 0.0; }
protected:
	static void _bind_methods();
};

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
	// What the script side knows, so that nobody has to ask it.
	FIELD(int, kind, -1)
	FIELD(double, radius, 0.3)
	FIELD(double, stride, 1.0)
	FIELD(double, most_hp, 1.0)
	FIELD(bool, is_thrown, false)
	FIELD(bool, is_after, false)
	FIELD(bool, is_at_unit, false)
	FIELD(bool, is_at_home, false)
	FIELD(bool, is_mender, false)
	FIELD(bool, is_shooter, false)
	FIELD(bool, is_house, false)
	FIELD(bool, is_shielder, false)
	godot::Ref<WeaponCore> arm;
	void set_arm(const godot::Ref<WeaponCore> &value) { arm = value; }
	godot::Ref<WeaponCore> get_arm() const { return arm; }
protected:
	static void _bind_methods();
};

class Swarm : public godot::RefCounted {
	GDCLASS(Swarm, godot::RefCounted)
public:
	static constexpr int SQUARE = 4;
	// Poses of one kind: where each motion starts and how many it has.
	struct Look {
		int idle = 0, idles = 1, walk = 0, walks = 1, attack = 0, attacks = 0;
		bool fills = false;
		double slowness = 1.0, scale = 1.0, middle = 0.0;
		std::vector<int> count, room;
	};
	std::vector<godot::Ref<SwarmBody>> bodies, sorted;
	std::vector<int> square_start;
	std::vector<std::vector<SwarmBody *>> movers;
	std::vector<Look> looks;
	std::vector<std::vector<SwarmBody *>> shown;
	int size = 0, squares = 0;
	bool any_dead = false;
	godot::PackedFloat32Array ground;
	godot::PackedByteArray cliffs;

	void set_size(int cells) { size = cells; squares = (cells + SQUARE - 1) / SQUARE; }
	void set_ground(const godot::PackedFloat32Array &heights) { ground = heights; }
	void set_cliffs(const godot::PackedByteArray &cells) { cliffs = cells; }
	void set_look(int kind, const godot::Dictionary &look);
	void take(const godot::Array &units);
	godot::Array step(double delta, int frame, int turns, int every, const godot::PackedByteArray &has_field, bool can_draw, const godot::PackedFloat32Array &heights);
	void add_mover(const godot::Ref<SwarmBody> &body);
	bool has_dead();
	void thrown(godot::Array into) const;
	void shielders(godot::Array into, const Vector3 &at, double distance) const;
	void at_home(godot::Array into) const;
	void after_units(godot::Array into) const;

	void sort(const godot::Array &others);
	void around(godot::Array into, const Vector3 &at, double distance) const;
	void within(godot::Array into, const Vector3 &at, double radius) const;
	godot::Ref<SwarmBody> best_target(const Vector3 &from, double height, const godot::PackedFloat32Array &reaches, int aim, const Vector3 &goal) const;
	void houses(godot::Array into, const Vector3 &at, double distance) const;

	void look(const godot::Rect2 &area, const godot::PackedByteArray &sight, double clock);
	godot::Array buffers(int kind, const godot::PackedInt32Array &extra, const godot::PackedInt32Array &rooms);
	godot::PackedInt32Array counts(int kind) const;
	godot::PackedFloat32Array spots(int kind, double width, double per_cell, int extra) const;

protected:
	static void _bind_methods();
private:
	double ground_at(double x, double y, const float *h) const;
	bool cliff_between(const Vector3 &from, const Vector3 &to) const;
	template <class F> void near(const Vector3 &at, double distance, F each) const;
};
} // namespace quadrillions
