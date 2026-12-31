#include "fluid_core.h"

#include <godot_cpp/core/class_db.hpp>

#include <algorithm>
#include <cmath>
#include <cstring>

using namespace godot;

namespace quadrillions {

namespace {
const float NOTHING = 1e-5f;

// The same bumps in every run, so that a puddle never gets a smooth edge.
float bump(int x, int y) {
	uint32_t h = uint32_t(x) * 374761393u + uint32_t(y) * 668265263u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0f;
}

float soft_bump(float x, float y) {
	const int ix = int(std::floor(x)), iy = int(std::floor(y));
	const float fx = x - ix, fy = y - iy;
	const float a = bump(ix, iy) + (bump(ix + 1, iy) - bump(ix, iy)) * fx;
	const float b = bump(ix, iy + 1) + (bump(ix + 1, iy + 1) - bump(ix, iy + 1)) * fx;
	return a + (b - a) * fy;
}
} // namespace

void FluidCore::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "size", "detail", "numbers"), &FluidCore::setup);
	ClassDB::bind_method(D_METHOD("set_ground", "corners"), &FluidCore::set_ground);
	ClassDB::bind_method(D_METHOD("set_cells", "closed", "water"), &FluidCore::set_cells);
	ClassDB::bind_method(D_METHOD("spray", "from", "way", "speed", "spread", "amount", "count", "size", "color"), &FluidCore::spray);
	ClassDB::bind_method(D_METHOD("spurt", "from", "way", "speed", "amount", "seconds", "size", "sinks", "color"), &FluidCore::spurt);
	ClassDB::bind_method(D_METHOD("spill", "at", "amount", "radius", "color"), &FluidCore::spill);
	ClassDB::bind_method(D_METHOD("burst", "at", "radius", "speed"), &FluidCore::burst);
	ClassDB::bind_method(D_METHOD("stir", "at", "ways"), &FluidCore::stir);
	ClassDB::bind_method(D_METHOD("step", "delta"), &FluidCore::step);
	ClassDB::bind_method(D_METHOD("clear"), &FluidCore::clear);
	ClassDB::bind_method(D_METHOD("has_changed"), &FluidCore::has_changed);
	ClassDB::bind_method(D_METHOD("ground_picture"), &FluidCore::ground_picture);
	ClassDB::bind_method(D_METHOD("wall_picture"), &FluidCore::wall_picture);
	ClassDB::bind_method(D_METHOD("drops_in", "area", "room"), &FluidCore::drops_in);
	ClassDB::bind_method(D_METHOD("count_shown"), &FluidCore::count_shown);
	ClassDB::bind_method(D_METHOD("count_drops"), &FluidCore::count_drops);
	ClassDB::bind_method(D_METHOD("amount_at", "at"), &FluidCore::amount_at);
	ClassDB::bind_method(D_METHOD("total"), &FluidCore::total);
	ClassDB::bind_method(D_METHOD("busy_share"), &FluidCore::busy_share);
}

