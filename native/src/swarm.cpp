// PROTOTYPE. See swarm.h.
#include "swarm.h"
#include "flow_core.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>
using namespace godot;
namespace quadrillions {

#define BIND_FIELD(cls, variant, name) \
	ClassDB::bind_method(D_METHOD("set_" #name, "value"), &cls::set_##name); \
	ClassDB::bind_method(D_METHOD("get_" #name), &cls::get_##name); \
	ADD_PROPERTY(PropertyInfo(Variant::variant, #name), "set_" #name, "get_" #name);

void WeaponCore::_bind_methods() {
	BIND_FIELD(WeaponCore, FLOAT, cooldown)
	BIND_FIELD(WeaponCore, FLOAT, winding)
	BIND_FIELD(WeaponCore, FLOAT, haste)
	BIND_FIELD(WeaponCore, FLOAT, interval)
	BIND_FIELD(WeaponCore, FLOAT, wind_up)
	BIND_FIELD(WeaponCore, BOOL, has_landed)
	ClassDB::bind_method(D_METHOD("tick", "delta"), &WeaponCore::tick);
	ClassDB::bind_method(D_METHOD("is_ready"), &WeaponCore::is_ready);
}

void SwarmBody::_bind_methods() {
	BIND_FIELD(SwarmBody, VECTOR3, position)
	BIND_FIELD(SwarmBody, VECTOR3, velocity)
	BIND_FIELD(SwarmBody, FLOAT, lane)
	BIND_FIELD(SwarmBody, FLOAT, spill)
	BIND_FIELD(SwarmBody, FLOAT, steady)
	BIND_FIELD(SwarmBody, FLOAT, run)
	BIND_FIELD(SwarmBody, VECTOR2, heading)
	BIND_FIELD(SwarmBody, FLOAT, speed)
	BIND_FIELD(SwarmBody, FLOAT, hp)
	BIND_FIELD(SwarmBody, INT, state)
	BIND_FIELD(SwarmBody, FLOAT, braced)
	BIND_FIELD(SwarmBody, VECTOR3, lateral_offset)
	BIND_FIELD(SwarmBody, VECTOR3, preferred_offset)
	BIND_FIELD(SwarmBody, FLOAT, waited)
	BIND_FIELD(SwarmBody, FLOAT, stray_wait)
	BIND_FIELD(SwarmBody, FLOAT, floor_height)
	BIND_FIELD(SwarmBody, FLOAT, walked)
	BIND_FIELD(SwarmBody, FLOAT, size)
	BIND_FIELD(SwarmBody, VECTOR3, facing)
	BIND_FIELD(SwarmBody, INT, pose)
	BIND_FIELD(SwarmBody, BOOL, is_seen)
	BIND_FIELD(SwarmBody, BOOL, is_affected)
	BIND_FIELD(SwarmBody, INT, kind)
	BIND_FIELD(SwarmBody, FLOAT, radius)
	BIND_FIELD(SwarmBody, FLOAT, stride)
	BIND_FIELD(SwarmBody, FLOAT, most_hp)
	BIND_FIELD(SwarmBody, BOOL, is_thrown)
	BIND_FIELD(SwarmBody, BOOL, is_after)
	BIND_FIELD(SwarmBody, BOOL, is_at_unit)
	BIND_FIELD(SwarmBody, BOOL, is_at_home)
	BIND_FIELD(SwarmBody, BOOL, is_mender)
	BIND_FIELD(SwarmBody, BOOL, is_shooter)
	BIND_FIELD(SwarmBody, BOOL, is_house)
	BIND_FIELD(SwarmBody, BOOL, is_shielder)
	ClassDB::bind_method(D_METHOD("set_arm", "value"), &SwarmBody::set_arm);
	ClassDB::bind_method(D_METHOD("get_arm"), &SwarmBody::get_arm);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "arm", PROPERTY_HINT_RESOURCE_TYPE, "WeaponCore"), "set_arm", "get_arm");
}

void Swarm::_bind_methods() {
#define M(name, ...) ClassDB::bind_method(D_METHOD(#name, ##__VA_ARGS__), &Swarm::name);
	M(set_size, "cells") M(set_ground, "heights") M(set_cliffs, "cells") M(set_look, "kind", "look")
	M(take, "units") M(step, "delta", "frame", "turns", "every", "has_field", "can_draw", "heights")
	M(add_mover, "body") M(has_dead) M(thrown, "into") M(shielders, "into", "at", "distance") M(at_home, "into") M(after_units, "into")
	M(sort, "others") M(around, "into", "at", "distance") M(within, "into", "at", "radius")
	M(best_target, "from", "height", "reaches", "aim", "goal") M(houses, "into", "at", "distance")
	M(look, "area", "sight", "clock") M(buffers, "kind", "extra", "rooms") M(counts, "kind")
	M(spots, "kind", "width", "per_cell", "extra")
}

static double curve(double a, double b, double c, double d, double part) {
	const double before = b - a, rise = c - b, after = d - c;
	const double first = before * rise > 0.0 ? 2.0 * before * rise / (before + rise) : 0.0;
	const double last = rise * after > 0.0 ? 2.0 * rise * after / (rise + after) : 0.0;
	return b + part * (first + part * (3.0 * rise - 2.0 * first - last + part * (first + last - 2.0 * rise)));
}

double Swarm::ground_at(double x, double y, const float *from) const {
	const int row_length = size + 1;
	x = std::clamp(x, 0.0, size - 0.001);
	y = std::clamp(y, 0.0, size - 0.001);
	const int column = int(x), row = int(y), i = row * row_length + column;
	const float height = from[i];
	if (height == from[i + 1] && height == from[i + row_length] && height == from[i + row_length + 1]) {
		return height;
	}
	x -= column;
	y -= row;
	const int left = column > 0 ? -1 : 0, right = column < size - 1 ? 2 : 1;
	const int above = row > 0 ? i - row_length : i, below = i + row_length;
	const int last = row < size - 1 ? below + row_length : below;
	const auto along = [&](int s) { return curve(from[s + left], from[s], from[s + 1], from[s + right], x); };
	return curve(along(above), along(i), along(below), along(last), y);
}

bool Swarm::cliff_between(const Vector3 &from, const Vector3 &to) const {
	const int steps = int(std::ceil(from.distance_to(to) / 0.5));
	const uint8_t *cell = cliffs.ptr();
	for (int i = 1; i < steps; i++) {
		const Vector3 at = from.lerp(to, float(i) / steps);
		const int x = int(std::floor(at.x)), y = int(std::floor(at.z));
		if (x >= 0 && y >= 0 && x < size && y < size && cell[y * size + x]) {
			return true;
		}
	}
	return false;
}

template <class F>
void Swarm::near(const Vector3 &at, double distance, F each) const {
	if (square_start.empty()) {
		return;
	}
	distance += 2.0;
	const int top = MAX(int(std::floor((at.z - distance) / SQUARE)), 0), bottom = MIN(int(std::floor((at.z + distance) / SQUARE)), squares - 1);
	const int left = MAX(int(std::floor((at.x - distance) / SQUARE)), 0), right = MIN(int(std::floor((at.x + distance) / SQUARE)), squares - 1);
	for (int y = top; y <= bottom; y++) {
		if (left > right) break;
		for (int i = square_start[y * squares + left]; i < square_start[y * squares + right + 1]; i++) {
			const Ref<SwarmBody> &b = sorted[i];
			if (b->state == 2) {
				continue;
			}
			const double x = b->position.x - at.x, z = b->position.z - at.z;
			if (b->is_house || x * x + z * z <= distance * distance) {
				each(b);
			}
		}
	}
}

void Swarm::set_look(int kind, const Dictionary &look) {
	if (int(looks.size()) <= kind) {
		looks.resize(kind + 1);
	}
	Look &it = looks[kind];
	it.idle = look["idle"]; it.idles = look["idles"];
	it.walk = look["walk"]; it.walks = look["walks"];
	it.attack = look["attack"]; it.attacks = look["attacks"];
	it.fills = look["fills"]; it.slowness = look["slowness"];
	it.scale = look["scale"]; it.middle = look["middle"];
	it.count.assign(int(look["poses"]), 0);
}

void Swarm::take(const Array &units) {
	const int count = units.size();
	bodies.clear();
	bodies.reserve(count);
	for (int i = 0; i < count; i++) {
		bodies.emplace_back(Object::cast_to<SwarmBody>(units[i]));
	}
}

// Everybody for a tick. Returns [those the scripts have to do entirely, attackers whose turn it is,
// shooters that are ready, those that may look for a unit to go for].
Array Swarm::step(double delta, int frame, int turns, int every, const PackedByteArray &has_field, bool can_draw, const PackedFloat32Array &heights) {
	Array special, due, shooters, lookers;
	movers.assign(has_field.size(), {});
	const float *shown_ground = heights.ptr();
	for (int i = 0; i < int(bodies.size()); i++) {
		SwarmBody &b = **bodies[i];
		if (b.is_thrown || b.is_affected || b.is_after || b.is_at_home || b.is_mender || b.is_at_unit) {
			special.push_back(i);
			continue;
		}
		if (b.braced > 0.0) {
			b.braced -= delta;
		}
		const bool looks_now = (frame + i) % every == 0;
		if (b.state == 0) {
			b.stray_wait -= delta;
			if (has_field[b.kind]) {
				if (looks_now && can_draw && b.stray_wait <= 0.0) {
					lookers.push_back(bodies[i]);
				}
				b.waited += delta;
				if ((frame + i) % turns == 0) {
					movers[b.kind].push_back(&b);
				}
			}
			if (b.is_shooter) {
				b.arm->tick(delta);
				if (b.arm->is_ready()) {
					shooters.push_back(bodies[i]);
				}
			}
		} else if (b.state == 1) {
			b.arm->tick(delta);
			if (looks_now) {
				b.floor_height = ground_at(b.position.x + b.lateral_offset.x, b.position.z + b.lateral_offset.z, shown_ground);
			}
			if (looks_now || b.arm->is_ready()) {
				due.push_back(bodies[i]);
			}
		}
	}
	return Array::make(special, due, shooters, lookers);
}

void Swarm::add_mover(const Ref<SwarmBody> &body) { movers[body->kind].push_back(*body); }

bool Swarm::has_dead() {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->state == 2) {
			return true;
		}
	}
	return false;
}

void Swarm::thrown(Array into) const {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->is_thrown) into.push_back(b);
	}
}

void Swarm::shielders(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) { if (b->is_shielder) into.push_back(b); });
}

