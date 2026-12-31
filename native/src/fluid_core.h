// FluidCore: everything wet that flies and lies around in a fight. Drops fly, hit walls and land, and
// what lands is a thin layer on the ground that flows downhill, is held back by walls, piles up
// where a lot of it comes together, and dries. scripts/effects/fluids.gd uses it. It is only a look.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <vector>

namespace quadrillions {

class FluidCore : public godot::RefCounted {
	GDCLASS(FluidCore, godot::RefCounted)

public:
	void setup(int size, int detail, const godot::Dictionary &numbers);
	void set_ground(const godot::PackedFloat32Array &corners);
	void set_cells(const godot::PackedByteArray &closed, const godot::PackedByteArray &water);

	void spray(const godot::Vector3 &from, const godot::Vector3 &way, float speed, float spread, float amount, int count, float size, const godot::Color &color);
	void spurt(const godot::Vector3 &from, const godot::Vector3 &way, float speed, float amount, float seconds, float size, float sinks, const godot::Color &color);
	void spill(const godot::Vector3 &at, float amount, float radius, const godot::Color &color);
	void burst(const godot::Vector3 &at, float radius, float speed);
	void stir(const godot::PackedVector3Array &at, const godot::PackedVector3Array &ways);

	void step(float delta);
	void clear();

	// The layer on the ground, four bytes per spot, and what runs down the walls, four per cell.
	bool has_changed();
	godot::PackedByteArray ground_picture();
	godot::PackedByteArray wall_picture();
	godot::PackedFloat32Array drops_in(const godot::Rect2 &area, int room);
	int count_shown() const { return shown; }
	int count_drops() const { return int(drops.size()); }
	float amount_at(const godot::Vector3 &at) const;
	// All that there is, on the ground, in the air and still to come. For tests.
	double total() const;
	// The share of the map's tiles in which something flows or dries.
	float busy_share() const;

protected:
	static void _bind_methods();

private:
	typedef float Four __attribute__((vector_size(16)));   // red, green and blue times the amount, and the amount
	static const int TILE = 16;

	struct Drop {
		float x, y, z, vx, vy, vz;
		float amount, size, age, seed;
		float r, g, b;
		bool runs;   // down a wall
	};
	struct Spurt {
		float x, y, z, wx, wy, wz;
		float speed, amount, seconds, age, due, size, sinks, beat;
		float r, g, b;
	};

	int cells = 0, detail = 1, side = 0, row = 0, tiles = 0;
	std::vector<Four> wet;
	std::vector<float> base, corners;
	std::vector<uint8_t> closed, water;   // by cell
	std::vector<uint8_t> solid, lake;   // by spot
	std::vector<uint8_t> flowing, flowing_next, damp;   // by tile
	std::vector<Four> walls;   // by cell
	std::vector<Drop> drops;
	std::vector<Spurt> spurts;
	std::vector<uint8_t> image, wall_image;
	std::vector<uint8_t> outdated;   // tiles of the picture
	bool changed = false, walls_changed = false;
	int shown = 0, turn = 0;
	float since_flow = 0.0f, since_dry = 0.0f;
	uint32_t luck = 2463534242u;

	// Set by setup, see NUMBERS in fluids.gd.
	int most_drops = 0;
	float gravity = 0, drag = 0, film = 0, pull = 0, share = 0, holds = 0, dries = 0, soaks = 0, thins = 0, deepest = 0, flow_every = 0,
			wall_height = 0, runs_down = 0, wall_dries = 0, wall_takes = 0, stirred = 0, kicks = 0, thrown = 0;

	float chance();   // from 0 to 1
	float around() { return chance() * 2.0f - 1.0f; }
	int spot_of(float x, float z) const;
	bool on_map(float x, float z) const { return x >= 0.0f && z >= 0.0f && x < cells && z < cells; }
	float height_at(float x, float z) const;
	void wake(int spot);
	void add_to(int spot, float amount, float r, float g, float b);
	void land(const Drop &drop);
	void add_drop(const Drop &drop);
	void fly(float delta);
	void give(float delta);
	void flow();
	void flow_tile(int tx, int ty, bool back);
	void pour(int from, int to, float &moved);
	void dry(float delta);
	void shape(int from_x, int from_y, int to_x, int to_y);
};

} // namespace quadrillions