// size is how many cells the map has along each side, and detail how many spots a cell has.
void FluidCore::setup(int p_size, int p_detail, const Dictionary &numbers) {
	ERR_FAIL_COND(p_size < 1 || p_detail < 1 || (p_size * p_detail) % TILE != 0);
	cells = p_size;
	detail = p_detail;
	side = cells * detail;
	row = side + 2;   // a closed edge around it saves asking
	tiles = side / TILE;
	most_drops = int(numbers["most_drops"]);
	gravity = numbers["gravity"];
	drag = numbers["drag"];
	film = numbers["film"];
	pull = numbers["pull"];
	share = numbers["share"];
	holds = numbers["holds"];
	dries = numbers["dries"];
	soaks = numbers["soaks"];
	thins = numbers["thins"];
	deepest = numbers["deepest"];
	flow_every = numbers["flow_every"];
	wall_height = numbers["wall_height"];
	runs_down = numbers["runs_down"];
	wall_dries = numbers["wall_dries"];
	wall_takes = numbers["wall_takes"];
	stirred = numbers["stirred"];
	kicks = numbers["kicks"];
	thrown = numbers["thrown"];
	wet.assign(row * row, Four{ 0, 0, 0, 0 });
	base.assign(row * row, 0.0f);
	solid.assign(row * row, 1);
	lake.assign(row * row, 0);
	closed.assign(cells * cells, 0);
	water.assign(cells * cells, 0);
	walls.assign(cells * cells, Four{ 0, 0, 0, 0 });
	corners.assign((cells + 1) * (cells + 1), 0.0f);
	for (int y = 0; y < side; y++) {
		std::fill_n(solid.begin() + (y + 1) * row + 1, side, 0);
	}
	flowing.assign(tiles * tiles, 0);
	flowing_next = damp = flowing;
	outdated.assign(tiles * tiles, 1);
	image.assign(side * side * 4, 0);
	wall_image.assign(cells * cells * 4, 0);
	drops.reserve(most_drops);
	shape(0, 0, cells, cells);
	changed = walls_changed = true;
}

void FluidCore::clear() {
	drops.clear();
	spurts.clear();
	std::fill(wet.begin(), wet.end(), Four{ 0, 0, 0, 0 });
	std::fill(walls.begin(), walls.end(), Four{ 0, 0, 0, 0 });
	std::fill(flowing.begin(), flowing.end(), 0);
	std::fill(damp.begin(), damp.end(), 0);
	std::fill(outdated.begin(), outdated.end(), 1);
	std::fill(wall_image.begin(), wall_image.end(), 0);
	changed = walls_changed = true;
}

// ---------------------------------------------------------------------------
// What it flows on
// ---------------------------------------------------------------------------

// The height of every corner of a cell. Only where it differs from before is anything worked out.
void FluidCore::set_ground(const PackedFloat32Array &p_corners) {
	ERR_FAIL_COND(size_t(p_corners.size()) != corners.size());
	const float *now = p_corners.ptr();
	int from_x = cells, from_y = cells, to_x = -1, to_y = -1;
	for (int y = 0; y <= cells; y++) {
		for (int x = 0; x <= cells; x++) {
			const int i = y * (cells + 1) + x;
			if (corners[i] != now[i]) {
				corners[i] = now[i];
				from_x = std::min(from_x, x);
				from_y = std::min(from_y, y);
				to_x = std::max(to_x, x);
				to_y = std::max(to_y, y);
			}
		}
	}
	if (to_x >= 0) {
		shape(std::max(from_x - 1, 0), std::max(from_y - 1, 0), std::min(to_x + 1, cells), std::min(to_y + 1, cells));
	}
}

// 1 for each cell that a building closes, and for each under water. What lay where a building stands
// now is gone.
void FluidCore::set_cells(const PackedByteArray &p_closed, const PackedByteArray &p_water) {
	ERR_FAIL_COND(size_t(p_closed.size()) != closed.size() || size_t(p_water.size()) != water.size());
	for (int cell = 0; cell < cells * cells; cell++) {
		if (closed[cell] == p_closed[cell] && water[cell] == p_water[cell]) {
			continue;
		}
		closed[cell] = p_closed[cell];
		water[cell] = p_water[cell];
		const int cx = cell % cells, cy = cell / cells;
		for (int y = 0; y < detail; y++) {
			for (int x = 0; x < detail; x++) {
				const int spot = (cy * detail + y + 1) * row + cx * detail + x + 1;
				solid[spot] = closed[cell];
				lake[spot] = water[cell];
				if (closed[cell]) {
					wet[spot] = Four{ 0, 0, 0, 0 };
				}
				wake(spot);
			}
		}
		// Its neighbors may lie in other tiles, and can flow here now.
		for (int y = -1; y <= detail; y += detail + 1) {
			for (int x = -1; x <= detail; x += detail + 1) {
				const int sx = std::clamp(cx * detail + x, 0, side - 1), sy = std::clamp(cy * detail + y, 0, side - 1);
				wake((sy + 1) * row + sx + 1);
			}
		}
		if (!closed[cell]) {
			walls[cell] = Four{ 0, 0, 0, 0 };
			walls_changed = true;
		}
	}
}

