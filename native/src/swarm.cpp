#include "swarm.h"

#include <godot_cpp/variant/basis.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <cmath>
#include <limits>

using namespace godot;

namespace quadrillions {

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
	BIND_FIELD(SwarmBody, FLOAT, slowed_for)
	BIND_FIELD(SwarmBody, FLOAT, slowed_by)
	BIND_FIELD(SwarmBody, FLOAT, marked_for)
	BIND_FIELD(SwarmBody, FLOAT, marked_by)
	BIND_FIELD(SwarmBody, FLOAT, stunned_for)
	BIND_FIELD(SwarmBody, FLOAT, afraid_for)
	BIND_FIELD(SwarmBody, FLOAT, steady_for)
	BIND_FIELD(SwarmBody, FLOAT, poison_left)
	BIND_FIELD(SwarmBody, FLOAT, poison_rate)
	BIND_FIELD(SwarmBody, FLOAT, stung_for)
	BIND_FIELD(SwarmBody, FLOAT, stung_by)
	BIND_FIELD(SwarmBody, FLOAT, poison_dealt)
	BIND_FIELD(SwarmBody, FLOAT, crowds)
	BIND_FIELD(SwarmBody, FLOAT, reach)
	BIND_FIELD(SwarmBody, VECTOR3, foe_at)
	BIND_FIELD(SwarmBody, INT, foe_cell)
	BIND_FIELD(SwarmBody, BOOL, has_no_room)
	BIND_FIELD(SwarmBody, BOOL, is_moving_up)
	BIND_FIELD(SwarmBody, BOOL, is_in_line)
	BIND_FIELD(SwarmBody, FLOAT, front)
	BIND_FIELD(SwarmBody, FLOAT, arm_length)
	BIND_FIELD(SwarmBody, FLOAT, backed)
	BIND_FIELD(SwarmBody, INT, kind)
	BIND_FIELD(SwarmBody, FLOAT, radius)
	BIND_FIELD(SwarmBody, FLOAT, stride)
	BIND_FIELD(SwarmBody, FLOAT, most_hp)
	BIND_FIELD(SwarmBody, BOOL, is_after)
	BIND_FIELD(SwarmBody, BOOL, is_at_unit)
	BIND_FIELD(SwarmBody, BOOL, is_at_home)
	BIND_FIELD(SwarmBody, BOOL, is_mender)
	BIND_FIELD(SwarmBody, BOOL, is_shooter)
	BIND_FIELD(SwarmBody, BOOL, is_house)
	BIND_FIELD(SwarmBody, BOOL, is_shielder)
	BIND_FIELD(SwarmBody, BOOL, is_splat)
	BIND_FIELD(SwarmBody, BOOL, is_living)
	BIND_FIELD(SwarmBody, BOOL, is_heavy)
	ClassDB::bind_method(D_METHOD("slow", "by", "seconds"), &SwarmBody::slow);
	ClassDB::bind_method(D_METHOD("pace"), &SwarmBody::pace);
	ClassDB::bind_method(D_METHOD("recover", "delta"), &SwarmBody::recover);
	ClassDB::bind_method(D_METHOD("set_arm", "value"), &SwarmBody::set_arm);
	ClassDB::bind_method(D_METHOD("get_arm"), &SwarmBody::get_arm);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "arm", PROPERTY_HINT_RESOURCE_TYPE, "WeaponCore"), "set_arm", "get_arm");
	ClassDB::bind_method(D_METHOD("set_flying", "value"), &SwarmBody::set_flying);
	ClassDB::bind_method(D_METHOD("get_flying"), &SwarmBody::get_flying);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "flying", PROPERTY_HINT_RESOURCE_TYPE, "FlightCore"), "set_flying", "get_flying");
}

// It loses a share of its speed for some seconds. The strongest counts.
void SwarmBody::slow(double by, double seconds) {
	if (by > 0.0 && (slowed_for <= 0.0 || by >= slowed_by)) {
		slowed_for = by > slowed_by || slowed_for <= 0.0 ? seconds : std::max(slowed_for, seconds);
		slowed_by = by;
		is_affected = true;
	}
}

// Time goes on for what hits have done to it, and poison takes its health. Whoever calls this has to
// see to it if none is left.
void SwarmBody::recover(double delta) {
	if (is_poisoned()) {
		const double drop = poison_left > 0.0 ? std::min(poison_rate * delta, poison_left) : 0.0;
		const double sting = stung_for > 0.0 ? stung_by * std::min(delta, stung_for) : 0.0;
		const double taken = std::min((drop + sting) * (marked_for > 0.0 ? 1.0 + marked_by : 1.0), hp);
		poison_left = std::max(poison_left - drop, 0.0);
		stung_for = std::max(stung_for - delta, 0.0);
		hp -= taken;
		poison_dealt += taken;
	}
	slowed_for = std::max(slowed_for - delta, 0.0);
	marked_for = std::max(marked_for - delta, 0.0);
	stunned_for = std::max(stunned_for - delta, 0.0);
	afraid_for = std::max(afraid_for - delta, 0.0);
	steady_for = std::max(steady_for - delta, 0.0);
	is_affected = slowed_for + marked_for + stunned_for + afraid_for + steady_for > 0.0 || is_poisoned();
}

