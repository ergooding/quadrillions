// Flood: spreads out over the cells one can walk on until it comes to something that is wanted.
// scripts/units/gathering.gd uses it to find deposits.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/rect2i.hpp>

namespace quadrillions {

class Flood : public godot::RefCounted {
	GDCLASS(Flood, godot::RefCounted)

public:
	static godot::PackedInt32Array nearest(
			int size, const godot::PackedByteArray &closed, const godot::PackedInt32Array &occupied,
			const godot::PackedByteArray &wanted, const godot::PackedInt32Array &taken,
			const godot::PackedInt32Array &starts, const godot::Rect2i &left_out,
			const godot::PackedInt32Array &rides, const godot::PackedInt32Array &costs);

protected:
	static void _bind_methods();
};

} // namespace quadrillions