// Work out the heights of the spots of some cells.
void FluidCore::shape(int from_x, int from_y, int to_x, int to_y) {
	for (int y = from_y * detail; y < to_y * detail; y++) {
		for (int x = from_x * detail; x < to_x * detail; x++) {
			const float px = (x + 0.5f) / detail, py = (y + 0.5f) / detail;
			const int spot = (y + 1) * row + x + 1;
			base[spot] = height_at(px, py) + film * (soft_bump(x * 0.31f, y * 0.31f) * 2.2f + bump(x, y) * 0.5f);
			if (wet[spot][3] > film) {
				wake(spot);
			}
		}
	}
}

float FluidCore::height_at(float x, float z) const {
	x = std::clamp(x, 0.0f, cells - 0.001f);
	z = std::clamp(z, 0.0f, cells - 0.001f);
	const int cx = int(x), cz = int(z);
	const float fx = x - cx, fz = z - cz;
	const float *near = &corners[cz * (cells + 1) + cx];
	const float *far = near + cells + 1;
	const float a = near[0] + (near[1] - near[0]) * fx, b = far[0] + (far[1] - far[0]) * fx;
	return a + (b - a) * fz;
}

int FluidCore::spot_of(float x, float z) const {
	const int sx = std::clamp(int(x * detail), 0, side - 1), sy = std::clamp(int(z * detail), 0, side - 1);
	return (sy + 1) * row + sx + 1;
}

float FluidCore::chance() {
	luck ^= luck << 13;
	luck ^= luck >> 17;
	luck ^= luck << 5;
	return float(luck >> 8) * (1.0f / 16777216.0f);
}

// ---------------------------------------------------------------------------
// What comes in
// ---------------------------------------------------------------------------

void FluidCore::add_drop(const Drop &drop) {
	if (int(drops.size()) < most_drops) {
		drops.push_back(drop);
	} else {
		land(drop);   // nothing gets lost
	}
}

// Drops that all fly off at once, height included. spread is 0 for a line and 1 for all directions.
void FluidCore::spray(const Vector3 &from, const Vector3 &way, float speed, float spread, float amount, int count, float size, const Color &color) {
	if (count < 1 || side == 0) {
		return;
	}
	// Fewer and thicker ones when the air is full of them.
	const float room = 1.0f - float(drops.size()) / most_drops;
	const int made = std::max(1, int(std::ceil(count * std::min(1.0f, room * 1.6f))));
	size *= std::min(1.8f, std::cbrt(float(count) / made));
	for (int i = 0; i < made; i++) {
		const float fast = speed * (0.35f + 0.75f * chance());
		Drop drop;
		drop.x = from.x + around() * size;
		drop.y = from.y + around() * size;
		drop.z = from.z + around() * size;
		drop.vx = (way.x + around() * spread) * fast;
		drop.vy = (way.y + around() * spread * 0.8f + spread * 0.35f) * fast;
		drop.vz = (way.z + around() * spread) * fast;
		drop.amount = amount / made;
		const float roll = chance();
		drop.size = size * (0.45f + 1.1f * roll * roll);
		drop.age = 0.0f;
		drop.seed = chance();
		drop.r = color.r;
		drop.g = color.g;
		drop.b = color.b;
		drop.runs = false;
		add_drop(drop);
	}
}

