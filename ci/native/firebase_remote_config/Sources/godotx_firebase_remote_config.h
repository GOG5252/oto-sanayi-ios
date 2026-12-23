#ifndef GODOTX_FIREBASE_REMOTE_CONFIG_H
#define GODOTX_FIREBASE_REMOTE_CONFIG_H

// Firebase Remote Config for Bubble Reef v1.1, written in the style of the GodotX Firebase modules (MIT,
// github.com/godot-x/firebase), which ship Core/Analytics/Crashlytics/Messaging but no Remote Config.
// GDScript side: scripts/autoload/remote_cfg.gd.

#include "core/object/class_db.h"

class GodotxFirebaseRemoteConfig : public Object {
	GDCLASS(GodotxFirebaseRemoteConfig, Object);

	static GodotxFirebaseRemoteConfig *instance;

protected:
	static void _bind_methods();

public:
	static GodotxFirebaseRemoteConfig *get_singleton();

	void set_defaults(Dictionary p_defaults);
	void fetch_and_activate();
	String get_string(String p_key);
	bool get_bool(String p_key);
	int64_t get_int(String p_key);

	void emit_fetch_completed(String p_status);

	GodotxFirebaseRemoteConfig();
	~GodotxFirebaseRemoteConfig();
};

#endif // GODOTX_FIREBASE_REMOTE_CONFIG_H