void Swarm::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_numbers", "size", "numbers"), &Swarm::set_numbers);
	ClassDB::bind_method(D_METHOD("set_ground", "heights"), &Swarm::set_ground);
	ClassDB::bind_method(D_METHOD("set_cliffs", "cells"), &Swarm::set_cliffs);
	ClassDB::bind_method(D_METHOD("set_look", "kind", "look"), &Swarm::set_look);
	ClassDB::bind_method(D_METHOD("take", "units"), &Swarm::take);
	ClassDB::bind_method(D_METHOD("add", "body"), &Swarm::add);
	ClassDB::bind_method(D_METHOD("drop_dead"), &Swarm::drop_dead);
	ClassDB::bind_method(D_METHOD("step", "delta", "frame", "turns", "has_field", "can_draw", "heights"), &Swarm::step);
	ClassDB::bind_method(D_METHOD("touch", "turn", "turns", "delta", "cells", "effects"), &Swarm::touch);
	ClassDB::bind_method(D_METHOD("add_mover", "body"), &Swarm::add_mover);
	ClassDB::bind_method(D_METHOD("fly_dead", "dead", "delta", "heights"), &Swarm::fly_dead);
	ClassDB::bind_method(
			D_METHOD("settle", "closed_ground", "building_cells", "building_ids", "stands", "units_at", "units_crowd"),
			&Swarm::settle);
	ClassDB::bind_method(D_METHOD("at_home", "into"), &Swarm::at_home);
	ClassDB::bind_method(D_METHOD("after_units", "into"), &Swarm::after_units);
	ClassDB::bind_method(D_METHOD("sort", "others"), &Swarm::sort);
	ClassDB::bind_method(D_METHOD("around", "into", "at", "distance"), &Swarm::around);
	ClassDB::bind_method(D_METHOD("within", "into", "at", "radius"), &Swarm::within);
	ClassDB::bind_method(D_METHOD("closest", "into", "at", "radius", "most"), &Swarm::closest);
	ClassDB::bind_method(D_METHOD("houses", "into", "at", "distance"), &Swarm::houses);
	ClassDB::bind_method(D_METHOD("shielders", "into", "at", "distance"), &Swarm::shielders);
	ClassDB::bind_method(D_METHOD("best_target", "from", "height", "attack", "aim", "goal"), &Swarm::best_target);
	ClassDB::bind_method(D_METHOD("look", "dead", "area", "sight", "clock", "kicking"), &Swarm::look);
	ClassDB::bind_method(D_METHOD("counts", "kind"), &Swarm::counts);
	ClassDB::bind_method(D_METHOD("buffers", "kind", "rooms"), &Swarm::buffers);
	ClassDB::bind_method(D_METHOD("spots", "kind", "width", "per_cell", "room"), &Swarm::spots);
}

// ---------------------------------------------------------------------------
// What it goes by
// ---------------------------------------------------------------------------

void Swarm::set_numbers(int p_size, const Dictionary &numbers) {
	size = p_size;
	square = numbers["square"];
	every = numbers["every"];
	beside = numbers["beside"];
	cliff_rise = numbers["cliff_rise"];
	spread_speed = numbers["spread_speed"];
	standing = numbers["standing"];
	idle_time = numbers["idle_time"];
	at_rest = numbers["at_rest"];
	longest_swing = numbers["longest_swing"];
	rings = numbers["rings"];
	line_patience = numbers["line_patience"];
	line_break = numbers["line_break"];
	squares = (size + square - 1) / square;
}

void Swarm::set_ground(const PackedFloat32Array &heights) {
	ground = heights;
}

void Swarm::set_cliffs(const PackedByteArray &cells) {
	cliffs = cells;
}

void Swarm::set_look(int kind, const Dictionary &look) {
	if (int(looks.size()) <= kind) {
		looks.resize(kind + 1);
	}
	Look &it = looks[kind];
	it.idle = look["idle"];
	it.idles = look["idles"];
	it.walk = look["walk"];
	it.walks = look["walks"];
	it.attack = look["attack"];
	it.attacks = look["attacks"];
	it.fills = look["fills"];
	it.back = look["back"];
	it.swing = look["swing"];
	it.scale = look["scale"];
	it.middle = look["middle"];
	it.height = look["height"];
	it.radius = look["radius"];
	it.count.assign(int(look["poses"]), 0);
}

bool Swarm::is_cliff_between(const Vector3 &from, const Vector3 &to) const {
	const int steps = int(std::ceil(from.distance_to(to) / 0.5));
	const uint8_t *cell = cliffs.ptr();
	for (int i = 1; i < steps; i++) {
		const Vector3 at = from.lerp(to, float(double(i) / steps));
		const int x = int(std::floor(at.x)), y = int(std::floor(at.z));
		if (x >= 0 && y >= 0 && x < size && y < size && cell[y * size + x] != 0) {
			return true;
		}
	}
	return false;
}

// ---------------------------------------------------------------------------
// A tick
// ---------------------------------------------------------------------------