// A jet that comes in beats, like out of a wound, and gets weaker. sinks is how far it comes down
// until it ends, because whoever it comes from falls over.
void FluidCore::spurt(const Vector3 &from, const Vector3 &way, float speed, float amount, float seconds, float size, float sinks, const Color &color) {
	if (side == 0 || amount <= 0.0f || seconds <= 0.0f) {
		return;
	}
	Spurt jet;
	jet.x = from.x;
	jet.y = from.y;
	jet.z = from.z;
	jet.wx = way.x;
	jet.wy = way.y;
	jet.wz = way.z;
	jet.speed = speed;
	jet.amount = amount;
	jet.seconds = seconds;
	jet.age = 0.0f;
	jet.due = 0.0f;
	jet.size = size;
	jet.sinks = sinks;
	jet.beat = chance() * 6.28f;
	jet.r = color.r;
	jet.g = color.g;
	jet.b = color.b;
	spurts.push_back(jet);
}

// Straight onto the ground, without anything that flies.
void FluidCore::spill(const Vector3 &at, float amount, float radius, const Color &color) {
	if (side == 0 || amount <= 0.0f) {
		return;
	}
	const int count = std::clamp(int(radius * radius * detail * detail * 2.0f), 1, 48);
	for (int i = 0; i < count; i++) {
		const float turned = chance() * 6.2832f, out = radius * std::sqrt(chance());
		const float x = at.x + std::cos(turned) * out, z = at.z + std::sin(turned) * out;
		if (on_map(x, z)) {
			add_to(spot_of(x, z), amount / count, color.r, color.g, color.b);
		}
	}
}

// Something blows up or stamps there: what lies around it flies up and outwards.
void FluidCore::burst(const Vector3 &at, float radius, float speed) {
	if (side == 0) {
		return;
	}
	const int from_x = std::max(int((at.x - radius) * detail), 0), to_x = std::min(int((at.x + radius) * detail), side - 1);
	const int from_y = std::max(int((at.z - radius) * detail), 0), to_y = std::min(int((at.z + radius) * detail), side - 1);
	for (int y = from_y; y <= to_y; y++) {
		for (int x = from_x; x <= to_x; x++) {
			const int spot = (y + 1) * row + x + 1;
			const float there = wet[spot][3];
			if (there < film * 0.4f) {
				continue;
			}
			const float dx = (x + 0.5f) / detail - at.x, dz = (y + 0.5f) / detail - at.z;
			const float away = std::sqrt(dx * dx + dz * dz);
			if (away > radius) {
				continue;
			}
			const float force = 1.0f - 0.7f * away / radius;
			// Deep pools give more drops, and a film hardly any.
			const int count = std::min(3, int(there / film * force * 0.8f + chance()));
			const float taken = thrown * force;
			if (count == 0 || int(drops.size()) + count > most_drops) {
				continue;
			}
			const Four all = wet[spot];
			wet[spot] = all * (1.0f - taken);
			wake(spot);
			for (int i = 0; i < count; i++) {
				Drop drop;
				const float fast = speed * force * (0.4f + 0.8f * chance());
				drop.x = at.x + dx;
				drop.z = at.z + dz;
				drop.y = base[spot] + there + 0.03f;
				drop.vx = (dx / (away + 0.1f) + around() * 0.4f) * fast * 0.8f;
				drop.vz = (dz / (away + 0.1f) + around() * 0.4f) * fast * 0.8f;
				drop.vy = fast * (0.7f + 0.6f * chance());
				drop.amount = all[3] * taken / count / (detail * detail);
				drop.size = 0.045f + 0.06f * chance() + std::min(there, 0.2f) * 0.25f;
				drop.age = 0.0f;
				drop.seed = chance();
				drop.r = all[0] / all[3];
				drop.g = all[1] / all[3];
				drop.b = all[2] / all[3];
				drop.runs = false;
				drops.push_back(drop);
			}
		}
	}
}

