#ifndef OTO_META_H
#define OTO_META_H

// Oto Sanayi's Meta (Facebook) SDK bridge: app events for Meta ads measurement, through the SDK's Objective-C API
// (oto_meta.mm). GDScript side: autoload/meta_sink.gd (MetaSink, owned by Analytics).

#include "core/object/class_db.h"

class OtoSanayiMeta : public Object {
	GDCLASS(OtoSanayiMeta, Object);

protected:
	static void _bind_methods();

public:
	bool start(String p_app_id, String p_client_token, String p_display_name);
	bool is_started();
	void activate();
	void log_event(String p_name, Dictionary p_params);
	void log_purchase(double p_amount, String p_currency, Dictionary p_params);
};

#endif // OTO_META_H