// Work with these from now on. Call it whenever some came or went.
void Swarm::take(const Array &units) {
	const int count = units.size();
	bodies.clear();
	bodies.reserve(count);
	for (int i = 0; i < count; i++) {
		bodies.emplace_back(Object::cast_to<SwarmBody>(units[i]));
	}
}

void Swarm::add(const Ref<SwarmBody> &body) {
	bodies.push_back(body);
}

// Let go of the dead. Returns their places among all, the first one first.
PackedInt32Array Swarm::drop_dead() {
	PackedInt32Array places;
	for (size_t i = 0; i < bodies.size(); i++) {
		if (bodies[i]->state == DEAD) {
			places.push_back(int(i));
		}
	}
	if (!places.is_empty()) {
		bodies.erase(
				std::remove_if(bodies.begin(), bodies.end(), [](const Ref<SwarmBody> &b) { return b->state == DEAD; }),
				bodies.end());
	}
	return places;
}

// What everybody does by themselves in a tick. Returns whom the scripts have to take care of:
// the numbers of those with something special to do, and then those who land, those who may
// strike or should look at what they attack, those whose shot is ready on their way, those who may
// look for a unit to go for, and those whose poison has killed them or is over.
Array Swarm::step(
		double delta, int frame, int turns, const PackedByteArray &has_field, bool can_draw,
		const PackedFloat32Array &heights) {
	PackedInt32Array special;
	Array landed, striking, shooting, looking, poisoned;
	movers.assign(has_field.size(), {});
	const float *shown_ground = heights.ptr();
	for (int i = 0; i < int(bodies.size()); i++) {
		SwarmBody &b = **bodies[i];
		if (b.front > 0.0) {
			stand_off(b, delta, shown_ground);
		}
		if (b.is_thrown()) {
			b.position = b.flying->move(b.position, delta);
			follow_flight(b, delta, shown_ground);
			if (!b.flying->is_going_on()) {
				landed.push_back(bodies[i]);
			}
			b.leave_place();
			continue;
		}
		// What it does itself takes longer when it is slowed.
		double time = delta;
		if (b.is_affected && b.state != DEAD) {
			b.recover(delta);
			if (b.poison_dealt > 0.0 && (b.hp <= 0.0 || !b.is_poisoned())) {
				poisoned.push_back(bodies[i]);
				if (b.hp <= 0.0) {
					continue;
				}
			}
			time = delta * b.pace();
			if (time <= 0.0 && b.afraid_for <= 0.0) {
				b.velocity = Vector3();
				b.braced = std::max(b.braced - delta, 0.0);
				continue;
			}
		}
		if (b.is_moving_up) {
			move_up(b, time, shown_ground);
		}
		b.impatient_for = std::max(b.impatient_for - delta, 0.0);
		if (b.afraid_for > 0.0 || b.is_after || b.is_at_home || b.is_mender || b.is_at_unit) {
			special.push_back(i);
			continue;
		}
		if (b.braced > 0.0) {
			b.braced -= delta;
		}
		const bool looks_now = (frame + i) % every == 0;
		if (b.state == MOVING) {
			b.stray_wait -= time;
			if (has_field[b.kind] != 0) {
				if (looks_now && can_draw && b.stray_wait <= 0.0) {
					looking.push_back(bodies[i]);
				}
				b.waited += time;
				if ((frame + i) % turns == 0) {
					movers[b.kind].push_back(&b);
				}
			}
			if (b.is_shooter) {
				b.arm->tick(time);
				if (b.arm->is_ready()) {
					shooting.push_back(bodies[i]);
				}
			}
		} else if (b.state == ATTACKING) {
			b.arm->tick(time);
			if (looks_now) {
				const Vector3 at = b.shown();
				b.floor_height = height_in(shown_ground, size, at.x, at.z);
			}
			if ((looks_now && !b.has_no_room) || b.arm->is_ready()) {
				striking.push_back(bodies[i]);
			}
		}
	}
	return Array::make(special, landed, striking, shooting, looking, poisoned);
}

// What the ground does to whoever stands on it. cells has for each cell 0 or the number of an effect,
// counted from 1, and each effect is [slows, the same for heavy ones, seconds, stings per second,
// seconds, chance per second of being stunned]. Everybody has a turn once in so many calls, and delta is the time in between.
// Returns, one after the other, those who are to be stunned and the numbers of the effects.
Array Swarm::touch(int turn, int turns, double delta, const PackedByteArray &cells, const Array &effects) {
	Array stunned;
	const uint8_t *cell = cells.ptr();
	std::vector<PackedFloat32Array> all;
	for (int i = 0; i < effects.size(); i++) {
		all.push_back(effects[i]);
	}
	for (int i = turn % turns; i < int(bodies.size()); i += turns) {
		SwarmBody &b = **bodies[i];
		const int which = cell[cell_of(b.position)];
		if (which == 0 || b.state == DEAD || b.is_thrown()) {
			continue;
		}
		const float *effect = all[which - 1].ptr();
		b.slow(effect[b.is_heavy ? 1 : 0], effect[2]);
		if (effect[3] > 0.0f && b.is_living) {
			b.stung_by = b.stung_for > 0.0 ? std::max(b.stung_by, double(effect[3])) : double(effect[3]);
			b.stung_for = std::max(b.stung_for, double(effect[4]));
			b.is_affected = true;
		}
		if (effect[5] > 0.0f && b.steady_for <= 0.0 && UtilityFunctions::randf() < effect[5] * delta) {
			stunned.push_back(bodies[i]);
			stunned.push_back(which - 1);
		}
	}
	return stunned;
}