// Somebody walks through it, each at a spot and with a velocity. Only a pool splashes.
void FluidCore::stir(const PackedVector3Array &at, const PackedVector3Array &ways) {
	ERR_FAIL_COND(at.size() != ways.size());
	for (int i = 0; i < at.size(); i++) {
		const Vector3 foot = at[i], way = ways[i];
		if (side == 0 || !on_map(foot.x, foot.z)) {
			continue;
		}
		const int spot = spot_of(foot.x, foot.z);
		const Four all = wet[spot];
		if (all[3] < stirred || int(drops.size()) > most_drops * 3 / 4) {
			continue;
		}
		const int count = 1 + int(chance() * std::min(5.0f, all[3] / stirred));
		wet[spot] = all * 0.7f;
		wake(spot);
		for (int j = 0; j < count; j++) {
			Drop drop;
			drop.x = foot.x + around() * 0.1f;
			drop.z = foot.z + around() * 0.1f;
			drop.y = base[spot] + all[3] + 0.02f;
			drop.vx = way.x * 0.6f + around() * kicks * 0.5f;
			drop.vz = way.z * 0.6f + around() * kicks * 0.5f;
			drop.vy = kicks * (0.4f + 0.7f * chance());
			drop.amount = all[3] * 0.3f / count / (detail * detail);
			drop.size = 0.03f + 0.05f * chance();
			drop.age = 0.0f;
			drop.seed = chance();
			drop.r = all[0] / all[3];
			drop.g = all[1] / all[3];
			drop.b = all[2] / all[3];
			drop.runs = false;
			drops.push_back(drop);
		}
	}
}

// ---------------------------------------------------------------------------
// In the air
// ---------------------------------------------------------------------------

void FluidCore::step(float delta) {
	if (side == 0 || delta <= 0.0f) {
		return;
	}
	give(delta);
	fly(delta);
	since_flow += delta;
	since_dry += delta;
	int rounds = 0;
	while (since_flow >= flow_every && rounds < 2) {
		since_flow -= flow_every;
		flow();
		rounds++;
	}
	since_flow = std::min(since_flow, flow_every);
	if (since_dry >= 0.25f) {
		dry(since_dry);
		since_dry = 0.0f;
	}
}

// What comes out of the jets now.
void FluidCore::give(float delta) {
	size_t kept = 0;
	for (size_t i = 0; i < spurts.size(); i++) {
		Spurt jet = spurts[i];
		const float before = jet.age / jet.seconds;
		jet.age += delta;
		const float part = std::min(jet.age / jet.seconds, 1.0f);
		// All of it by the end, most of it early on.
		const auto done = [](float t) { return t * (2.0f - t); };
		const float amount = jet.amount * (done(part) - done(before));
		const float beat = 0.55f + 0.45f * std::sin(jet.beat + jet.age * 17.0f);
		const float force = jet.speed * (1.0f - 0.75f * part) * (0.45f + 0.55f * beat);
		jet.due += amount;
		// So many drops per second that they look like one string.
		const int count = std::max(1, int(110.0f * delta * (0.4f + beat) + chance()));
		const float sway = 0.22f * std::sin(jet.beat * 3.0f + jet.age * 6.0f);
		const Vector3 way(jet.wx - jet.wz * sway, jet.wy, jet.wz + jet.wx * sway);
		const Color color(jet.r, jet.g, jet.b);
		spray(Vector3(jet.x, jet.y - jet.sinks * part, jet.z), way, force, 0.10f, jet.due, count, jet.size * (1.0f - 0.4f * part), color);
		jet.due = 0.0f;
		if (part < 1.0f) {
			spurts[kept++] = jet;
		}
	}
	spurts.resize(kept);
}