void Swarm::at_home(Array into) const {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->is_at_home && b->state == 0 && !b->is_thrown) {
			into.push_back(b);
		}
	}
}

void Swarm::after_units(Array into) const {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->is_after || b->is_at_unit) {
			into.push_back(b);
		}
	}
}

// ---------------------------------------------------------------------------
// Who is near
// ---------------------------------------------------------------------------

void Swarm::sort(const Array &others) {
	std::vector<Ref<SwarmBody>> all = bodies;
	for (int i = 0; i < others.size(); i++) {
		all.emplace_back(Object::cast_to<SwarmBody>(others[i]));
	}
	const auto square_of = [&](const SwarmBody &b) {
		return std::clamp(int(b.position.z) / SQUARE, 0, squares - 1) * squares + std::clamp(int(b.position.x) / SQUARE, 0, squares - 1);
	};
	square_start.assign(squares * squares + 1, 0);
	std::vector<int> square(all.size());
	for (size_t i = 0; i < all.size(); i++) {
		square[i] = square_of(**all[i]);
		square_start[square[i] + 1]++;
	}
	for (int i = 0; i < squares * squares; i++) {
		square_start[i + 1] += square_start[i];
	}
	std::vector<int> next(square_start.begin(), square_start.end() - 1);
	sorted.resize(all.size());
	for (size_t i = 0; i < all.size(); i++) {
		sorted[next[square[i]]++] = std::move(all[i]);
	}
}

