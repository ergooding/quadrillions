#include "ground_mesher.h"

#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

#include <algorithm>

using namespace godot;

namespace quadrillions {

void GroundMesher::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "size", "tile", "detail", "uneven"), &GroundMesher::setup);
	ClassDB::bind_method(D_METHOD("take", "heights"), &GroundMesher::take);
	ClassDB::bind_method(D_METHOD("mesh_of", "tile"), &GroundMesher::mesh_of);
}

// size is how many cells the map has along each side, and tile how many a tile has. detail is how
// many points there are along a cell that isn't level. uneven has a 1 for every cell that isn't
// level whatever the heights say.
void GroundMesher::setup(int p_size, int p_tile, int p_detail, const PackedByteArray &uneven) {
	ERR_FAIL_COND(p_tile < 1 || p_detail < 2 || p_detail % 2 != 0 || p_size % p_tile != 0 || uneven.size() != p_size * p_size);
	size = p_size;
	tile = p_tile;
	detail = p_detail;
	always_fine.assign(uneven.ptr(), uneven.ptr() + uneven.size());
	fine.assign(size * size, 0);
	const int across = size / tile;
	has_mesh.assign(across * across, 0);
}

// Take on the heights of all corners. Returns the numbers of the tiles that need another mesh.
PackedInt32Array GroundMesher::take(const PackedFloat32Array &heights) {
	PackedInt32Array result;
	const int row = size + 1, across = size / tile;
	ERR_FAIL_COND_V(size == 0 || heights.size() != row * row, result);
	const float *at = heights.ptr();
	std::vector<uint8_t> changed(across * across, 0);
	for (size_t i = 0; i < changed.size(); i++) {
		changed[i] = !has_mesh[i];
	}
	for (int y = 0; y < size; y++) {
		for (int x = 0; x < size; x++) {
			const int i = y * size + x, corner = y * row + x;
			const float height = at[corner];
			const uint8_t now = always_fine[i] || height != at[corner + 1] || height != at[corner + row] || height != at[corner + row + 1];
			if (now == fine[i]) {
				continue;
			}
			fine[i] = now;
			// The cells beside it join their edge to it.
			for (const auto &[to_x, to_y] : { std::pair{ x, y }, { x - 1, y }, { x + 1, y }, { x, y - 1 }, { x, y + 1 } }) {
				if (to_x >= 0 && to_y >= 0 && to_x < size && to_y < size) {
					changed[to_y / tile * across + to_x / tile] = 1;
				}
			}
		}
	}
	for (int i = 0; i < int(changed.size()); i++) {
		if (changed[i]) {
			result.push_back(i);
			has_mesh[i] = 1;
		}
	}
	return result;
}

bool GroundMesher::is_fine(int x, int y) const {
	// The strips along the edge of the map have all points.
	return x < 0 || y < 0 || x >= size || y >= size || fine[y * size + x] != 0;
}

// The arrays of a tile's mesh, flat and around its middle. A level cell is two triangles. Where it
// touches one that isn't, it has the same points along that edge, so that no gap opens between them.
Array GroundMesher::mesh_of(int number) const {
	Array arrays;
	const int across = size / tile;
	ERR_FAIL_INDEX_V(number, across * across, arrays);
	const int left = number % across * tile, top = number / across * tile;
	const int row = tile * detail + 1;
	std::vector<int> numbers(row * row, -1);
	std::vector<Vector3> points;
	std::vector<int32_t> triangles;
	// x and y count the points of the finest mesh.
	const auto point = [&](int x, int y) {
		int &known = numbers[y * row + x];
		if (known < 0) {
			known = int(points.size());
			points.push_back(Vector3(float(x) / detail - tile * 0.5f, 0.0f, float(y) / detail - tile * 0.5f));
		}
		return known;
	};
	const auto triangle = [&](int a, int b, int c) {
		triangles.insert(triangles.end(), { a, b, c });
	};
	const auto square = [&](int x, int y, int side) {
		const int a = point(x, y), b = point(x + side, y), c = point(x, y + side), d = point(x + side, y + side);
		// Split the same way as a PlaneMesh.
		triangle(a, b, c);
		triangle(b, d, c);
	};
	for (int y = 0; y < tile; y++) {
		for (int x = 0; x < tile; x++) {
			const int cell_x = left + x, cell_y = top + y;
			const int from_x = x * detail, from_y = y * detail;
			if (is_fine(cell_x, cell_y)) {
				for (int i = 0; i < detail * detail; i++) {
					square(from_x + i % detail, from_y + i / detail, 1);
				}
				continue;
			}
			const bool above = is_fine(cell_x, cell_y - 1), below = is_fine(cell_x, cell_y + 1);
			const bool before = is_fine(cell_x - 1, cell_y), after = is_fine(cell_x + 1, cell_y);
			if (!above && !below && !before && !after) {
				square(from_x, from_y, detail);
				continue;
			}
			// A fan around the middle, clockwise as seen from above.
			const int middle = point(from_x + detail / 2, from_y + detail / 2);
			const auto side = [&](bool is_split, int start_x, int start_y, int way_x, int way_y) {
				const int step = is_split ? 1 : detail;
				for (int i = 0; i < detail; i += step) {
					triangle(middle, point(start_x + way_x * i, start_y + way_y * i),
							point(start_x + way_x * (i + step), start_y + way_y * (i + step)));
				}
			};
			side(above, from_x, from_y, 1, 0);
			side(after, from_x + detail, from_y, 0, 1);
			side(below, from_x + detail, from_y + detail, -1, 0);
			side(before, from_x, from_y + detail, 0, -1);
		}
	}
	PackedVector3Array vertices;
	vertices.resize(int64_t(points.size()));
	std::copy(points.begin(), points.end(), vertices.ptrw());
	PackedVector3Array normals;
	normals.resize(int64_t(points.size()));
	normals.fill(Vector3(0.0f, 1.0f, 0.0f));
	PackedInt32Array indices;
	indices.resize(int64_t(triangles.size()));
	std::copy(triangles.begin(), triangles.end(), indices.ptrw());
	arrays.resize(Mesh::ARRAY_MAX);
	arrays[Mesh::ARRAY_VERTEX] = vertices;
	arrays[Mesh::ARRAY_NORMAL] = normals;
	arrays[Mesh::ARRAY_INDEX] = indices;
	return arrays;
}

} // namespace quadrillions