void FluidCore::fly(float delta) {
	const float slows = std::max(0.0f, 1.0f - drag * delta);
	std::vector<Drop> crowns;
	size_t kept = 0;
	for (size_t i = 0; i < drops.size(); i++) {
		Drop drop = drops[i];
		drop.age += delta;
		if (!drop.runs) {
			drop.vy -= gravity * delta;
			drop.vx *= slows;
			drop.vz *= slows;
		}
		const float x = drop.x + drop.vx * delta, z = drop.z + drop.vz * delta;
		drop.y += drop.vy * delta;
		if (!on_map(x, z)) {
			continue;   // over the edge of the world
		}
		const int cell = int(z) * cells + int(x);
		const float ground = height_at(x, z);
		if (closed[cell] && !drop.runs) {
			if (drop.y < ground + wall_height) {
				// It sticks to the wall, leaves some there, and runs down.
				const float stays = drop.amount * wall_takes;
				walls[cell] += Four{ drop.r * stays, drop.g * stays, drop.b * stays, stays };
				walls_changed = true;
				drop.amount -= stays;
				if (closed[int(drop.z) * cells + int(drop.x)]) {
					continue;   // it came down on top of a building
				}
				drop.runs = true;
				drop.vx = drop.vz = 0.0f;
				drop.vy = -runs_down * (0.5f + drop.seed);
			}
		}
		if (!drop.runs) {
			drop.x = x;
			drop.z = z;
		}
		if (drop.y <= height_at(drop.x, drop.z) + 0.02f) {
			land(drop);
			const float fast = drop.vx * drop.vx + drop.vy * drop.vy + drop.vz * drop.vz;
			if (!drop.runs && drop.size > 0.05f && fast > 9.0f && chance() < 0.4f) {
				// A little crown jumps off it. It has nothing in it anymore.
				for (int j = 0; j < 2; j++) {
					Drop small = drop;
					small.amount = 0.0f;
					small.size = drop.size * (0.3f + 0.2f * chance());
					small.vx = drop.vx * 0.3f + around() * 1.4f;
					small.vz = drop.vz * 0.3f + around() * 1.4f;
					small.vy = 1.0f + 1.6f * chance();
					small.y = height_at(drop.x, drop.z) + 0.04f;
					small.age = 0.0f;
					crowns.push_back(small);
				}
			}
			continue;
		}
		drops[kept++] = drop;
	}
	drops.resize(kept);
	for (const Drop &drop : crowns) {
		if (int(drops.size()) < most_drops) {
			drops.push_back(drop);
		}
	}
}

void FluidCore::land(const Drop &drop) {
	if (drop.amount > 0.0f && on_map(drop.x, drop.z)) {
		add_to(spot_of(drop.x, drop.z), drop.amount, drop.r, drop.g, drop.b);
	}
}

// ---------------------------------------------------------------------------
// On the ground
// ---------------------------------------------------------------------------

// Amounts are volumes, in cubic cells, and the layer is as thick as they are high on one spot.
void FluidCore::add_to(int spot, float amount, float r, float g, float b) {
	if (solid[spot]) {
		return;
	}
	const float thick = amount * detail * detail;
	wet[spot] += Four{ r * thick, g * thick, b * thick, thick };
	wake(spot);
}

void FluidCore::wake(int spot) {
	const int tile = (spot / row - 1) / TILE * tiles + (spot % row - 1) / TILE;
	flowing[tile] = 1;
	damp[tile] = 1;
	outdated[tile] = 1;
	changed = true;
}

// What lies higher flows to what lies lower, but never all of it: a film stays.
inline void FluidCore::pour(int one, int other, float &moved) {
	float falls = base[one] + wet[one][3] - base[other] - wet[other][3];
	int from = one, to = other;
	if (falls < 0.0f) {
		falls = -falls;
		from = other;
		to = one;
	}
	const float all = wet[from][3];
	const float free = all - film;
	if (free <= 0.0f || falls <= holds || solid[to] || solid[from]) {
		return;
	}
	const float goes = std::min(pull * (falls - holds), share * free);
	const Four part = wet[from] * (goes / all);
	wet[from] -= part;
	wet[to] += part;
	moved = std::max(moved, goes);
}