void Swarm::add_mover(const Ref<SwarmBody> &body) {
	movers[body->kind].push_back(*body);
}

void Swarm::follow_flight(SwarmBody &b, double delta, const float *heights) const {
	b.lateral_offset = moved_toward(b.lateral_offset, Vector3(), spread_speed * delta);
	b.floor_height = height_in(heights, size, b.position.x + b.lateral_offset.x, b.position.z + b.lateral_offset.z);
}

// The dead who fly, fall or lie there. Returns those who hit the ground and splat, and whether
// anybody has disappeared.
Array Swarm::fly_dead(const Array &dead, double delta, const PackedFloat32Array &heights) {
	Array splatted;
	bool is_any_gone = false;
	const float *shown_ground = heights.ptr();
	for (int i = 0; i < dead.size(); i++) {
		SwarmBody &b = *Object::cast_to<SwarmBody>(dead[i]);
		b.position = b.flying->move_dead(b.position, delta);
		if (b.flying->is_moving()) {
			follow_flight(b, delta, shown_ground);
		}
		if (b.is_splat && !b.flying->is_flying()) {
			splatted.push_back(dead[i]);
		}
		is_any_gone = is_any_gone || !b.flying->is_body_there();
	}
	return Array::make(splatted, is_any_gone || !splatted.is_empty());
}

// Those of a territory who are on their feet and don't fight.
void Swarm::at_home(Array into) const {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->is_at_home && b->state == MOVING && !b->is_thrown()) {
			into.push_back(b);
		}
	}
}

// Those who go for one of the player's units or fight it.
void Swarm::after_units(Array into) const {
	for (const Ref<SwarmBody> &b : bodies) {
		if (b->is_after || b->is_at_unit) {
			into.push_back(b);
		}
	}
}

// ---------------------------------------------------------------------------
// Room to stand
// ---------------------------------------------------------------------------

// Those who wait look for room every so many times that everybody settles.
constexpr int LOOKS = 4;
// They only go to another place for being this much closer.
constexpr double CLOSER = 0.5;

int Swarm::cell_of(const Vector3 &at) const {
	return std::clamp(int(std::floor(at.z)), 0, size - 1) * size + std::clamp(int(std::floor(at.x)), 0, size - 1);
}

bool Swarm::is_open_line(const Vector3 &from, const Vector3 &to) const {
	const int own = cell_of(from), steps = int(std::ceil(from.distance_to(to) / 0.2));
	for (int i = 1; i <= steps; i++) {
		const int cell = cell_of(from.lerp(to, float(double(i) / steps)));
		if (cell != own && shut[cell] != 0) {
			return false;
		}
	}
	return true;
}

// Whether a native can hit what it attacks from a cell, and the best spot there for that. foe
// becomes the cell of the building, which can be another one if it attacks a wall.
bool Swarm::can_hit_from(const SwarmBody &b, int cell, Vector3 &at, int &foe) const {
	const int x = cell % size, y = cell / size;
	// Those who share a cell don't stand in the same spot.
	const float side = float(b.lane - 0.5) * 0.5f, back = float(b.spill - 0.5) * 0.5f;
	at = Vector3(x + 0.5f + side, 0.0f, y + 0.5f + back);
	if (b.is_at_unit) {
		if (at.distance_to(b.foe_at) > b.reach) {
			at.x = std::clamp(b.foe_at.x + side, x + 0.2f, x + 0.8f);
			at.z = std::clamp(b.foe_at.z + back, y + 0.2f, y + 0.8f);
		}
		return at.distance_to(b.foe_at) <= b.reach;
	}
	if (b.foe_cell < 0) {
		return false;
	}
	const int id = owner[b.foe_cell];
	const int ways[4][2] = {{0, -1}, {0, 1}, {-1, 0}, {1, 0}};
	for (const int *way : ways) {
		const int to_x = x + way[0], to_y = y + way[1];
		if (to_x < 0 || to_y < 0 || to_x >= size || to_y >= size) {
			continue;
		}
		const int there = owner[to_y * size + to_x];
		// Walls have ids below 0, and one is as good as another.
		if (there != 0 && (there == id || (there < 0 && id < 0))) {
			foe = there == id ? b.foe_cell : to_y * size + to_x;
			// Close to it, beside each other.
			at.x = x + 0.5f + (way[0] != 0 ? way[0] * (0.15f - back * 0.4f) : side * 1.2f);
			at.z = y + 0.5f + (way[1] != 0 ? way[1] * (0.15f - back * 0.4f) : side * 1.2f);
			return true;
		}
	}
	return false;
}

