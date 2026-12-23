#import "godotx_firebase_remote_config.h"
#import <Foundation/Foundation.h>

@import FirebaseCore;
@import FirebaseRemoteConfig;

GodotxFirebaseRemoteConfig *GodotxFirebaseRemoteConfig::instance = nullptr;

static NSString *to_ns(const String &s) {
	return [NSString stringWithUTF8String:s.utf8().get_data()];
}

// Remote Config needs FIRApp configured (GodotxFirebaseCore.initialize, only when GoogleService-Info.plist is bundled)
static FIRRemoteConfig *rc() {
	if ([FIRApp defaultApp] == nil) {
		return nil;
	}
	return [FIRRemoteConfig remoteConfig];
}

void GodotxFirebaseRemoteConfig::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_defaults", "defaults"), &GodotxFirebaseRemoteConfig::set_defaults);
	ClassDB::bind_method(D_METHOD("fetch_and_activate"), &GodotxFirebaseRemoteConfig::fetch_and_activate);
	ClassDB::bind_method(D_METHOD("get_string", "key"), &GodotxFirebaseRemoteConfig::get_string);
	ClassDB::bind_method(D_METHOD("get_bool", "key"), &GodotxFirebaseRemoteConfig::get_bool);
	ClassDB::bind_method(D_METHOD("get_int", "key"), &GodotxFirebaseRemoteConfig::get_int);

	// status: success | cached | throttled | failure (gtm/events_schema.json rc_activated.fetch_status)
	ADD_SIGNAL(MethodInfo("fetch_completed", PropertyInfo(Variant::STRING, "status")));
}

GodotxFirebaseRemoteConfig *GodotxFirebaseRemoteConfig::get_singleton() {
	return instance;
}

void GodotxFirebaseRemoteConfig::set_defaults(Dictionary p_defaults) {
	FIRRemoteConfig *config = rc();
	if (config == nil) {
		return;
	}
	NSMutableDictionary *map = [NSMutableDictionary dictionary];
	Array keys = p_defaults.keys();
	for (int i = 0; i < keys.size(); i++) {
		String key = keys[i];
		Variant v = p_defaults[key];
		NSString *k = to_ns(key);
		switch (v.get_type()) {
			case Variant::BOOL:
				map[k] = @((bool)v);
				break;
			case Variant::INT:
				map[k] = @((int64_t)v);
				break;
			case Variant::FLOAT:
				map[k] = @((double)v);
				break;
			default:
				map[k] = to_ns(String(v));
				break;
		}
	}
	[config setDefaults:map];
#ifdef DEBUG_ENABLED
	FIRRemoteConfigSettings *settings = [[FIRRemoteConfigSettings alloc] init];
	settings.minimumFetchInterval = 0; // debug builds: every launch fetches (QA)
	config.configSettings = settings;
#endif
}

void GodotxFirebaseRemoteConfig::emit_fetch_completed(String p_status) {
	emit_signal("fetch_completed", p_status);
}

void GodotxFirebaseRemoteConfig::fetch_and_activate() {
	FIRRemoteConfig *config = rc();
	if (config == nil) {
		dispatch_async(dispatch_get_main_queue(), ^{
			if (GodotxFirebaseRemoteConfig::get_singleton()) {
				GodotxFirebaseRemoteConfig::get_singleton()->emit_fetch_completed("failure");
			}
		});
		return;
	}
	[config fetchAndActivateWithCompletionHandler:^(FIRRemoteConfigFetchAndActivateStatus status, NSError *error) {
		String result = "failure";
		if (status == FIRRemoteConfigFetchAndActivateStatusSuccessFetchedFromRemote) {
			result = "success";
		} else if (status == FIRRemoteConfigFetchAndActivateStatusSuccessUsingPreFetchedData) {
			result = "cached";
		} else if (error != nil && error.code == FIRRemoteConfigErrorThrottled) {
			result = "throttled";
		}
		if (error != nil) {
			NSLog(@"[GodotxFirebaseRemoteConfig] fetch: %@", error);
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			if (GodotxFirebaseRemoteConfig::get_singleton()) {
				GodotxFirebaseRemoteConfig::get_singleton()->emit_fetch_completed(result);
			}
		});
	}];
}

String GodotxFirebaseRemoteConfig::get_string(String p_key) {
	FIRRemoteConfig *config = rc();
	if (config == nil) {
		return String();
	}
	NSString *v = [config configValueForKey:to_ns(p_key)].stringValue;
	return v == nil ? String() : String::utf8(v.UTF8String);
}

bool GodotxFirebaseRemoteConfig::get_bool(String p_key) {
	FIRRemoteConfig *config = rc();
	return config != nil && [config configValueForKey:to_ns(p_key)].boolValue;
}

int64_t GodotxFirebaseRemoteConfig::get_int(String p_key) {
	FIRRemoteConfig *config = rc();
	if (config == nil) {
		return 0;
	}
	return [config configValueForKey:to_ns(p_key)].numberValue.longLongValue;
}

GodotxFirebaseRemoteConfig::GodotxFirebaseRemoteConfig() {
	ERR_FAIL_COND(instance != nullptr);
	instance = this;
}

GodotxFirebaseRemoteConfig::~GodotxFirebaseRemoteConfig() {
	if (instance == this) {
		instance = nullptr;
	}
}