void FluidCore::flow_tile(int tx, int ty, bool back) {
	float moved = 0.0f;
	float over_x = 0.0f, over_y = 0.0f;
	const int first = (ty * TILE + 1) * row + tx * TILE + 1;
	// Back and forth in turns, or it would flow better in one direction than in the other.
	for (int j = 0; j < TILE; j++) {
		const int start = first + (back ? TILE - 1 - j : j) * row;
		for (int i = 0; i < TILE; i++) {
			const int x = back ? TILE - 1 - i : i;
			const int spot = start + x;
			const float here = wet[spot][3];
			if (here > film || wet[spot + 1][3] > film) {
				pour(spot, spot + 1, x == TILE - 1 ? over_x : moved);
			}
			if (here > film || wet[spot + row][3] > film) {
				pour(spot, spot + row, (back ? TILE - 1 - j : j) == TILE - 1 ? over_y : moved);
			}
		}
	}
	const float least = film * 0.004f;
	const int tile = ty * tiles + tx;
	const auto stays_awake = [&](int which) {
		flowing_next[which] = 1;
		damp[which] = 1;
		outdated[which] = 1;
	};
	if (std::max(moved, std::max(over_x, over_y)) > least) {
		stays_awake(tile);
		// Those before it are in charge of the way from them to here.
		if (tx > 0) {
			flowing_next[tile - 1] = 1;
		}
		if (ty > 0) {
			flowing_next[tile - tiles] = 1;
		}
		changed = true;
	}
	if (over_x > least && tx + 1 < tiles) {
		stays_awake(tile + 1);
	}
	if (over_y > least && ty + 1 < tiles) {
		stays_awake(tile + tiles);
	}
}

void FluidCore::flow() {
	turn++;
	const bool back = turn % 2 == 0;
	// What landed in a tile can flow into the ones before it.
	for (int tile = 0; tile < tiles * tiles; tile++) {
		if (flowing[tile] == 1) {
			if (tile % tiles > 0) {
				flowing[tile - 1] = std::max<uint8_t>(flowing[tile - 1], 2);
			}
			if (tile >= tiles) {
				flowing[tile - tiles] = std::max<uint8_t>(flowing[tile - tiles], 2);
			}
		}
	}
	std::fill(flowing_next.begin(), flowing_next.end(), 0);
	for (int i = 0; i < tiles * tiles; i++) {
		const int tile = back ? tiles * tiles - 1 - i : i;
		if (flowing[tile]) {
			flow_tile(tile % tiles, tile / tiles, back);
		}
	}
	flowing.swap(flowing_next);
}

void FluidCore::dry(float delta) {
	const float less = dries * delta;
	const float kept = std::max(0.0f, 1.0f - soaks * delta);
	const float left = std::max(0.0f, 1.0f - thins * delta);
	for (int tile = 0; tile < tiles * tiles; tile++) {
		if (!damp[tile]) {
			continue;
		}
		bool any = false;
		const int first = (tile / tiles * TILE + 1) * row + tile % tiles * TILE + 1;
		for (int y = 0; y < TILE; y++) {
			for (int x = 0; x < TILE; x++) {
				Four &spot = wet[first + y * row + x];
				const float now = spot[3];
				if (now <= 0.0f) {
					continue;
				}
				const float after = lake[first + y * row + x] ? now * left - less : now * kept - less;
				if (after <= NOTHING) {
					spot = Four{ 0, 0, 0, 0 };
				} else {
					spot *= after / now;
					any = true;
				}
			}
		}
		damp[tile] = any;
		outdated[tile] = 1;
		changed = true;
	}
	const float wall_less = wall_dries * delta;
	for (Four &wall : walls) {
		if (wall[3] > 0.0f) {
			wall = wall[3] <= wall_less ? Four{ 0, 0, 0, 0 } : wall * ((wall[3] - wall_less) / wall[3]);
			walls_changed = true;
		}
	}
}

// ---------------------------------------------------------------------------
// The picture
// ---------------------------------------------------------------------------

bool FluidCore::has_changed() {
	const bool result = changed || walls_changed;
	changed = false;
	return result;
}

