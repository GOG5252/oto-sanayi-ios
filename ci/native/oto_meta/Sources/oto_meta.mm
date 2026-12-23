#import "oto_meta.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
// FBSDKCoreKit-Swift.h names these frameworks' protocols; without Clang modules in Objective-C++ they come in by hand.
#import <SafariServices/SafariServices.h>
#import <AuthenticationServices/AuthenticationServices.h>
#import <StoreKit/StoreKit.h>
#import <AdSupport/AdSupport.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <FBSDKCoreKit/FBSDKCoreKit.h>
#if __has_include(<FBSDKCoreKit/FBSDKCoreKit-Swift.h>)
#import <FBSDKCoreKit/FBSDKCoreKit-Swift.h>
#endif

// Meta (Facebook) SDK app events for Meta ads measurement: installs, app opens, the tutorial, levels and purchases.
// The SDK reads App Tracking Transparency itself: without ATT permission it sends no IDFA and Meta measures with
// Aggregated Event Measurement. Automatic event logging is off, so only what the game sends goes out (GDScript
// MetaSink, under the same analytics consent as Firebase and PostHog). Objective-C API only (see project.yml).

static bool meta_started = false;

static NSString *to_ns(const String &s) {
	return [NSString stringWithUTF8String:s.utf8().get_data()];
}

// Godot Dictionary -> NSDictionary of strings and numbers (the only value types Meta app events take).
static NSDictionary *to_ns_dict(const Dictionary &d) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	Array keys = d.keys();
	for (int i = 0; i < keys.size(); i++) {
		Variant v = d[keys[i]];
		NSString *k = to_ns(String(keys[i]));
		switch (v.get_type()) {
			case Variant::INT:
				out[k] = [NSNumber numberWithLongLong:(int64_t)v];
				break;
			case Variant::FLOAT:
				out[k] = [NSNumber numberWithDouble:(double)v];
				break;
			case Variant::BOOL:
				out[k] = [NSNumber numberWithInt:((bool)v ? 1 : 0)];
				break;
			default:
				out[k] = to_ns(String(v));
		}
	}
	return out;
}

void OtoSanayiMeta::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start", "app_id", "client_token", "display_name"), &OtoSanayiMeta::start);
	ClassDB::bind_method(D_METHOD("is_started"), &OtoSanayiMeta::is_started);
	ClassDB::bind_method(D_METHOD("activate"), &OtoSanayiMeta::activate);
	ClassDB::bind_method(D_METHOD("log_event", "name", "params"), &OtoSanayiMeta::log_event);
	ClassDB::bind_method(D_METHOD("log_purchase", "amount", "currency", "params"), &OtoSanayiMeta::log_purchase);
}

// Configures the SDK from the game's build_config (app id and client token are public client values) and logs the
// first app open. False when the ids are empty.
bool OtoSanayiMeta::start(String p_app_id, String p_client_token, String p_display_name) {
	if (meta_started) {
		return true;
	}
	if (p_app_id.is_empty() || p_client_token.is_empty()) {
		return false;
	}
	FBSDKSettings *s = FBSDKSettings.sharedSettings;
	s.appID = to_ns(p_app_id);
	s.clientToken = to_ns(p_client_token);
	s.displayName = to_ns(p_display_name);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
	// Deprecated in favour of the Info.plist key, still honoured: the game logs its own fixed event list.
	s.autoLogAppEventsEnabled = NO;
#pragma clang diagnostic pop
	[FBSDKApplicationDelegate.sharedInstance application:UIApplication.sharedApplication didFinishLaunchingWithOptions:nil];
	meta_started = true;
	[FBSDKAppEvents.shared activateApp];
	return true;
}

bool OtoSanayiMeta::is_started() {
	return meta_started;
}

// App back in front (automatic logging is off, so the game reports app opens itself).
void OtoSanayiMeta::activate() {
	if (meta_started) {
		[FBSDKAppEvents.shared activateApp];
	}
}

void OtoSanayiMeta::log_event(String p_name, Dictionary p_params) {
	if (meta_started) {
		[FBSDKAppEvents.shared logEvent:to_ns(p_name) parameters:to_ns_dict(p_params)];
	}
}

void OtoSanayiMeta::log_purchase(double p_amount, String p_currency, Dictionary p_params) {
	if (meta_started) {
		[FBSDKAppEvents.shared logPurchase:p_amount currency:to_ns(p_currency) parameters:to_ns_dict(p_params)];
	}
}
