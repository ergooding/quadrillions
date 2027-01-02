#include "flow_core.h"

#include <godot_cpp/core/class_db.hpp>

#include <algorithm>
#include <cmath>
#include <limits>
#include <map>

using namespace godot;

namespace quadrillions {

// The longest line of cells in which they wait for room at a building.
constexpr int LINE_LENGTH = 80;
// And how many cells from it at most they press on.
constexpr int PRESSES_WITHIN = 12;
// Nobody goes further than this many cells in one step. What is in the way is only looked at where a
// step ends and in the cells beside where it starts, so it has to stay below 1.
constexpr double LONGEST_STEP = 0.75;

namespace {

const float NEVER = std::numeric_limits<float>::infinity();
// Cells are handled in order of height, in steps of this much.
constexpr double STEP = 0.5;

Vector2 limited(const Vector2 &way, double most) {
	const double length = way.length();
	return length > most && length > 0.0 ? way * float(most / length) : way;
}

Vector2 moved_toward(const Vector2 &from, const Vector2 &to, double distance) {
	const Vector2 way = to - from;
	const double length = way.length();
	return length <= distance || length < 0.00001 ? to : from + way * float(distance / length);
}

// A smooth curve from b to c that never goes above or below both.
double curve(double a, double b, double c, double d, double part) {
	const double before = b - a, rise = c - b, after = d - c;
	const double first = before * rise > 0.0 ? 2.0 * before * rise / (before + rise) : 0.0;
	const double last = rise * after > 0.0 ? 2.0 * rise * after / (rise + after) : 0.0;
	return b + part * (first + part * (3.0 * rise - 2.0 * first - last + part * (first + last - 2.0 * rise)));
}

} // namespace

Vector3 moved_toward(const Vector3 &from, const Vector3 &to, double distance) {
	const Vector3 way = to - from;
	const double length = way.length();
	return length <= distance || length < 0.00001 ? to : from + way * float(distance / length);
}

void FlowCore::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_numbers", "size", "numbers"), &FlowCore::set_numbers);
	ClassDB::bind_method(D_METHOD("set_ground", "cost", "drag", "slide", "tight", "traits"), &FlowCore::set_ground);
	ClassDB::bind_method(D_METHOD("set_layout", "walls", "corners", "goal", "targets"), &FlowCore::set_layout);
	ClassDB::bind_method(D_METHOD("see_walls", "walls", "tight"), &FlowCore::see_walls);
	ClassDB::bind_method(D_METHOD("make", "crowds_at", "crowd_sizes"), &FlowCore::make);
	ClassDB::bind_method(D_METHOD("is_open", "at"), &FlowCore::is_open);
	ClassDB::bind_method(D_METHOD("building_ahead", "at"), &FlowCore::building_ahead);
	ClassDB::bind_method(D_METHOD("way_at", "at"), &FlowCore::way_at);
	ClassDB::bind_method(D_METHOD("has_room", "at", "offset", "facing", "radius"), &FlowCore::has_room);
	ClassDB::bind_method(D_METHOD("move_on", "bodies", "heights", "spread_speed"), &FlowCore::move_on);
	ClassDB::bind_method(
			D_METHOD("follow", "start", "lane", "spill", "speed", "reach", "time_step", "most_steps", "spacing"),
			&FlowCore::follow);
	ClassDB::bind_static_method(
			"FlowCore", D_METHOD("ground_for", "size", "kinds", "closed", "drags", "slides", "bumps", "wander"),
			&FlowCore::ground_for);
	ClassDB::bind_method(D_METHOD("move_swarm", "swarm", "kind", "heights", "spread_speed"), &FlowCore::move_swarm);
	ClassDB::bind_method(D_METHOD("heights_of", "through_buildings"), &FlowCore::heights_of);
	ClassDB::bind_method(D_METHOD("get_detour_share"), &FlowCore::get_detour_share);
}

// ---------------------------------------------------------------------------
// What it is made of
// ---------------------------------------------------------------------------

void FlowCore::set_numbers(int p_size, const Dictionary &numbers) {
	size = p_size;
	margin = numbers["margin"];
	max_slide = numbers["max_slide"];
	straight = numbers["straight"];
	straight_length = numbers["straight_length"];
	max_bend = numbers["max_bend"];
	lane_length = numbers["lane_length"];
	lane_fade = numbers["lane_fade"];
	steady_time = numbers["steady_time"];
	gap_width = numbers["gap_width"];
	room_per_cell = numbers["room_per_cell"];
	crowd_wait = numbers["crowd_wait"];
	longest_wait = numbers["longest_wait"];
	most_detour = numbers["most_detour"];
	near_goal = numbers["near_goal"];
	squeeze = numbers["squeeze"];
}

void FlowCore::set_ground(
		const PackedFloat32Array &p_cost, const PackedFloat32Array &p_drag,
		const PackedFloat32Array &p_slide, const PackedByteArray &p_tight, const Dictionary &traits) {
	const int cells = size * size;
	ERR_FAIL_COND(p_cost.size() != cells || p_drag.size() != cells || p_slide.size() != cells || p_tight.size() != cells);
	cost_array = p_cost;
	drag_array = p_drag;
	slide_array = p_slide;
	least_drag = 1.0;
	for (int i = 0; i < cells; i++) {
		least_drag = std::min(least_drag, double(p_drag[i]));
	}
	ground_tight_array = p_tight;
	cost = cost_array.ptr();
	drag = drag_array.ptr();
	slide = slide_array.ptr();
	ground_tight = ground_tight_array.ptr();
	climb = traits["climb"];
	momentum = traits["momentum"];
	spread = traits["spread"];
	charges = traits["charges"];
	run_up = traits["run_up"];
	faster = traits["faster"];
	needs_gap = std::max(int(traits["needs_gap"]), 1);
	likes_gap = std::max(int(traits["likes_gap"]), needs_gap);
}

