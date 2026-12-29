// GroundMesher: the mesh of the ground, with many points only where the ground isn't level.
// scripts/map/ground_field.gd uses it.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

#include <vector>

namespace quadrillions {

class GroundMesher : public godot::RefCounted {
	GDCLASS(GroundMesher, godot::RefCounted)

public:
	void setup(int size, int tile, int detail, const godot::PackedByteArray &uneven);
	godot::PackedInt32Array take(const godot::PackedFloat32Array &heights);
	godot::Array mesh_of(int tile) const;

protected:
	static void _bind_methods();

private:
	int size = 0, tile = 1, detail = 1;
	std::vector<uint8_t> always_fine, fine;
	std::vector<uint8_t> has_mesh;

	bool is_fine(int x, int y) const;
};

} // namespace quadrillions
