// FlowCore: the part of FlowField that is worked out so often that it has to be quick: the heights
// of the drain, and how bodies run down it. scripts/navigation/flow_field.gd wraps it and says
// what everything is for. It holds all numbers that can be tuned, so changing those needs no
// compiler.
//
// How to build it: see ../CLAUDE.md.
#pragma once

#include "swarm.h"
#include <godot_cpp/classes/fast_noise_lite.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

#include <memory>
#include <vector>

namespace quadrillions {

// Something that is carried along. The same as FlowBody in flow_body.gd.
struct Body {
	Vector2 at;
	Vector2 velocity;
	double lane = 0.0;
	double spill = 1.0;
	double steady = 0.0;
	double speed = 0.0;
	double run = 0.0;
	Vector2 heading;
};

// Heights, and the way down from each cell.
struct Surface {
	std::vector<float> height;
	std::vector<Vector2> down;
};

class FlowCore : public godot::RefCounted {
	GDCLASS(FlowCore, godot::RefCounted)

public:
	void set_numbers(int size, const godot::Dictionary &numbers);
	void set_ground(
			const godot::PackedFloat32Array &cost, const godot::PackedFloat32Array &drag,
			const godot::PackedFloat32Array &slide, const godot::PackedByteArray &tight,
			const godot::Dictionary &traits);
	void set_layout(
			const godot::PackedFloat32Array &walls, const godot::PackedFloat32Array &corners,
			const godot::PackedInt32Array &goal, const godot::Dictionary &targets);
	void see_walls(const godot::PackedFloat32Array &walls, const godot::PackedByteArray &tight);
	void make(const godot::PackedVector3Array &crowds_at, const godot::PackedFloat64Array &crowd_sizes);

	bool is_open(const Vector3 &at) const;
	int building_ahead(const Vector3 &at);
	Vector2 way_at(const Vector3 &at);
	bool has_room(const Vector3 &at, const Vector3 &offset, const Vector3 &facing, double radius) const;

	godot::Array move_swarm(
			const godot::Ref<Swarm> &swarm, int kind, const godot::PackedFloat32Array &heights,
			double spread_speed);
	void move_on(const godot::Array &bodies, const godot::PackedFloat32Array &heights, double spread_speed);
	godot::Array follow(
			const Vector3 &start, double lane, double spill, double speed, double reach,
			double time_step, int most_steps, double spacing);

	static godot::Array ground_for(
			int size, const godot::PackedByteArray &kinds, const godot::PackedByteArray &closed,
			const godot::PackedFloat32Array &drags, const godot::PackedFloat32Array &slides,
			const godot::Ref<godot::FastNoiseLite> &bumps, double wander);

	// For tests.
	godot::PackedFloat32Array heights_of(bool through_buildings);
	double get_detour_share() const { return detour_share; }

protected:
	static void _bind_methods();

private:
	int size = 0;
	double margin = 0.25, max_slide = 0.7, straight = 0.82, straight_length = 4.0, max_bend = 0.6;
	double lane_length = 10.0, lane_fade = 12.0, steady_time = 1.0;
	int gap_width = 4;
	double room_per_cell = 12.0, crowd_wait = 10.0, longest_wait = 40.0, most_detour = 0.5;
	double near_goal = 5.0, squeeze = 4.0;

	// Godot's arrays are shared, not copied, as long as nobody writes to them.
	godot::PackedFloat32Array cost_array, drag_array, slide_array;
	godot::PackedByteArray ground_tight_array;
	const float *cost = nullptr, *drag = nullptr, *slide = nullptr;
	const uint8_t *ground_tight = nullptr;
	double climb = 0.0, momentum = 0.0, spread = 0.0, run_up = 0.0, faster = 1.0;
	double least_drag = 1.0;
	bool charges = false;
	int needs_gap = 1, likes_gap = 1; // in cells

	// The walls and heights that the field was made for, and the walls that stand now.
	godot::PackedFloat32Array planned_walls_array, corners_array, walls_array;
	godot::PackedByteArray tight_array;
	const float *planned_walls = nullptr, *corners = nullptr, *walls = nullptr;
	const uint8_t *tight = nullptr;
	std::vector<int> goal;
	std::vector<std::pair<int, float>> targets;

	std::unique_ptr<Surface> open, breach, detour;
	std::vector<uint8_t> reaches;
	double detour_share = 0.0;

	// Where buildings leave too little room for a type that needs more than one cell. All are empty
	// for the others. narrow has the cells that are free but too narrow, with what it takes to clear
	// enough room there; clears the cell of the building that is broken for it; way_out the cell to
	// step to from a narrow one at the edge of a wide place, or -1; near_narrow is like tight.
	std::vector<float> narrow, through;
	std::vector<int> clears, way_out;
	std::vector<uint8_t> near_narrow;

	// The best square of cells around one or two cells that lie side by side.
	struct Room {
		bool is_free = false;
		float cost = 0.0f; // of breaking all buildings in it
		int building = -1;
	};
	Room room_around(int a, int b, int width, bool only_blocked = false) const;
	bool is_loose(int i, int width) const;
	std::vector<uint8_t> near_walls(int reach) const;
	void find_narrow();
	void find_ways_out();
	bool is_narrow(int i) const { return !narrow.empty() && narrow[i] > 0.0f; }
	bool is_near_narrow(int i) const { return !near_narrow.empty() && near_narrow[i] == 1; }
	int clearing_at(int i, const Surface &surface) const;

	int index_of(double x, double y) const;
	bool is_inside(int i) const;
	bool is_free(int x, int y) const;
	bool may_enter(int x, int y, bool squeezes) const;
	bool is_wall(const Vector2 &at, bool squeezes = true) const;
	bool fits(const Vector2 &at, bool squeezes) const;
	Vector2 slope_at(int i) const;
	int neighbors(int i, int *result) const;
	int lowest_neighbor(int i, const Surface &surface) const;
	int building_ahead_of(int i);

	const Surface &surface_at(int i);
	const Surface &surface_for(const Body &body, int i);
	std::unique_ptr<Surface> make_surface(
			bool through_buildings, const std::vector<std::pair<int, float>> &extra) const;
	void find_reaches();
	void plan_detour(const godot::PackedVector3Array &at, const godot::PackedFloat64Array &sizes);
	std::vector<int> across(int i) const;

	void step(Body &body, double delta);
	void run_on(Body &body, double delta) const;
	Vector2 down_at(const Vector2 &at, int own, const Surface &surface, bool is_tight, bool squeezes) const;
	void round_corner(Body &body, int own, double distance, bool squeezes);
	void step_out(Body &body, double delta) const;
	bool waits_in_line(SwarmBody &native, const Swarm &swarm, int &building);
	void carry(SwarmBody &native, const float *heights, double spread_speed);
};

} // namespace quadrillions