// What FlowGround holds for one type of enemy: cost, drag, slide and tight for all cells. kinds says
// for each cell where in drags and slides to look. Every cell takes up to wander longer than its
// drag, by a random amount from bumps.
Array FlowCore::ground_for(
		int size, const PackedByteArray &kinds, const PackedByteArray &closed,
		const PackedFloat32Array &drags, const PackedFloat32Array &slides,
		const Ref<FastNoiseLite> &bumps, double wander) {
	Array result;
	const int cells = size * size;
	ERR_FAIL_COND_V(kinds.size() != cells || closed.size() != cells || drags.size() != slides.size() || bumps.is_null(), result);
	PackedFloat32Array cost_out, drag_out, slide_out;
	PackedByteArray tight_out;
	cost_out.resize(cells);
	drag_out.resize(cells);
	slide_out.resize(cells);
	tight_out.resize(cells);
	float *cost = cost_out.ptrw(), *drag = drag_out.ptrw(), *slide = slide_out.ptrw();
	uint8_t *tight = tight_out.ptrw();
	for (int i = 0; i < cells; i++) {
		const int kind = kinds[i];
		ERR_FAIL_INDEX_V(kind, drags.size(), result);
		drag[i] = drags[kind];
		slide[i] = slides[kind];
		cost[i] = 0.0f;
		if (closed[i] == 0) {
			const double bump = std::clamp(bumps->get_noise_2d(i % size, i / size) * 0.5 + 0.5, 0.0, 1.0);
			cost[i] = float(drag[i] * (1.0 + wander * bump));
		}
	}
	for (int y = 0; y < size; y++) {
		for (int x = 0; x < size; x++) {
			bool is_tight = x == 0 || y == 0 || x == size - 1 || y == size - 1;
			for (int side = 0; side < 9 && !is_tight; side++) {
				is_tight = cost[(y + side / 3 - 1) * size + x + side % 3 - 1] == 0.0f;
			}
			tight[y * size + x] = is_tight ? 1 : 0;
		}
	}
	result.push_back(cost_out);
	result.push_back(drag_out);
	result.push_back(slide_out);
	result.push_back(tight_out);
	return result;
}

void FlowCore::set_layout(
		const PackedFloat32Array &p_walls, const PackedFloat32Array &p_corners,
		const PackedInt32Array &p_goal, const Dictionary &p_targets) {
	ERR_FAIL_COND(p_walls.size() != size * size || p_corners.size() != (size + 1) * (size + 1));
	planned_walls_array = p_walls;
	corners_array = p_corners;
	planned_walls = planned_walls_array.ptr();
	corners = corners_array.ptr();
	goal.assign(p_goal.ptr(), p_goal.ptr() + p_goal.size());
	targets.clear();
	const Array cells = p_targets.keys();
	for (int i = 0; i < cells.size(); i++) {
		targets.push_back({ int(cells[i]), float(double(p_targets[cells[i]])) });
	}
}

void FlowCore::see_walls(const PackedFloat32Array &p_walls, const PackedByteArray &p_tight) {
	ERR_FAIL_COND(p_walls.size() != size * size || p_tight.size() != size * size);
	walls_array = p_walls;
	tight_array = p_tight;
	walls = walls_array.ptr();
	tight = tight_array.ptr();
}

void FlowCore::make(const PackedVector3Array &crowds_at, const PackedFloat64Array &crowd_sizes) {
	ERR_FAIL_COND(cost == nullptr || planned_walls == nullptr || walls == nullptr);
	find_narrow();
	open = make_surface(false, {});
	breach.reset();
	detour.reset();
	detour_share = 0.0;
	find_reaches();
	find_ways_out();
	plan_detour(crowds_at, crowd_sizes);
}

// ---------------------------------------------------------------------------
// Questions
// ---------------------------------------------------------------------------

bool FlowCore::is_open(const Vector3 &at) const {
	return reaches[index_of(at.x, at.z)] == 1;
}

int FlowCore::building_ahead(const Vector3 &at) {
	return building_ahead_of(index_of(at.x, at.z));
}

int FlowCore::building_ahead_of(int i) {
	if ((tight[i] == 0 && !is_near_narrow(i)) || is_inside(i)) {
		return -1;
	}
	const Surface &surface = surface_at(i);
	if (is_near_narrow(i)) {
		const int clearing = clearing_at(i, surface);
		if (clearing >= 0 || is_narrow(i)) {
			return clearing;
		}
	}
	const int best = lowest_neighbor(i, surface);
	// A wall that is newer than this field may have a way around it.
	return best < 0 || walls[best] == 0.0f || planned_walls[best] == 0.0f ? -1 : best;
}

Vector2 FlowCore::way_at(const Vector3 &at) {
	const int i = index_of(at.x, at.z);
	return surface_at(i).down[i];
}

bool FlowCore::has_room(const Vector3 &at, const Vector3 &offset, const Vector3 &facing, double radius) const {
	const Vector2 spot(at.x + offset.x, at.z + offset.z);
	for (int ahead = 0; ahead < 2; ahead++) {
		const Vector2 middle = spot + Vector2(facing.x, facing.z) * float(ahead);
		for (int corner = 0; corner < 4; corner++) {
			const Vector2 side(corner & 1 ? 1.0f : -1.0f, corner & 2 ? 1.0f : -1.0f);
			if (is_wall(middle + side * float(radius))) {
				return false;
			}
		}
	}
	return true;
}

// The cell of the building that somebody here breaks to make room, because the way goes on where it
// is too narrow, or because they are caught in such a place. Or -1.
int FlowCore::clearing_at(int i, const Surface &surface) const {
	int where = i;
	if (!is_narrow(i)) {
		where = lowest_neighbor(i, surface);
		if (where < 0 || !is_narrow(where) || walls[where] > 0.0f) {
			return -1;
		}
	} else if (way_out[i] >= 0) {
		return -1;
	}
	// It may have fallen since.
	return clears[where] >= 0 && walls[clears[where]] > 0.0f ? clears[where] : -1;
}

