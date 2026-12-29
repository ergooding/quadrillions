/* Quadrillions doesn't use joysticks, but Godot 4.3 asks Windows (DirectInput) for them as it
 * starts. Windows then asks every USB device for its name, and with one that doesn't answer,
 * such as some Corsair keyboards, that takes about 40 seconds. This stands next to the game,
 * is loaded by it alone, and says that there is no DirectInput. For playing from the source,
 * skip_joystick_search.ps1 does the same. */
#include <windows.h>

__declspec(dllexport) HRESULT WINAPI DirectInput8Create(
		HINSTANCE instance, DWORD version, const void *type, void **out, void *outer) {
	if (out)
		*out = NULL;
	return E_NOTIMPL;
}

BOOL WINAPI DllMain(HINSTANCE instance, DWORD reason, void *reserved) {
	return TRUE;
}
