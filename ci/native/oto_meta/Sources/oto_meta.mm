#import "oto_meta.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "OtoSanayiMeta-Swift.h"   // OSNMeta (meta_bridge.swift)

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

bool OtoSanayiMeta::start(String p_app_id, String p_client_token, String p_display_name) {
	return [OSNMeta startWithAppID:to_ns(p_app_id) clientToken:to_ns(p_client_token) displayName:to_ns(p_display_name)];
}

bool OtoSanayiMeta::is_started() {
	return [OSNMeta isStarted];
}

void OtoSanayiMeta::activate() {
	[OSNMeta activate];
}

void OtoSanayiMeta::log_event(String p_name, Dictionary p_params) {
	[OSNMeta logEvent:to_ns(p_name) parameters:to_ns_dict(p_params)];
}

void OtoSanayiMeta::log_purchase(double p_amount, String p_currency, Dictionary p_params) {
	[OSNMeta logPurchase:p_amount currency:to_ns(p_currency) parameters:to_ns_dict(p_params)];
}