int FlowCore::index_of(double x, double y) const {
	return std::clamp(int(std::floor(y)), 0, size - 1) * size + std::clamp(int(std::floor(x)), 0, size - 1);
}

// True for cells that nobody can be in: buildings, and ground that is closed.
bool FlowCore::is_inside(int i) const {
	return walls[i] > 0.0f || cost[i] == 0.0f;
}

bool FlowCore::is_free(int x, int y) const {
	if (x < 0 || y < 0 || x >= size || y >= size) {
		return false;
	}
	const int i = y * size + x;
	return walls[i] == 0.0f && cost[i] > 0.0f;
}

// Those who squeeze also go where it is too narrow for them.
bool FlowCore::may_enter(int x, int y, bool squeezes) const {
	return is_free(x, y) && (squeezes || !is_narrow(y * size + x));
}

// True for buildings, cliffs, lakes and everything off the map.
bool FlowCore::is_wall(const Vector2 &at, bool squeezes) const {
	return !may_enter(int(std::floor(at.x)), int(std::floor(at.y)), squeezes);
}

bool FlowCore::fits(const Vector2 &at, bool squeezes) const {
	const float by = float(margin);
	return !(is_wall(at + Vector2(-by, -by), squeezes) || is_wall(at + Vector2(-by, by), squeezes) ||
			is_wall(at + Vector2(by, -by), squeezes) || is_wall(at + Vector2(by, by), squeezes));
}

// How much the ground rises in a cell, and which way.
Vector2 FlowCore::slope_at(int i) const {
	const int corner = i + i / size;
	const double a = corners[corner], b = corners[corner + 1];
	const double c = corners[corner + size + 1], d = corners[corner + size + 2];
	return Vector2(float(b - a + d - c), float(c - a + d - b)) * 0.5f;
}

int FlowCore::neighbors(int i, int *result) const {
	int count = 0;
	const int x = i % size;
	if (x > 0) {
		result[count++] = i - 1;
	}
	if (x < size - 1) {
		result[count++] = i + 1;
	}
	if (i >= size) {
		result[count++] = i - size;
	}
	if (i < size * (size - 1)) {
		result[count++] = i + size;
	}
	return count;
}

int FlowCore::lowest_neighbor(int i, const Surface &surface) const {
	int best = -1;
	float best_height = surface.height[i];
	int sides[4];
	const int count = neighbors(i, sides);
	for (int side = 0; side < count; side++) {
		if (surface.height[sides[side]] < best_height) {
			best = sides[side];
			best_height = surface.height[best];
		}
	}
	return best;
}

// ---------------------------------------------------------------------------
// Moving
// ---------------------------------------------------------------------------

// Move those of a type whose turn it is, each for as long as it has waited. Those that have a
// building ahead stay where they are, and are returned, each with the cell of that building.
Array FlowCore::move_swarm(const Ref<Swarm> &swarm, int kind, const PackedFloat32Array &heights, double spread_speed) {
	Array held;
	ERR_FAIL_COND_V(open == nullptr || heights.size() != (size + 1) * (size + 1), held);
	for (SwarmBody *native : swarm->movers[kind]) {
		// Since it was their turn, others may have thrown, killed or engaged them.
		if (native->state != Swarm::MOVING || native->is_thrown() || native->is_after) {
			continue;
		}
		int building = building_ahead(native->position);
		const bool waits = building < 0 && waits_in_line(*native, **swarm, building);
		if (building >= 0) {
			native->has_no_room = waits;
			held.push_back(Ref<SwarmBody>(native));
			held.push_back(building);
		} else if (!waits) {
			carry(*native, heights.ptr(), spread_speed);
		}
	}
	return held;
}

// True if those who wait for room to attack a building fill every cell from here to there. It then
// stands behind them, and building becomes the cell of that building if it is close enough to press
// on. Whoever finds room anywhere on its way goes past them.
bool FlowCore::waits_in_line(SwarmBody &native, const Swarm &swarm, int &building) {
	const auto goes_on = [&]() {
		native.is_in_line = false;
		native.in_line_for = 0.0;
		return false;
	};
	if (native.impatient_for > 0.0) {
		return goes_on();
	}
	const int own = index_of(native.position.x, native.position.z);
	int i = lowest_neighbor(own, surface_at(own)), found = -1;
	for (int far = 1; far <= LINE_LENGTH; far++) {
		if (i < 0 || !swarm.is_jammed(i)) {
			return goes_on();
		}
		found = building_ahead_of(i);
		if (found >= 0) {
			building = far <= PRESSES_WITHIN ? found : -1;
			break;
		}
		i = lowest_neighbor(i, surface_at(i));
	}
	native.is_in_line = true;
	native.in_line_for += native.waited;
	native.waited = 0.0;
	native.velocity = Vector3();
	if (native.in_line_for > swarm.line_patience) {
		native.impatient_for = swarm.line_break;   // so that nobody waits for each other forever
	}
	return true;
}

// Move these, whatever is ahead of them.
void FlowCore::move_on(const Array &bodies, const PackedFloat32Array &heights, double spread_speed) {
	ERR_FAIL_COND(open == nullptr || heights.size() != (size + 1) * (size + 1));
	for (int i = 0; i < bodies.size(); i++) {
		carry(*Object::cast_to<SwarmBody>(bodies[i]), heights.ptr(), spread_speed);
	}
}