// Lead one to the nearest cell with room from where it can hit, or else let it wait in the nearest
// one with room, which may be its own.
void Swarm::find_room(SwarmBody &b, Array &others) {
	const int start = cell_of(b.position);
	const bool attacks = b.state == ATTACKING;
	std::vector<int> open = {start};
	std::vector<int> depth = {0};
	search++;
	seen[start] = search;
	int behind = -1, emptiest = start;
	const auto middle_of = [&](int cell) { return Vector3(cell % size + 0.5f, 0.0f, cell / size + 0.5f); };
	const Vector3 foe_at = b.is_at_unit || b.foe_cell < 0 ? b.foe_at : middle_of(b.foe_cell);
	double least = std::numeric_limits<double>::infinity();
	for (size_t next = 0; next < open.size(); next++) {
		const int cell = open[next];
		if (filled[cell] + b.crowds <= 1.01) {
			Vector3 at;
			int foe = -1;
			if (attacks && can_hit_from(b, cell, at, foe) && is_open_line(b.position, at)) {
				filled[cell] += float(b.crowds);
				b.has_no_room = false;
				b.is_moving_up = true;
				b.place = at;
				if (!b.is_at_unit && foe != b.foe_cell) {
					b.foe_cell = foe;
					others.push_back(Ref<SwarmBody>(&b));
				}
				return;
			}
			// The nearest, or for one who attacks, the one closest to whom it does.
			const double off = attacks ? middle_of(cell).distance_to(foe_at) : 0.0;
			if (off < least - CLOSER && is_open_line(b.position, middle_of(cell))) {
				behind = cell;
				least = off;
				if (!attacks) {
					break;
				}
			}
		}
		if (behind < 0 && filled[cell] + b.crowds < filled[emptiest] &&
				is_open_line(b.position, middle_of(cell))) {
			emptiest = cell;
		}
		if (depth[next] >= rings) {
			continue;
		}
		const int x = cell % size, y = cell / size;
		const int sides[4] = {x > 0 ? cell - 1 : -1, x < size - 1 ? cell + 1 : -1, y > 0 ? cell - size : -1, y < size - 1 ? cell + size : -1};
		for (int side : sides) {
			if (side >= 0 && seen[side] != search && shut[side] == 0) {
				seen[side] = search;
				open.push_back(side);
				depth.push_back(depth[next] + 1);
			}
		}
	}
	b.has_no_room = attacks;
	if (behind < 0) {
		behind = emptiest;   // everything is full, so they stand a little closer everywhere
	}
	filled[behind] += float(b.crowds);
	if (behind != start) {
		b.is_moving_up = true;
		b.place = Vector3(
				behind % size + 0.5f + float(b.lane - 0.5) * 0.5f, 0.0f,
				behind / size + 0.5f + float(b.spill - 0.5) * 0.5f);
	}
}

// Give everybody who stands and fights, or waits for that, room of their own. The first stays, and
// whoever finds the place full gets another. Returns those who attack another wall from now on:
// it is the one on their foe_cell.
Array Swarm::settle(
		const PackedByteArray &closed_ground, const PackedInt32Array &building_cells,
		const PackedInt32Array &building_ids, const PackedInt32Array &stands,
		const PackedVector3Array &units_at, const PackedFloat32Array &units_crowd) {
	Array others;
	const int count = size * size;
	filled.assign(count, 0.0f);
	jams.assign(count, 0);
	shut.assign(count, 0);
	owner.assign(count, 0);
	seen.resize(count, 0);
	if (closed_ground.size() == count) {
		std::copy(closed_ground.ptr(), closed_ground.ptr() + count, shut.begin());
	}
	for (int i = 0; i < building_cells.size(); i++) {
		owner[building_cells[i]] = building_ids[i];
		shut[building_cells[i]] = 1;
	}
	for (int i = 0; i < stands.size(); i++) {
		shut[stands[i]] = 1;
	}
	for (int i = 0; i < units_at.size(); i++) {
		filled[cell_of(units_at[i])] += units_crowd[i];
	}
	std::vector<SwarmBody *> standing, left;
	for (const Ref<SwarmBody> &body : bodies) {
		SwarmBody &b = **body;
		if (b.is_thrown() || b.state == DEAD || !(b.state == ATTACKING || b.is_in_line)) {
			b.leave_place();
			continue;
		}
		b.stood++;
		standing.push_back(&b);
	}
	std::stable_sort(standing.begin(), standing.end(), [](const SwarmBody *a, const SwarmBody *b) {
		return a->has_no_room != b->has_no_room ? b->has_no_room : a->stood > b->stood;
	});
	for (SwarmBody *b : standing) {
		int cell = cell_of(b->is_moving_up ? b->place : b->drawn());
		if (shut[cell] != 0) {
			cell = cell_of(b->position);
		}
		if (b->has_no_room || filled[cell] + b->crowds > 1.01) {
			left.push_back(b);
		} else {
			filled[cell] += float(b->crowds);
		}
	}
	// Those who wait and stand well only look around now and then.
	settled++;
	for (size_t i = 0; i < left.size(); i++) {
		SwarmBody &b = *left[i];
		const int cell = cell_of(b.is_moving_up ? b.place : b.position);
		if (b.has_no_room && (int(b.lane * 997.0) + settled) % LOOKS != 0 && filled[cell] + b.crowds <= 1.01) {
			filled[cell] += float(b.crowds);
		} else {
			find_room(b, others);
		}
	}
	for (SwarmBody *b : standing) {
		if (!b->is_at_unit) {
			const int cell = cell_of(b->is_moving_up ? b->place : b->position);
			jams[cell] = filled[cell] > 0.7f ? 1 : 0;
		}
	}
	return others;
}

