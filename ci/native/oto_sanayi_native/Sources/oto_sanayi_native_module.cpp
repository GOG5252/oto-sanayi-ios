#include "oto_sanayi_native_module.h"
#include "oto_sanayi_native.h"

#include "core/config/engine.h"
#include "core/object/class_db.h"

static OtoSanayiNative *oto_sanayi_native = nullptr;

void initialize_oto_sanayi_native_module() {
	GDREGISTER_CLASS(OtoSanayiNative);
	oto_sanayi_native = memnew(OtoSanayiNative);
	Engine::get_singleton()->add_singleton(Engine::Singleton("OtoSanayiNative", oto_sanayi_native));
}

void uninitialize_oto_sanayi_native_module() {
	if (oto_sanayi_native) {
		memdelete(oto_sanayi_native);
		oto_sanayi_native = nullptr;
	}
}