void FlowCore::carry(SwarmBody &native, const float *heights, double spread_speed) {
	const double time = native.waited;
	Body body;
	body.at = Vector2(native.position.x, native.position.z);
	body.velocity = Vector2(native.velocity.x, native.velocity.z);
	body.lane = native.lane;
	body.spill = native.spill;
	body.steady = native.steady;
	body.speed = native.speed;
	body.run = native.run;
	body.heading = native.heading;
	// In a large swarm it can be long until somebody's turn comes.
	const double fastest = std::max(body.speed * (charges ? std::max(faster, 1.0) : 1.0) / least_drag, double(body.velocity.length()));
	const int steps = std::max(int(std::ceil(fastest * time / LONGEST_STEP)), 1);
	for (int i = 0; i < steps; i++) {
		step(body, time / steps);
	}
	const double pace = body.velocity.length();
	native.position = Vector3(body.at.x, 0.0f, body.at.y);
	native.velocity = Vector3(body.velocity.x, 0.0f, body.velocity.y);
	if (pace > 0.1) {
		native.facing = native.velocity / float(pace);
	}
	// They close up where there is no room beside their way, here or a little further on.
	const bool fits_beside = has_room(native.position, native.preferred_offset, native.facing, native.radius);
	native.lateral_offset = moved_toward(native.lateral_offset, fits_beside ? native.preferred_offset : Vector3(), spread_speed * time);
	native.steady = body.steady;
	native.walked += pace * time;
	native.floor_height = height_in(heights, size, native.position.x + native.lateral_offset.x, native.position.z + native.lateral_offset.z);
	native.run = body.run;
	native.heading = body.heading;
	native.waited = 0.0;
}

// Let one body run until it gets to a building that it attacks. Returns the points it came by, the
// cell of that building or -1, and whether that closes the only way.
Array FlowCore::follow(
		const Vector3 &start, double lane, double spill, double speed, double reach,
		double time_step, int most_steps, double spacing) {
	Array result;
	ERR_FAIL_COND_V(open == nullptr, result);
	Body body;
	body.at = Vector2(start.x, start.z);
	body.lane = lane;
	body.spill = spill;
	body.speed = speed;
	std::vector<Vector2> line = { body.at };
	int end = -1;
	for (int moment = 0; moment < most_steps; moment++) {
		const int ahead = building_ahead_of(index_of(body.at.x, body.at.y));
		if (ahead >= 0) {
			const Vector2 corner(float(ahead % size), float(ahead / size));
			if (body.at.distance_to(body.at.clamp(corner, corner + Vector2(1.0f, 1.0f))) <= reach) {
				end = ahead;
				break;
			}
		}
		step(body, time_step);
		if (line.back().distance_squared_to(body.at) >= spacing * spacing) {
			line.push_back(body.at);
		}
	}
	line.push_back(body.at);
	PackedVector3Array points;
	points.resize(int64_t(line.size()));
	Vector3 *point = points.ptrw();
	for (const Vector2 &at : line) {
		*point++ = Vector3(at.x, 0.0f, at.y);
	}
	result.push_back(points);
	result.push_back(end);
	result.push_back(reaches[index_of(body.at.x, body.at.y)] == 0);
	return result;
}

void FlowCore::step(Body &body, double delta) {
	const int i = index_of(body.at.x, body.at.y);
	if (is_inside(i)) {
		step_out(body, delta);
		return;
	}
	Vector2 at = body.at;
	const Surface &surface = surface_for(body, i);
	// Far from anything to run into, most of the checks below aren't needed.
	const bool is_tight = tight[i] == 1 || ground_tight[i] == 1 || is_near_narrow(i);
	// Whoever breaks a building to make room goes straight for it.
	const int clearing = is_near_narrow(i) ? clearing_at(i, surface) : -1;
	const bool squeezes = clearing >= 0 || is_narrow(i);
	Vector2 down = down_at(at, i, surface, is_tight, squeezes);
	if (clearing >= 0 && !is_narrow(i)) {
		// First into the narrow cell, or the way there could lead through others that aim elsewhere.
		const int next = lowest_neighbor(i, surface);
		down = (Vector2(next % size + 0.5f, next / size + 0.5f) - at).normalized();
	} else if (clearing >= 0) {
		const Vector2 corner(float(clearing % size), float(clearing / size));
		down = (at.clamp(corner, corner + Vector2(1.0f, 1.0f)) - at).normalized();
	} else if (is_narrow(i) && way_out[i] >= 0) {
		down = (Vector2(way_out[i] % size + 0.5f, way_out[i] / size + 0.5f) - at).normalized();
	}
	body.steady = std::max(body.steady - delta, 0.0);
	const bool strays = body.steady == 0.0 && !squeezes;
	const double height = surface.height[i];
	if (strays && std::isfinite(height)) {
		const double bend = std::min(spread / lane_length, max_bend) * std::min(height / lane_fade, 1.0);
		down = down.rotated(float(bend * std::sin(body.lane * 6.283185307179586 + height / lane_length)));
	}
	const Vector2 slope = slope_at(i);
	double speed = body.speed;
	if (charges) {
		run_on(body, delta);
		if (body.run >= run_up) {
			speed *= faster;
		}
	}
	const double pace = speed / (drag[i] * (1.0 + climb * std::max(double(slope.dot(down)), 0.0)));
	Vector2 wanted = down * float(pace);
	if (strays) {
		wanted -= limited(slope * slide[i], pace * max_slide);
	}
	Vector2 velocity = body.velocity;
	velocity = velocity.lerp(wanted, float(1.0 - std::exp(-delta / std::max(momentum, 0.001))));

	if (!is_tight) {
		body.at = Vector2(float(at.x + velocity.x * delta), float(at.y + velocity.y * delta));
		body.velocity = velocity;
		return;
	}

	// Slide along buildings: try each direction on its own.
	bool caught = false;
	const Vector2 by_x(float(at.x + velocity.x * delta), at.y);
	if (fits(by_x, squeezes)) {
		at.x = by_x.x;
	} else {
		caught = !is_wall(at + Vector2(velocity.x > 0.0f ? 1.0f : (velocity.x < 0.0f ? -1.0f : 0.0f), 0.0f), squeezes);
		velocity.x = 0.0f;
		body.steady = steady_time;
	}
	const Vector2 by_y(at.x, float(at.y + velocity.y * delta));
	if (fits(by_y, squeezes)) {
		at.y = by_y.y;
	} else {
		caught = caught || !is_wall(at + Vector2(0.0f, velocity.y > 0.0f ? 1.0f : (velocity.y < 0.0f ? -1.0f : 0.0f)), squeezes);
		velocity.y = 0.0f;
		body.steady = steady_time;
	}
	if (caught) {
		// On the corner of a building beside an open cell, which sliding alone doesn't always get
		// around.
		round_corner(body, i, pace * delta, squeezes);
		return;
	}
	body.at = at;
	body.velocity = velocity;
}

