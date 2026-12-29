#include "flood.h"

#include <godot_cpp/core/class_db.hpp>

#include <unordered_map>
#include <vector>

using namespace godot;

namespace quadrillions {

void Flood::_bind_methods() {
	ClassDB::bind_static_method(
			"Flood", D_METHOD("nearest", "size", "closed", "occupied", "wanted", "taken", "starts", "left_out", "rides", "costs"), &Flood::nearest);
}

// Cells are numbers, row by row. closed has a 1 for every cell one can't walk on (or is empty), and
// wanted for every one to look for, which only has to be beside where one can walk. occupied cells
// are neither, taken ones not wanted, and nothing in left_out is walked on or found. rides are pairs of cells that an elevator joins. costs says how far it is to a cell
// beside, to one across the corner, and for a ride.
//
// Returns the wanted cell, the one beside it to stand on and how far that is, or nothing.
PackedInt32Array Flood::nearest(
		int size, const PackedByteArray &closed, const PackedInt32Array &occupied,
		const PackedByteArray &wanted_cells, const PackedInt32Array &taken, const PackedInt32Array &starts, const Rect2i &left_out, const PackedInt32Array &ride_cells,
		const PackedInt32Array &costs) {
	PackedInt32Array result;
	ERR_FAIL_COND_V(size < 1 || (!closed.is_empty() && closed.size() != size * size) || wanted_cells.size() != size * size || costs.size() != 3, result);
	std::vector<uint8_t> open(size * size, 1);
	std::vector<uint8_t> wanted(wanted_cells.ptr(), wanted_cells.ptr() + size * size);
	for (int i = 0; i < closed.size(); i++) {
		open[i] = closed[i] == 0;
	}
	for (int i = 0; i < occupied.size(); i++) {
		ERR_FAIL_INDEX_V(occupied[i], size * size, result);
		open[occupied[i]] = 0;
		wanted[occupied[i]] = 0;
	}
	for (int i = 0; i < taken.size(); i++) {
		ERR_FAIL_INDEX_V(taken[i], size * size, result);
		wanted[taken[i]] = 0;
	}
	const int straight = costs[0], diagonal = costs[1], ride = costs[2];
	ERR_FAIL_COND_V(straight < 1 || diagonal < 1 || ride < straight || ride < diagonal, result);
	std::unordered_map<int, int> rides;
	for (int i = 0; i + 1 < ride_cells.size(); i += 2) {
		rides[ride_cells[i]] = ride_cells[i + 1];
		rides[ride_cells[i + 1]] = ride_cells[i];
	}
	std::vector<uint8_t> seen(size * size, 0);
	// The cells to look at next, by how far they are, in turns.
	std::vector<std::vector<int>> rounds(ride + 1);
	rounds[0].assign(starts.ptr(), starts.ptr() + starts.size());
	const int sides_x[4] = { -1, 1, 0, 0 }, sides_y[4] = { 0, 0, -1, 1 };
	const auto is_left_out = [&](int x, int y) { return left_out.has_point(Vector2i(x, y)); };
	const auto is_open = [&](int x, int y) { return x >= 0 && y >= 0 && x < size && y < size && open[y * size + x] != 0; };
	int empty_rounds = 0;
	for (int walked = 0; empty_rounds < int(rounds.size()); walked++) {
		std::vector<int> cells;
		cells.swap(rounds[walked % rounds.size()]);
		empty_rounds = cells.empty() ? empty_rounds + 1 : 0;
		for (const int cell : cells) {
			if (cell < 0 || cell >= size * size || seen[cell] || !open[cell]) {
				continue;
			}
			const int x = cell % size, y = cell / size;
			if (is_left_out(x, y)) {
				continue;
			}
			seen[cell] = 1;
			const auto found = rides.find(cell);
			if (found != rides.end()) {
				rounds[(walked + ride) % rounds.size()].push_back(found->second);
			}
			bool goes_on[4] = { false, false, false, false };
			for (int i = 0; i < 4; i++) {
				const int to_x = x + sides_x[i], to_y = y + sides_y[i];
				if (to_x < 0 || to_y < 0 || to_x >= size || to_y >= size || is_left_out(to_x, to_y)) {
					continue;
				}
				const int next = to_y * size + to_x;
				if (wanted[next]) {
					result.push_back(next);
					result.push_back(cell);
					result.push_back(walked);
					return result;
				}
				goes_on[i] = open[next] != 0;
				if (goes_on[i] && !seen[next]) {
					rounds[(walked + straight) % rounds.size()].push_back(next);
				}
			}
			for (int i = 0; i < 2; i++) {
				for (int j = 2; j < 4; j++) {
					const int to_x = x + sides_x[i], to_y = y + sides_y[j];
					if (goes_on[i] && goes_on[j] && is_open(to_x, to_y) && !seen[to_y * size + to_x]) {
						rounds[(walked + diagonal) % rounds.size()].push_back(to_y * size + to_x);
					}
				}
			}
		}
	}
	return result;
}

} // namespace quadrillions