void Swarm::around(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) { into.push_back(b); });
}

// Exactly those that a splash gets, by where they are drawn. Houses still have to be checked.
void Swarm::within(Array into, const Vector3 &at, double radius) const {
	near(at, radius, [&](const Ref<SwarmBody> &b) {
		Vector3 spot = b->position + b->lateral_offset;
		spot.y = 0.0f;
		if (b->is_house || spot.distance_to(at) <= radius) {
			into.push_back(b);
		}
	});
}

void Swarm::houses(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) { if (b->is_house) into.push_back(b); });
}

// reaches is [longest, least, reach, bonus for height, ranged, lobbed].
Ref<SwarmBody> Swarm::best_target(const Vector3 &from, double height, const PackedFloat32Array &reaches, int aim, const Vector3 &goal) const {
	Ref<SwarmBody> best;
	double best_rank = INFINITY;
	const double longest = reaches[0], least = reaches[1], reach = reaches[2], bonus = reaches[3];
	const bool ranged = reaches[4] > 0.0f, lobbed = reaches[5] > 0.0f;
	const float *heights = ground.ptr();
	near(from, longest, [&](const Ref<SwarmBody> &b) {
		if (b->is_house) {
			return;
		}
		const double distance = from.distance_to(b->position);
		if (distance > longest || distance < least) {
			return;
		}
		double rank = distance;
		if (aim == 1) rank -= b->hp * 1000.0;
		else if (aim == 2) rank += b->hp * 1000.0;
		else if (aim == 3) rank = goal.distance_to(b->position);
		if (rank >= best_rank) {
			return;
		}
		if (ranged) {
			const double there = ground_at(b->position.x, b->position.z, heights);
			if (reach * (1.0 + bonus * MAX(height - there, 0.0)) < distance) {
				return;
			}
			if (!lobbed && there - height > 1.5 && cliff_between(from, b->position)) {
				return;
			}
		}
		best_rank = rank;
		best = b;
	});
	return best;
}