// Count how far a body has gone straight on. It may bend a little, but not turn a corner.
void FlowCore::run_on(Body &body, double delta) const {
	const double distance = body.velocity.length() * delta;
	if (distance <= 0.0) {
		body.run = 0.0;
		return;
	}
	const Vector2 way = body.velocity.normalized();
	if (body.run == 0.0 || way.dot(body.heading) < straight) {
		body.run = 0.0;
		body.heading = way;
	} else {
		body.heading = body.heading.lerp(way, float(1.0 - std::exp(-distance / straight_length))).normalized();
	}
	body.run += distance;
}

// The way down at a spot, blended from the cells around it.
Vector2 FlowCore::down_at(const Vector2 &at, int own, const Surface &surface, bool is_tight, bool squeezes) const {
	const Vector2 own_down = surface.down[own];
	const int x = own % size, y = own / size;
	const Vector2 offset = at - Vector2(x + 0.5f, y + 0.5f);
	const int side_x = offset.x >= 0.0f ? 1 : -1, side_y = offset.y >= 0.0f ? 1 : -1;
	const float weight_x = std::abs(offset.x), weight_y = std::abs(offset.y);
	Vector2 blend;
	if (!is_tight) {
		const Vector2 row = own_down.lerp(surface.down[own + side_x], weight_x);
		const int next = own + side_y * size;
		blend = row.lerp(surface.down[next].lerp(surface.down[next + side_x], weight_x), weight_y);
	} else {
		const bool free_x = may_enter(x + side_x, y, squeezes), free_y = may_enter(x, y + side_y, squeezes);
		blend = own_down * (1.0f - weight_x) * (1.0f - weight_y);
		if (free_x) {
			blend += surface.down[own + side_x] * weight_x * (1.0f - weight_y);
		}
		if (free_y) {
			blend += surface.down[own + side_y * size] * (1.0f - weight_x) * weight_y;
		}
		if (free_x && free_y && may_enter(x + side_x, y + side_y, squeezes)) {
			blend += surface.down[own + side_x + side_y * size] * weight_x * weight_y;
		}
	}
	// Where streams part, the cells around can cancel each other out.
	return blend.dot(own_down) < 0.2f ? own_down : blend.normalized();
}

// Go to the next cell down by way of the middle line between the two, where there is always room.
void FlowCore::round_corner(Body &body, int own, double distance, bool squeezes) {
	const int next = lowest_neighbor(own, surface_for(body, own));
	if (next < 0 || walls[next] > 0.0f || (is_narrow(next) && !squeezes)) {
		return;
	}
	const Vector2 middle(own % size + 0.5f, own / size + 0.5f);
	const Vector2 next_middle(next % size + 0.5f, next / size + 0.5f);
	const Vector2 along = (next_middle - middle).normalized();
	const Vector2 from = body.at;
	// The closest spot on the middle line, and from there on to the next cell.
	const Vector2 on_line = middle + along * (from - middle).dot(along);
	const Vector2 target = from.distance_to(on_line) < 0.01f ? next_middle : on_line;
	body.at = moved_toward(from, target, distance);
	body.velocity = (target - from).normalized() * float(std::min(body.speed, double(body.velocity.length())));
}

// A building was put on top of the body, or it got into closed ground. Go to the nearest free cell.
void FlowCore::step_out(Body &body, double delta) const {
	const int cell_x = int(std::floor(body.at.x)), cell_y = int(std::floor(body.at.y));
	Vector2 best = body.at;
	double best_distance = std::numeric_limits<double>::infinity();
	for (int reach = 1; reach < size && std::isinf(best_distance); reach++) {
		for (int x = cell_x - reach; x <= cell_x + reach; x++) {
			for (int y = cell_y - reach; y <= cell_y + reach; y++) {
				if (!is_free(x, y)) {
					continue;
				}
				const Vector2 middle(x + 0.5f, y + 0.5f);
				const double distance = body.at.distance_squared_to(middle);
				if (distance < best_distance) {
					best = middle;
					best_distance = distance;
				}
			}
		}
	}
	body.velocity = (best - body.at).normalized() * float(body.speed);
	body.at = moved_toward(body.at, best, body.speed * delta);
}

// The same as Terrain._height_in: smooth curves through the corners around a spot.
double height_in(const float *from, int size, double x, double y) {
	const int row_length = size + 1;
	x = std::clamp(x, 0.0, size - 0.001);
	y = std::clamp(y, 0.0, size - 0.001);
	const int column = int(x), row = int(y);
	const int i = row * row_length + column;
	const float height = from[i];
	if (height == from[i + 1] && height == from[i + row_length] && height == from[i + row_length + 1]) {
		return height;
	}
	x -= column;
	y -= row;
	const int left = column > 0 ? -1 : 0, right = column < size - 1 ? 2 : 1;
	const int above = row > 0 ? i - row_length : i, below = i + row_length;
	const int last = row < size - 1 ? below + row_length : below;
	const auto along = [&](int start) {
		return curve(from[start + left], from[start], from[start + 1], from[start + right], x);
	};
	return curve(along(above), along(i), along(below), along(last), y);
}