// Alpha is the square root of how thick it is, as a share of the deepest, and the color is multiplied
// with that. So one can blend spots without dark edges.
static inline void put(uint8_t *to, float r, float g, float b, float thick, float deepest) {
	if (thick <= 0.0f) {
		to[0] = to[1] = to[2] = to[3] = 0;
		return;
	}
	const float alpha = std::sqrt(std::min(thick / deepest, 1.0f)) * 255.0f;
	const float each = alpha / thick;
	to[0] = uint8_t(std::min(r * each, 255.0f) + 0.5f);
	to[1] = uint8_t(std::min(g * each, 255.0f) + 0.5f);
	to[2] = uint8_t(std::min(b * each, 255.0f) + 0.5f);
	to[3] = uint8_t(alpha + 0.5f);
}

PackedByteArray FluidCore::ground_picture() {
	for (int tile = 0; tile < tiles * tiles; tile++) {
		if (!outdated[tile]) {
			continue;
		}
		outdated[tile] = 0;
		const int from_x = tile % tiles * TILE, from_y = tile / tiles * TILE;
		for (int y = from_y; y < from_y + TILE; y++) {
			for (int x = from_x; x < from_x + TILE; x++) {
				const Four spot = wet[(y + 1) * row + x + 1];
				put(&image[(y * side + x) * 4], spot[0], spot[1], spot[2], spot[3], deepest);
			}
		}
	}
	PackedByteArray result;
	result.resize(image.size());
	memcpy(result.ptrw(), image.data(), image.size());
	return result;
}

PackedByteArray FluidCore::wall_picture() {
	if (walls_changed) {
		walls_changed = false;
		for (int cell = 0; cell < cells * cells; cell++) {
			const Four wall = walls[cell];
			put(&wall_image[cell * 4], wall[0], wall[1], wall[2], wall[3], deepest);
		}
	}
	PackedByteArray result;
	result.resize(wall_image.size());
	memcpy(result.ptrw(), wall_image.data(), wall_image.size());
	return result;
}

// The numbers of all drops in an area of the ground, 16 for each, as drop.gdshader reads them: the
// velocity, the size, a random number and the age, in the columns of a transform, and the color.
PackedFloat32Array FluidCore::drops_in(const Rect2 &area, int room) {
	PackedFloat32Array result;
	result.resize(room * 16);
	float *out = result.ptrw();
	shown = 0;
	for (const Drop &drop : drops) {
		if (shown >= room) {
			break;
		}
		if (!area.has_point(Vector2(drop.x, drop.z))) {
			continue;
		}
		float *to = out + shown * 16;
		shown++;
		to[0] = drop.vx;
		to[4] = drop.vy;
		to[8] = drop.vz;
		to[1] = drop.size;
		to[5] = drop.seed;
		to[9] = drop.age;
		to[2] = drop.runs ? 1.0f : 0.0f;
		to[6] = 0.0f;
		to[10] = 0.0f;
		to[3] = drop.x;
		to[7] = drop.y;
		to[11] = drop.z;
		to[12] = drop.r;
		to[13] = drop.g;
		to[14] = drop.b;
		to[15] = 1.0f;
	}
	memset(out + shown * 16, 0, size_t(room - shown) * 16 * sizeof(float));
	return result;
}

float FluidCore::amount_at(const Vector3 &at) const {
	return side == 0 || !on_map(at.x, at.z) ? 0.0f : wet[spot_of(at.x, at.z)][3];
}

double FluidCore::total() const {
	double result = 0.0;
	for (const Four &spot : wet) {
		result += spot[3];
	}
	result /= detail * detail;
	for (const Four &wall : walls) {
		result += wall[3];
	}
	for (const Drop &drop : drops) {
		result += drop.amount;
	}
	for (const Spurt &jet : spurts) {
		const float part = jet.age / jet.seconds;
		result += jet.amount * (1.0f - part * (2.0f - part));
	}
	return result;
}

float FluidCore::busy_share() const {
	int busy = 0;
	for (const uint8_t tile : flowing) {
		busy += tile != 0;
	}
	return float(busy) / (tiles * tiles);
}

} // namespace quadrillions