// ---------------------------------------------------------------------------
// The picture
// ---------------------------------------------------------------------------

static int pose_in(int first, int many, double rounds) {
	return first + int((rounds - std::floor(rounds)) * many) % many;
}

void Swarm::look(const Rect2 &area, const PackedByteArray &sight, double clock) {
	shown.resize(looks.size());
	for (size_t k = 0; k < looks.size(); k++) {
		shown[k].clear();
		std::fill(looks[k].count.begin(), looks[k].count.end(), 0);
	}
	const uint8_t *cell = sight.size() > 0 ? sight.ptr() : nullptr;
	for (const Ref<SwarmBody> &r : bodies) {
		SwarmBody &b = **r;
		b.is_seen = cell == nullptr || cell[(std::clamp(int(b.position.z), 0, size - 1) * size + std::clamp(int(b.position.x), 0, size - 1)) * 2 + 1] == 0;
		if (!b.is_seen || b.is_thrown || b.kind < 0 || !area.has_point(Vector2(b.position.x, b.position.z))) {
			continue;
		}
		Look &it = looks[b.kind];
		const double who = b.lane * 7.0;
		const auto idling = [&]() { return pose_in(it.idle, it.idles, clock / 4.5 + who * 0.37); };
		if (b.state == 1) {
			const WeaponCore &w = **b.arm;
			const double since = w.interval - w.cooldown;
			const int first = it.attacks > 0 ? it.attack : it.idle, many = it.attacks > 0 ? it.attacks : it.idles;
			const double back = 0.16 * it.slowness, swing = MIN(0.28 * it.slowness, w.interval * 0.6);
			if (w.is_ready() && w.winding <= 0.0) b.pose = idling();
			else if (it.fills) b.pose = pose_in(first, many, (since - w.wind_up) / MAX(w.interval, 0.01));
			else if (since < back) b.pose = pose_in(first, many, 0.35 * since / back);
			else if (w.cooldown < swing) b.pose = pose_in(first, many, 0.35 + (0.999 - 0.35) * (1.0 - w.cooldown / swing));
			else b.pose = idling();
		} else {
			const double pace = b.velocity.length();
			b.pose = pace < 0.15 ? idling() : pose_in(it.walk, it.walks, (b.walked + pace * b.waited) / (b.stride * b.size) + who);
		}
		it.count[b.pose]++;
		shown[b.kind].push_back(&b);
	}
}