// ---------------------------------------------------------------------------
// Heights
// ---------------------------------------------------------------------------

const Surface &FlowCore::surface_for(const Body &body, int i) {
	return detour != nullptr && body.spill < detour_share && reaches[i] == 1 ? *detour : surface_at(i);
}

// The ways through buildings are only worked out once somebody has no open way.
const Surface &FlowCore::surface_at(int i) {
	if (reaches[i] == 1) {
		return *open;
	}
	if (breach == nullptr) {
		breach = make_surface(true, {});
	}
	return *breach;
}

PackedFloat32Array FlowCore::heights_of(bool through_buildings) {
	if (through_buildings && breach == nullptr) {
		breach = make_surface(true, {});
	}
	const Surface &surface = through_buildings ? *breach : *open;
	PackedFloat32Array result;
	result.resize(int64_t(surface.height.size()));
	std::copy(surface.height.begin(), surface.height.end(), result.ptrw());
	return result;
}

// Spread from the goal, lowest cells first. A cell is looked at again if a lower height for it
// turns up later. extra has cells that take longer than the ground says, by how much.
std::unique_ptr<Surface> FlowCore::make_surface(
		bool through_buildings, const std::vector<std::pair<int, float>> &extra) const {
	// A border of cells that are never reached saves checking for the map's edge.
	const int width = size + 2;
	std::vector<float> height(width * width, NEVER);
	std::vector<float> takes(width * width, 0.0f); // 0 = closed
	// How long the climb to each cell's middle takes.
	std::vector<float> level(width * width, 0.0f);
	const auto padded = [&](int i) { return (i / size + 1) * width + i % size + 1; };
	const double per_corner = climb * 0.25;
	for (int y = 0; y < size; y++) {
		for (int x = 0; x < size; x++) {
			const int i = y * size + x, corner = i + y, j = (y + 1) * width + x + 1;
			level[j] = float(per_corner * (double(corners[corner]) + corners[corner + 1] +
											corners[corner + size + 1] + corners[corner + size + 2]));
			if (planned_walls[i] == 0.0f && !is_narrow(i)) {
				takes[j] = cost[i];
			} else if (through_buildings) {
				takes[j] = through.empty() ? planned_walls[i] : through[i];
			}
		}
	}
	for (const auto &[i, more] : extra) {
		takes[padded(i)] += more;
	}
	if (likes_gap > needs_gap) {
		const std::vector<uint8_t> near = near_walls(likes_gap - 1);
		for (int i = 0; i < size * size; i++) {
			if (near[i] == 1 && planned_walls[i] == 0.0f && !is_narrow(i) && cost[i] > 0.0f && !room_around(i, i, likes_gap).is_free) {
				takes[padded(i)] += float(squeeze);
			}
		}
	}

	std::vector<std::vector<int>> steps(1);
	const auto put = [&](int j) {
		const size_t slot = size_t(height[j] / STEP);
		if (steps.size() <= slot) {
			steps.resize(slot + 1);
		}
		steps[slot].push_back(j);
	};
	for (const int i : goal) {
		height[padded(i)] = 0.0f;
		takes[padded(i)] = 0.0f;
		put(padded(i));
	}
	for (const auto &[i, start] : targets) {
		height[padded(i)] = start;
		takes[padded(i)] = 0.0f;
		put(padded(i));
	}
	// Going on to a neighbor that lies higher takes longer.
	const auto from = [&](int neighbor, double here) {
		return height[neighbor] + std::max(level[neighbor] - here, 0.0);
	};
	const int sides[4] = { -1, 1, -width, width };
	for (size_t current = 0; current < steps.size(); current++) {
		for (size_t next = 0; next < steps[current].size(); next++) {
			const int i = steps[current][next];
			if (size_t(height[i] / STEP) != current) {
				continue; // it got a lower height and was handled before
			}
			for (const int side : sides) {
				const int j = i + side;
				const double here = takes[j];
				if (here == 0.0) {
					continue;
				}
				const double a = std::min(from(j - 1, level[j]), from(j + 1, level[j]));
				const double b = std::min(from(j - width, level[j]), from(j + width, level[j]));
				double reached = std::min(a, b) + here;
				if (std::abs(a - b) < here) {
					reached = (a + b + std::sqrt(2.0 * here * here - (a - b) * (a - b))) * 0.5;
				}
				if (reached < height[j] - 0.0001) {
					height[j] = float(reached);
					put(j);
				}
			}
		}
	}

	auto result = std::make_unique<Surface>();
	result->height.resize(size * size);
	result->down.resize(size * size);
	for (int y = 0; y < size; y++) {
		for (int x = 0; x < size; x++) {
			const int j = (y + 1) * width + x + 1;
			const double h = height[j];
			result->height[y * size + x] = height[j];
			if (std::isinf(h)) {
				continue;
			}
			const double left = from(j - 1, level[j]), right = from(j + 1, level[j]);
			const double up = from(j - width, level[j]), below = from(j + width, level[j]);
			result->down[y * size + x] = Vector2(
					float(right < left ? std::max(0.0, h - right) : -std::max(0.0, h - left)),
					float(below < up ? std::max(0.0, h - below) : -std::max(0.0, h - up)))
												 .normalized();
		}
	}
	return result;
}

// Which cells are connected to the Town Hall by open ground.
void FlowCore::find_reaches() {
	reaches.assign(size * size, 0);
	std::vector<int> found = goal;
	for (const int i : found) {
		reaches[i] = 1;
	}
	for (size_t at = 0; at < found.size(); at++) {
		int sides[4];
		const int count = neighbors(found[at], sides);
		for (int side = 0; side < count; side++) {
			const int next = sides[side];
			if (reaches[next] == 0 && planned_walls[next] == 0.0f && cost[next] > 0.0f && !is_narrow(next)) {
				reaches[next] = 1;
				found.push_back(next);
			}
		}
	}
}

