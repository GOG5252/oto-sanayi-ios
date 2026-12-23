#include "oto_meta_module.h"
#include "oto_meta.h"

#include "core/config/engine.h"
#include "core/object/class_db.h"

static OtoSanayiMeta *oto_meta = nullptr;

void initialize_oto_meta_module() {
	GDREGISTER_CLASS(OtoSanayiMeta);
	oto_meta = memnew(OtoSanayiMeta);
	Engine::get_singleton()->add_singleton(Engine::Singleton("OtoSanayiMeta", oto_meta));
}

void uninitialize_oto_meta_module() {
	if (oto_meta) {
		memdelete(oto_meta);
		oto_meta = nullptr;
	}
}
