// What the classes share that keep the numbers of one thing for GDScript and C++ alike.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector3.hpp>

// A variable that is a property in GDScript too: FIELD in the class, BIND_FIELD in _bind_methods.
#define FIELD(type, name, start)                 \
	type name = start;                           \
	void set_##name(type value) { name = value; } \
	type get_##name() const { return name; }

#define BIND_FIELD(cls, variant, name)                                              \
	godot::ClassDB::bind_method(godot::D_METHOD("set_" #name, "value"), &cls::set_##name); \
	godot::ClassDB::bind_method(godot::D_METHOD("get_" #name), &cls::get_##name);          \
	ADD_PROPERTY(godot::PropertyInfo(godot::Variant::variant, #name), "set_" #name, "get_" #name);

namespace quadrillions {

using godot::Vector2;
using godot::Vector3;

// The height of the ground at a spot, from the heights of all corners of size by size cells. The
// same as Terrain._height_in.
double height_in(const float *heights, int size, double x, double y);

// A step of a distance from one spot towards another.
Vector3 moved_toward(const Vector3 &from, const Vector3 &to, double distance);

} // namespace quadrillions