// ---------------------------------------------------------------------------
// Room
// ---------------------------------------------------------------------------

// Which cells are at most so far from one with a building.
std::vector<uint8_t> FlowCore::near_walls(int reach) const {
	std::vector<uint8_t> result(size * size, 0);
	for (int i = 0; i < size * size; i++) {
		if (planned_walls[i] == 0.0f) {
			continue;
		}
		const int x = i % size, y = i / size;
		for (int row = std::max(y - reach, 0); row <= std::min(y + reach, size - 1); row++) {
			for (int column = std::max(x - reach, 0); column <= std::min(x + reach, size - 1); column++) {
				result[row * size + column] = 1;
			}
		}
	}
	return result;
}

// Whether a square of so many cells with both in it is free, and if none is, the one that is
// quickest to clear. Where cliffs, trees or water leave less room than that, it is as wide as they
// let it be: only buildings make a way too narrow, or somebody large could be stuck for good.
// only_blocked leaves out the free ones.
FlowCore::Room FlowCore::room_around(int a, int b, int width, bool only_blocked) const {
	const int left = std::min(a % size, b % size), right = std::max(a % size, b % size);
	const int top = std::min(a / size, b / size), bottom = std::max(a / size, b / size);
	Room best;
	best.is_free = true;
	for (; width > 1; width--) {
		bool has_ground = false;
		bool is_best_near = false;
		int best_distance = 0;
		for (int y = std::max(bottom - width + 1, 0); y <= std::min(top, size - width); y++) {
			for (int x = std::max(right - width + 1, 0); x <= std::min(left, size - width); x++) {
				bool is_ground = true;
				float sum = 0.0f;
				int building = -1, distance = 0;
				for (int cell = 0; cell < width * width && is_ground; cell++) {
					const int column = x + cell % width, row = y + cell / width;
					const int i = row * size + column;
					is_ground = cost[i] > 0.0f;
					if (planned_walls[i] > 0.0f) {
						sum += planned_walls[i];
						const int across = column - a % size, along = row - a / size;
						const int far = across * across + along * along;
						if (building < 0 || far < distance) {
							building = i;
							distance = far;
						}
					}
				}
				if (!is_ground) {
					continue;
				}
				if (building < 0) {
					if (only_blocked) {
						continue;
					}
					return Room{ true, 0.0f, -1 };
				}
				// One beside a comes first, because whoever stands in a must get at it from there.
				const bool is_near = distance <= 2;
				if (!has_ground || (is_near && !is_best_near) ||
						(is_near == is_best_near && (sum < best.cost || (sum == best.cost && distance < best_distance)))) {
					best = Room{ false, sum, building };
					is_best_near = is_near;
					best_distance = distance;
				}
				has_ground = true;
			}
		}
		if (has_ground) {
			return best;
		}
	}
	return best;
}

// True if free squares of so many cells overlap in this one, but buildings keep somebody of that size
// from getting from one to the other, such as between two walls that stand diagonally.
bool FlowCore::is_loose(int i, int width) const {
	const int left = i % size - width + 1, top = i / size - width + 1;
	// For each square with the cell in it: 0 = cliffs or trees, 1 = buildings, 2 = free.
	std::vector<int> squares(width * width, 0);
	for (int square = 0; square < width * width; square++) {
		const int x = left + square % width, y = top + square / width;
		if (x < 0 || y < 0 || x + width > size || y + width > size) {
			continue;
		}
		squares[square] = 2;
		for (int cell = 0; cell < width * width && squares[square] > 0; cell++) {
			const int j = (y + cell / width) * size + x + cell % width;
			if (cost[j] <= 0.0f) {
				squares[square] = 0;
			} else if (planned_walls[j] > 0.0f) {
				squares[square] = 1;
			}
		}
	}
	// The middle of a free square stays open, so that no way that is wide enough is closed.
	if (width == 3 && squares[4] == 2) {
		return false;
	}
	// Whatever hangs together without the buildings must do so with them.
	const auto parts = [&](int least) {
		std::vector<int> part(width * width, -1);
		for (int first = 0; first < width * width; first++) {
			if (squares[first] < least || part[first] >= 0) {
				continue;
			}
			std::vector<int> found = { first };
			part[first] = first;
			for (size_t at = 0; at < found.size(); at++) {
				for (int other = 0; other < width * width; other++) {
					const int apart = std::abs(other % width - found[at] % width) + std::abs(other / width - found[at] / width);
					if (apart == 1 && squares[other] >= least && part[other] < 0) {
						part[other] = first;
						found.push_back(other);
					}
				}
			}
		}
		return part;
	};
	const std::vector<int> without = parts(1), with = parts(2);
	for (int a = 0; a < width * width; a++) {
		for (int b = 0; b < a; b++) {
			if (squares[a] == 2 && squares[b] == 2 && without[a] == without[b] && with[a] != with[b]) {
				return true;
			}
		}
	}
	return false;
}