PackedInt32Array Swarm::counts(int kind) const {
	PackedInt32Array result;
	for (int count : looks[kind].count) result.push_back(count);
	return result;
}

// One array of numbers per pose, as PoseModel.put writes them. rooms is how many each has to have.
Array Swarm::buffers(int kind, const PackedInt32Array &extra, const PackedInt32Array &rooms) {
	const Look &it = looks[kind];
	std::vector<PackedFloat32Array> all(it.count.size());
	std::vector<float *> at(it.count.size(), nullptr);
	for (size_t p = 0; p < it.count.size(); p++) {
		if (it.count[p] + extra[p] > 0) {
			all[p].resize(rooms[p] * 16);
			at[p] = all[p].ptrw();
		}
	}
	for (const SwarmBody *b : shown[kind]) {
		float *out = at[b->pose];
		at[b->pose] += 16;
		const float scaled = float(it.scale * b->size), ahead_x = b->facing.x * scaled, ahead_z = b->facing.z * scaled;
		out[0] = ahead_z; out[1] = 0; out[2] = ahead_x; out[3] = b->position.x + b->lateral_offset.x + b->velocity.x * b->waited;
		out[4] = 0; out[5] = scaled; out[6] = 0; out[7] = float(b->floor_height + it.middle * b->size);
		out[8] = -ahead_x; out[9] = 0; out[10] = ahead_z; out[11] = b->position.z + b->lateral_offset.z + b->velocity.z * b->waited;
		out[12] = float(1.0 - b->hp / b->most_hp); out[13] = float(b->lane); out[14] = 1.0f; out[15] = 0;
	}
	Array result;
	for (const PackedFloat32Array &one : all) result.push_back(one);
	return result;
}

PackedFloat32Array Swarm::spots(int kind, double width, double per_cell, int room) const {
	PackedFloat32Array result;
	result.resize(room * 8);
	float *out = result.ptrw();
	for (const SwarmBody *b : shown[kind]) {
		out[0] = out[5] = float(width * b->size);
		out[1] = out[2] = out[4] = out[6] = 0;
		out[3] = float((b->position.x + b->lateral_offset.x + b->velocity.x * b->waited) * per_cell);
		out[7] = float((b->position.z + b->lateral_offset.z + b->velocity.z * b->waited) * per_cell);
		out += 8;
	}
	return result;
}

// ---------------------------------------------------------------------------
// Along the flow
// ---------------------------------------------------------------------------

Array FlowCore::move_swarm(const Ref<Swarm> &swarm, int kind, const PackedFloat32Array &heights, double spread_speed) {
	Array held;
	const float *shown_ground = heights.ptr();
	for (SwarmBody *b : swarm->movers[kind]) {
		if (b->state != 0 || b->is_thrown || b->is_after) {
			continue;
		}
		const int building = building_ahead(b->position);
		if (building >= 0) {
			held.push_back(Ref<SwarmBody>(b));
			held.push_back(building);
			continue;
		}
		Body body;
		body.at = Vector2(b->position.x, b->position.z);
		body.velocity = Vector2(b->velocity.x, b->velocity.z);
		body.lane = b->lane; body.spill = b->spill; body.steady = b->steady; body.speed = b->speed;
		body.run = b->run; body.heading = b->heading;
		const double time = b->waited;
		step(body, time);
		const double pace = body.velocity.length();
		b->position = Vector3(body.at.x, 0.0f, body.at.y);
		b->velocity = Vector3(body.velocity.x, 0.0f, body.velocity.y);
		if (pace > 0.1) {
			b->facing = b->velocity / float(pace);
		}
		const bool fits_beside = has_room(b->position, b->preferred_offset, b->facing, b->radius);
		b->lateral_offset = b->lateral_offset.move_toward(fits_beside ? b->preferred_offset : Vector3(), float(spread_speed * time));
		b->steady = body.steady;
		b->walked += pace * time;
		b->floor_height = height_in(shown_ground, b->position.x + b->lateral_offset.x, b->position.z + b->lateral_offset.z);
		b->run = body.run;
		b->heading = body.heading;
		b->waited = 0.0;
	}
	return held;
}
} // namespace quadrillions