void Swarm::move_up(SwarmBody &b, double delta, const float *heights) const {
	const Vector3 from = b.position;
	b.position = moved_toward(from, b.place, b.speed * delta);
	b.lateral_offset = moved_toward(b.lateral_offset, Vector3(), spread_speed * delta);
	b.velocity = Vector3();
	b.walked += b.speed * delta;
	if (b.position != from) {
		b.facing = (b.position - from).normalized();
	}
	b.floor_height = height_in(heights, size, b.position.x + b.lateral_offset.x, b.position.z + b.lateral_offset.z);
	b.is_moving_up = b.position != b.place || b.lateral_offset != Vector3();
}

// Show a large one further back, so that its body ends at the building ahead of it, and its blows
// land on whom it attacks instead of behind them. Where it stands and what it reaches stay the same.
void Swarm::stand_off(SwarmBody &b, double delta, const float *heights) const {
	const bool strikes = b.state == ATTACKING && !b.has_to_wait();
	const double length = (strikes ? b.arm_length : b.front) * b.size;
	const Vector3 from = b.drawn();
	double wanted = 0.0;
	if (b.is_thrown()) {
		wanted = 0.0;
	} else if (strikes && b.is_at_unit) {
		wanted = std::max(length - from.distance_to(b.foe_at), 0.0);
	} else if (!owner.empty()) {
		for (double ahead = 0.0; ahead < length; ahead += 0.1) {
			if (owner[cell_of(from + b.facing * float(ahead))] != 0) {
				wanted = length - ahead;
				break;
			}
		}
	}
	if (wanted == b.backed) {
		return;
	}
	const double pace = (wanted > b.backed ? b.speed + spread_speed : spread_speed) * delta;
	b.backed = wanted > b.backed ? std::min(b.backed + pace, wanted) : std::max(b.backed - pace, wanted);
	const Vector3 at = b.shown();
	b.floor_height = height_in(heights, size, at.x, at.z);
}

// ---------------------------------------------------------------------------
// Who is near
// ---------------------------------------------------------------------------

// Sort everybody, and native buildings, into squares of the map.
void Swarm::sort(const Array &others) {
	std::vector<SwarmBody *> all;
	all.reserve(bodies.size() + others.size());
	for (const Ref<SwarmBody> &b : bodies) {
		all.push_back(b.ptr());
	}
	for (int i = 0; i < others.size(); i++) {
		all.push_back(Object::cast_to<SwarmBody>(others[i]));
	}
	std::vector<int> square_of(all.size());
	square_start.assign(squares * squares + 1, 0);
	for (size_t i = 0; i < all.size(); i++) {
		const Vector3 &at = all[i]->position;
		square_of[i] = std::clamp(int(at.z) / square, 0, squares - 1) * squares + std::clamp(int(at.x) / square, 0, squares - 1);
		square_start[square_of[i] + 1]++;
	}
	for (int i = 0; i < squares * squares; i++) {
		square_start[i + 1] += square_start[i];
	}
	std::vector<int> next(square_start.begin(), square_start.end() - 1);
	sorted.assign(all.size(), Ref<SwarmBody>());
	for (size_t i = 0; i < all.size(); i++) {
		sorted[next[square_of[i]]++] = Ref<SwarmBody>(all[i]);
	}
}

// The living within a distance, and some a little further off, because they may be drawn and hit
// beside where they are. Native buildings of all squares that this touches are among them.
template <class F>
void Swarm::near(const Vector3 &at, double distance, F each) const {
	if (square_start.empty()) {
		return;
	}
	distance += beside;
	const auto square_at = [&](double along) { return int(std::floor(along / square)); };
	const int top = std::max(square_at(at.z - distance), 0), bottom = std::min(square_at(at.z + distance), squares - 1);
	const int left = std::max(square_at(at.x - distance), 0), right = std::min(square_at(at.x + distance), squares - 1);
	if (left > right) {
		return;
	}
	for (int y = top; y <= bottom; y++) {
		for (int i = square_start[y * squares + left]; i < square_start[y * squares + right + 1]; i++) {
			const Ref<SwarmBody> &b = sorted[i];
			const double x = b->position.x - at.x, z = b->position.z - at.z;
			if (b->state != DEAD && (b->is_house || x * x + z * z <= distance * distance)) {
				each(b);
			}
		}
	}
}

void Swarm::around(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) { into.push_back(b); });
}

// Those whose middle is drawn within a radius, and native buildings that may be.
void Swarm::within(Array into, const Vector3 &at, double radius) const {
	near(at, radius, [&](const Ref<SwarmBody> &b) {
		if (b->is_house || b->drawn().distance_to(at) <= radius) {
			into.push_back(b);
		}
	});
}

