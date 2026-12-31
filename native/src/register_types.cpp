// Tells Godot which classes there are.
#include "flight.h"
#include "flood.h"
#include "flow_core.h"
#include "fluid_core.h"
#include "ground_mesher.h"
#include "swarm.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void start(ModuleInitializationLevel level) {
	if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		GDREGISTER_CLASS(quadrillions::FlightCore);
		GDREGISTER_CLASS(quadrillions::WeaponCore);
		GDREGISTER_CLASS(quadrillions::SwarmBody);
		GDREGISTER_CLASS(quadrillions::Swarm);
		GDREGISTER_CLASS(quadrillions::Flood);
		GDREGISTER_CLASS(quadrillions::FlowCore);
		GDREGISTER_CLASS(quadrillions::FluidCore);
		GDREGISTER_CLASS(quadrillions::GroundMesher);
	}
}

static void stop(ModuleInitializationLevel level) {
	if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		quadrillions::FlightCore::forget();
	}
}

extern "C" GDExtensionBool GDE_EXPORT quadrillions_init(
		GDExtensionInterfaceGetProcAddress get_proc_address, GDExtensionClassLibraryPtr library,
		GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
	init.register_initializer(start);
	init.register_terminator(stop);
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