void FlowCore::find_narrow() {
	narrow.clear();
	through.clear();
	clears.clear();
	way_out.clear();
	near_narrow.clear();
	if (needs_gap < 2) {
		return;
	}
	const int cells = size * size;
	narrow.assign(cells, 0.0f);
	through.assign(planned_walls, planned_walls + cells);
	clears.assign(cells, -1);
	way_out.assign(cells, -1);
	near_narrow.assign(cells, 0);
	const std::vector<uint8_t> near = near_walls(needs_gap - 1);
	const auto is_open = [&](int i) { return planned_walls[i] == 0.0f && cost[i] > 0.0f; };
	const auto close = [&](int i, const Room &room) {
		if (room.building < 0) {
			return;
		}
		if (narrow[i] == 0.0f || room.cost < narrow[i]) {
			narrow[i] = room.cost;
			through[i] = room.cost + cost[i];
			clears[i] = room.building;
		}
	};
	std::vector<uint8_t> has_room(cells, 0);
	for (int i = 0; i < cells; i++) {
		if (near[i] == 0 || cost[i] == 0.0f) {
			has_room[i] = is_open(i) ? 1 : 0;
			continue;
		}
		const Room room = room_around(i, i, needs_gap);
		if (planned_walls[i] > 0.0f) {
			through[i] = std::max(planned_walls[i], room.cost);
		} else if (room.is_free) {
			has_room[i] = 1;
		} else {
			close(i, room);
		}
	}
	// Free squares can overlap without a way from one to the other. The cell where they do is closed.
	for (int i = 0; i < cells; i++) {
		if (near[i] == 1 && has_room[i] == 1 && is_loose(i, needs_gap)) {
			close(i, room_around(i, i, needs_gap, true));
		}
	}
	// And two cells can each have room, but no square with both. Both are closed then. That never
	// closes a way that is wide enough, because the middle of every free square stays open.
	for (int i = 0; i < cells; i++) {
		if (near[i] == 0 || has_room[i] == 0) {
			continue;
		}
		for (const int next : { i % size < size - 1 ? i + 1 : -1, i + size < cells ? i + size : -1 }) {
			if (next < 0 || has_room[next] == 0) {
				continue;
			}
			const Room from_here = room_around(i, next, needs_gap);
			if (!from_here.is_free) {
				close(i, from_here);
				close(next, room_around(next, i, needs_gap));
			}
		}
	}
	for (int i = 0; i < cells; i++) {
		if (narrow[i] == 0.0f) {
			continue;
		}
		way_out[i] = has_room[i] == 1 ? i : -1; // find_ways_out says where to
		const int x = i % size, y = i / size;
		for (int row = std::max(y - 1, 0); row <= std::min(y + 1, size - 1); row++) {
			for (int column = std::max(x - 1, 0); column <= std::min(x + 1, size - 1); column++) {
				near_narrow[row * size + column] = 1;
			}
		}
	}
}

// Whoever stands in a closed cell that has room of its own only needs to step aside. Not where
// somebody could come from outside, or they would slip in there.
void FlowCore::find_ways_out() {
	for (int i = 0; i < int(way_out.size()); i++) {
		if (way_out[i] < 0) {
			continue;
		}
		way_out[i] = -1;
		int sides[4];
		const int count = neighbors(i, sides);
		for (int side = 0; side < count; side++) {
			const int next = sides[side];
			if (planned_walls[next] > 0.0f || cost[next] <= 0.0f || is_narrow(next)) {
				continue;
			}
			if (reaches[next] == 0) {
				way_out[i] = -1;
				break;
			}
			if (way_out[i] < 0 || open->height[next] < open->height[way_out[i]]) {
				way_out[i] = next;
			}
		}
	}
}

// ---------------------------------------------------------------------------
// Crowds
// ---------------------------------------------------------------------------

// Follow the way of every crowd, and find the gaps that are too narrow for it. A second set of
// heights counts the wait there as part of the way, and as many as don't fit follow that. If there
// is no quicker way around, both lead through the same gap.
void FlowCore::plan_detour(const PackedVector3Array &at, const PackedFloat64Array &sizes) {
	std::map<int, double> loads; // cell on a way through a gap -> how many come through
	std::map<int, std::vector<int>> gaps; // cell on a way -> all cells across the gap there
	for (int crowd = 0; crowd < at.size(); crowd++) {
		int i = index_of(at[crowd].x, at[crowd].z);
		while (i >= 0 && reaches[i] == 1 && open->height[i] > near_goal) {
			if (gaps.count(i) == 0) {
				gaps[i] = across(i);
			}
			if (!gaps[i].empty()) {
				loads[i] += sizes[crowd];
			}
			i = lowest_neighbor(i, *open);
		}
	}
	std::map<int, float> extra;
	std::map<int, int> depths; // cell on a way through a gap -> how many cells deep that is
	for (const auto &[i, load] : loads) {
		const double full = load / (gaps[i].size() * room_per_cell);
		if (full <= 1.0) {
			continue;
		}
		detour_share = std::max(detour_share, std::min(1.0 - 1.0 / full, most_detour));
		// A gap can be several cells deep, and is only waited for once.
		if (depths.count(i) == 0) {
			std::vector<int> stretch = { i };
			depths[i] = 0;
			for (size_t next = 0; next < stretch.size(); next++) {
				int sides[4];
				const int count = neighbors(stretch[next], sides);
				for (int side = 0; side < count; side++) {
					if (loads.count(sides[side]) != 0 && depths.count(sides[side]) == 0) {
						depths[sides[side]] = 0;
						stretch.push_back(sides[side]);
					}
				}
			}
			for (const int cell : stretch) {
				depths[cell] = int(stretch.size());
			}
		}
		const float wait = float(std::min((full - 1.0) * crowd_wait, longest_wait) / depths[i]);
		for (const int cell : gaps[i]) {
			extra[cell] = std::max(extra[cell], wait);
		}
	}
	if (!extra.empty()) {
		detour = make_surface(false, { extra.begin(), extra.end() });
	}
}

// The free cells from one side of a gap to the other, or none if the way is wide here.
std::vector<int> FlowCore::across(int i) const {
	std::vector<int> best;
	for (int along = 0; along < 2; along++) {
		std::vector<int> cells = { i };
		for (const int way : { 1, -1 }) {
			const int step_x = along == 0 ? way : 0, step_y = along == 0 ? 0 : way;
			int x = i % size + step_x, y = i / size + step_y;
			while (is_free(x, y) && int(cells.size()) <= gap_width) {
				cells.push_back(y * size + x);
				x += step_x;
				y += step_y;
			}
		}
		if (int(cells.size()) <= gap_width && (best.empty() || cells.size() < best.size())) {
			best = cells;
		}
	}
	return best;
}

} // namespace quadrillions