// The first so many of within, whoever is drawn closest first, and native buildings on top.
void Swarm::closest(Array into, const Vector3 &at, double radius, int most) const {
	std::vector<std::pair<double, const Ref<SwarmBody> *>> found;
	near(at, radius, [&](const Ref<SwarmBody> &b) {
		const double distance = b->drawn().distance_to(at);
		if (b->is_house) {
			into.push_back(b);
		} else if (distance <= radius) {
			found.emplace_back(distance, &b);
		}
	});
	const size_t count = std::min(found.size(), size_t(std::max(most, 0)));
	std::partial_sort(found.begin(), found.begin() + count, found.end(), [](const auto &a, const auto &b) {
		return a.first < b.first;
	});
	for (size_t i = 0; i < count; i++) {
		into.push_back(*found[i].second);
	}
}

void Swarm::houses(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) {
		if (b->is_house) {
			into.push_back(b);
		}
	});
}

void Swarm::shielders(Array into, const Vector3 &at, double distance) const {
	near(at, distance, [&](const Ref<SwarmBody> &b) {
		if (b->is_shielder) {
			into.push_back(b);
		}
	});
}

// Whom a building at a spot and height can hit and wants to hit most, by TowerSystem.Aim, or null.
// Native buildings don't count. It must allow the same as AttackAbility.can_reach.
Ref<SwarmBody> Swarm::best_target(
		const Vector3 &from, double height, const Dictionary &attack, int aim, const Vector3 &goal) const {
	const double longest = attack["longest"], least = attack["least"], reach = attack["reach"], bonus = attack["bonus"];
	const bool is_ranged = attack["is_ranged"], is_lobbed = attack["is_lobbed"];
	const float *heights = ground.ptr();
	Ref<SwarmBody> best;
	double best_rank = std::numeric_limits<double>::infinity();
	near(from, longest, [&](const Ref<SwarmBody> &b) {
		const double distance = from.distance_to(b->position);
		if (b->is_house || distance > longest || distance < least) {
			return;
		}
		double rank = distance;
		if (aim == 1) {
			rank -= b->hp * 1000.0;
		} else if (aim == 2) {
			rank += b->hp * 1000.0;
		} else if (aim == 3) {
			rank = goal.distance_to(b->position);
		}
		if (rank >= best_rank) {
			return;
		}
		if (is_ranged) {
			const double there = height_in(heights, size, b->position.x, b->position.z);
			if (reach * (1.0 + bonus * std::max(height - there, 0.0)) < distance) {
				return;
			}
			if (!is_lobbed && there - height > cliff_rise && is_cliff_between(from, b->position)) {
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

// As PoseModel.pose_of.
static int pose_in(int first, int many, double rounds) {
	return first + int((rounds - std::floor(rounds)) * many) % many;
}

// As PoseModel.pose_of_idle and pose_of_attack.
int Swarm::pose_of(const SwarmBody &b, const Look &it, double clock, double kicking) const {
	const double who = b.lane * 7.0;
	if (b.is_thrown()) {
		return b.flying->is_flying() ? pose_in(it.walk, it.walks, kicking + who) : it.idle;
	}
	const auto idling = [&]() { return pose_in(it.idle, it.idles, clock / idle_time + who * 0.37); };
	if (b.state == ATTACKING && b.is_moving_up) {
		return pose_in(it.walk, it.walks, b.walked / (b.stride * b.size) + who);
	}
	if (b.state != ATTACKING) {
		// Everybody is at another point of their stride.
		const double pace = b.velocity.length();
		return pace < standing ? idling() : pose_in(it.walk, it.walks, (b.walked + pace * b.waited) / (b.stride * b.size) + who);
	}
	const WeaponCore &arm = **b.arm;
	if (arm.is_ready() || it.attacks == 0 || b.has_no_room) {
		return idling();
	}
	const double since = arm.interval - arm.cooldown;
	if (it.fills) {
		return pose_in(it.attack, it.attacks, (since - arm.wind_up) / std::max(arm.interval, 0.01));
	}
	if (since < it.back) {
		return pose_in(it.attack, it.attacks, at_rest * since / it.back);
	}
	const double swing = std::min(it.swing, arm.interval * longest_swing);
	if (arm.cooldown < swing) {
		return pose_in(it.attack, it.attacks, at_rest + (0.999 - at_rest) * (1.0 - arm.cooldown / swing));
	}
	return idling();
}

void Swarm::show(const Ref<SwarmBody> &body, const Rect2 &area, const uint8_t *sight, double clock, double kicking) {
	SwarmBody &b = **body;
	const int cell = std::clamp(int(b.position.z), 0, size - 1) * size + std::clamp(int(b.position.x), 0, size - 1);
	b.is_seen = sight == nullptr || sight[cell * 2 + 1] == 0;
	if (!b.is_seen || !area.has_point(Vector2(b.position.x, b.position.z))) {
		return;
	}
	Look &it = looks[b.kind];
	b.pose = pose_of(b, it, clock, kicking);
	it.count[b.pose]++;
	shown[b.kind].push_back(body);
}

// Find out who is in an area and in sight, and in which pose. sight is as in Vision, or empty if
// the player sees everything. kicking is how many times those who fly have kicked.
void Swarm::look(const Array &dead, const Rect2 &area, const PackedByteArray &sight, double clock, double kicking) {
	shown.resize(looks.size());
	for (size_t kind = 0; kind < looks.size(); kind++) {
		shown[kind].clear();
		std::fill(looks[kind].count.begin(), looks[kind].count.end(), 0);
	}
	const uint8_t *cells = sight.is_empty() ? nullptr : sight.ptr();
	for (int i = 0; i < dead.size(); i++) {
		show(Ref<SwarmBody>(Object::cast_to<SwarmBody>(dead[i])), area, cells, clock, kicking);
	}
	for (const Ref<SwarmBody> &body : bodies) {
		show(body, area, cells, clock, kicking);
	}
}

// How many of a type are in each pose.
PackedInt32Array Swarm::counts(int kind) const {
	PackedInt32Array result;
	for (int count : looks[kind].count) {
		result.push_back(count);
	}
	return result;
}

// The numbers for the MultiMesh of every pose of a type, as PoseModel.put writes them. rooms is
// how many each MultiMesh has room for. Poses that nobody is in get an empty array.
Array Swarm::buffers(int kind, const PackedInt32Array &rooms) const {
	constexpr int NUMBERS = 16;   // PoseModel.NUMBERS
	const Look &it = looks[kind];
	std::vector<PackedFloat32Array> all(it.count.size());
	std::vector<float *> next(it.count.size(), nullptr);
	for (size_t pose = 0; pose < it.count.size(); pose++) {
		if (it.count[pose] > 0) {
			all[pose].resize(rooms[pose] * NUMBERS);
			next[pose] = all[pose].ptrw();
			std::fill(next[pose], next[pose] + rooms[pose] * NUMBERS, 0.0f);
		}
	}
	for (const Ref<SwarmBody> &body : shown[kind]) {
		const SwarmBody &b = **body;
		float *out = next[b.pose];
		next[b.pose] += NUMBERS;
		const float scaled = float(it.scale * b.size), ahead_x = b.facing.x * scaled, ahead_z = b.facing.z * scaled;
		const float further = b.is_thrown() ? 0.0f : float(b.waited);
		out[0] = ahead_z;
		out[2] = ahead_x;
		const Vector3 at = b.shown();
		out[3] = at.x + b.velocity.x * further;
		out[5] = scaled;
		out[7] = float(b.floor_height + it.middle * b.size);
		out[8] = -ahead_x;
		out[10] = ahead_z;
		out[11] = at.z + b.velocity.z * further;
		out[12] = float(std::clamp(1.0 - b.hp / b.most_hp, 0.0, 1.0));
		out[13] = float(b.lane);
		out[14] = 1.0f;
		out[15] = float((b.slowed_for > 0.0 ? 1 : 0) + (b.is_poisoned() ? 2 : 0) + (b.stunned_for > 0.0 ? 4 : 0));
		if (b.is_thrown()) {
			write_flying(b, it, out);
		}
	}
	Array result;
	for (const PackedFloat32Array &one : all) {
		result.push_back(one);
	}
	return result;
}

// As PoseModel.put_flying: high above the ground, and turned over.
void Swarm::write_flying(const SwarmBody &b, const Look &it, float *out) {
	const FlightCore &flight = **b.flying;
	if (flight.tilt == 0.0) {
		out[7] += float(flight.height);
		return;
	}
	const float scaled = float(it.scale * b.size);
	const Basis turn(Vector3(0, 1, 0).cross(flight.way).normalized(), float(flight.tilt));
	const Vector3 up = turn.get_column(1), ahead = turn.xform(b.facing);
	const Vector3 side = turn.xform(Vector3(b.facing.z, 0.0f, -b.facing.x));
	// It turns around its middle, which lies lower when it does.
	const double lying = std::abs(up.y);
	const double middle = (it.radius + (it.height * 0.5 - it.radius) * lying) * b.size + flight.height;
	Vector3 origin = b.shown();
	origin.y = float(b.floor_height + middle);
	origin += up * float((it.middle - it.height * 0.5) * b.size);
	for (int row = 0; row < 3; row++) {
		out[row * 4] = side[row] * scaled;
		out[row * 4 + 1] = up[row] * scaled;
		out[row * 4 + 2] = ahead[row] * scaled;
		out[row * 4 + 3] = origin[row];
	}
}

// The same for the spots below them, see CrowdShade.
PackedFloat32Array Swarm::spots(int kind, double width, double per_cell, int room) const {
	constexpr int NUMBERS = 8;   // PoseModel.SPOT_NUMBERS
	PackedFloat32Array result;
	result.resize(room * NUMBERS);
	float *out = result.ptrw();
	std::fill(out, out + room * NUMBERS, 0.0f);
	for (const Ref<SwarmBody> &body : shown[kind]) {
		const SwarmBody &b = **body;
		const float further = b.is_thrown() ? 0.0f : float(b.waited);
		out[0] = out[5] = float(width * b.size);
		const Vector3 at = b.shown();
		out[3] = float((at.x + b.velocity.x * further) * per_cell);
		out[7] = float((at.z + b.velocity.z * further) * per_cell);
		out += NUMBERS;
	}
	return result;
}

} // namespace quadrillions
