#ifndef BUBBLE_REEF_NATIVE_H
#define BUBBLE_REEF_NATIVE_H

// Oto Sanayi's own iOS plugin (v1.1): App Tracking Transparency, the Apple Ads AdServices attribution token,
// alternate app icons and whether GoogleService-Info.plist was bundled. v1.2: the StoreKit rating request and
// Declared Age Range (age_range.swift). v1.2.4: the day-1 return local notification (UserNotifications).
// GDScript side: scripts/autoload/native.gd.

#include "core/object/class_db.h"

class OtoSanayiNative : public Object {
	GDCLASS(OtoSanayiNative, Object);

	static OtoSanayiNative *instance;

protected:
	static void _bind_methods();

public:
	static OtoSanayiNative *get_singleton();

	bool has_firebase_config();
	bool is_testflight();
	void enable_analytics_debug_mode();
	String attribution_token();
	String tracking_status();
	void request_tracking();
	bool supports_alternate_icons();
	void set_alternate_icon(String p_name);
	String current_alternate_icon();
	void request_review();
	bool age_range_supported();
	void request_age_range(int p_gate1, int p_gate2, int p_gate3);
	void notif_status();
	void notif_request();
	void notif_schedule(String p_id, String p_title, String p_body, int p_seconds);
	void notif_cancel(String p_id);
	Dictionary notif_take_open();

	void emit_tracking_result(String p_status);
	void emit_icon_changed(bool p_ok, String p_name);
	void emit_age_range_result(Dictionary p_result);
	void emit_notif_status(String p_status);
	void emit_notif_permission(String p_status, bool p_prompted);

	OtoSanayiNative();
	~OtoSanayiNative();
};

#endif // BUBBLE_REEF_NATIVE_H
