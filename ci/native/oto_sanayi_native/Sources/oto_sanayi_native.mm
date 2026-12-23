#import "oto_sanayi_native.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AppTrackingTransparency/AppTrackingTransparency.h>
#import <AdServices/AdServices.h>
#import <StoreKit/StoreKit.h>
#import <UserNotifications/UserNotifications.h>
#import "OtoSanayiNative-Swift.h"   // OSNAgeRange (age_range.swift)

OtoSanayiNative *OtoSanayiNative::instance = nullptr;

static String to_godot(NSString *s) {
	return s == nil ? String() : String::utf8(s.UTF8String);
}

static String status_name(NSUInteger status) {
	switch (status) {
		case 3: // ATTrackingManagerAuthorizationStatusAuthorized
			return "authorized";
		case 2: // Denied
			return "denied";
		case 1: // Restricted
			return "restricted";
		default:
			return "not_determined";
	}
}

// v1.2.4: UNUserNotificationCenter delegate. Records the notification the player tapped (read once by GDScript through
// notif_take_open) and keeps reminders silent while the game is in front. Set when the plugin starts, which is during
// app launch, so a tap that launches the app is still delivered here.
@interface OSNNotifDelegate : NSObject <UNUserNotificationCenterDelegate>
@property(nonatomic, copy) NSString *openedId;
@property(nonatomic, strong) NSDate *openedDelivered;
@end

@implementation OSNNotifDelegate
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
		willPresentNotification:(UNNotification *)notification
		  withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
	completionHandler(UNNotificationPresentationOptionNone);
}
- (void)userNotificationCenter:(UNUserNotificationCenter *)center
	didReceiveNotificationResponse:(UNNotificationResponse *)response
			 withCompletionHandler:(void (^)(void))completionHandler {
	if ([response.actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
		self.openedId = response.notification.request.identifier;
		self.openedDelivered = response.notification.date;
	}
	completionHandler();
}
@end

static OSNNotifDelegate *notif_delegate = nil;

static String notif_status_name(UNAuthorizationStatus status) {
	switch (status) {
		case UNAuthorizationStatusAuthorized:
			return "authorized";
		case UNAuthorizationStatusDenied:
			return "denied";
		case UNAuthorizationStatusProvisional:
			return "provisional";
		case UNAuthorizationStatusNotDetermined:
			return "not_determined";
		default:
			if (@available(iOS 14, *)) {
				if (status == UNAuthorizationStatusEphemeral) {
					return "ephemeral";
				}
			}
			return "error";
	}
}

void OtoSanayiNative::_bind_methods() {
	ClassDB::bind_method(D_METHOD("has_firebase_config"), &OtoSanayiNative::has_firebase_config);
	ClassDB::bind_method(D_METHOD("is_testflight"), &OtoSanayiNative::is_testflight);
	ClassDB::bind_method(D_METHOD("enable_analytics_debug_mode"), &OtoSanayiNative::enable_analytics_debug_mode);
	ClassDB::bind_method(D_METHOD("attribution_token"), &OtoSanayiNative::attribution_token);
	ClassDB::bind_method(D_METHOD("tracking_status"), &OtoSanayiNative::tracking_status);
	ClassDB::bind_method(D_METHOD("request_tracking"), &OtoSanayiNative::request_tracking);
	ClassDB::bind_method(D_METHOD("supports_alternate_icons"), &OtoSanayiNative::supports_alternate_icons);
	ClassDB::bind_method(D_METHOD("set_alternate_icon", "name"), &OtoSanayiNative::set_alternate_icon);
	ClassDB::bind_method(D_METHOD("current_alternate_icon"), &OtoSanayiNative::current_alternate_icon);
	ClassDB::bind_method(D_METHOD("request_review"), &OtoSanayiNative::request_review);
	ClassDB::bind_method(D_METHOD("age_range_supported"), &OtoSanayiNative::age_range_supported);
	ClassDB::bind_method(D_METHOD("request_age_range", "gate1", "gate2", "gate3"), &OtoSanayiNative::request_age_range);
	ClassDB::bind_method(D_METHOD("notif_status"), &OtoSanayiNative::notif_status);
	ClassDB::bind_method(D_METHOD("notif_request"), &OtoSanayiNative::notif_request);
	ClassDB::bind_method(D_METHOD("notif_schedule", "id", "title", "body", "seconds"), &OtoSanayiNative::notif_schedule);
	ClassDB::bind_method(D_METHOD("notif_cancel", "id"), &OtoSanayiNative::notif_cancel);
	ClassDB::bind_method(D_METHOD("notif_take_open"), &OtoSanayiNative::notif_take_open);

	ADD_SIGNAL(MethodInfo("tracking_result", PropertyInfo(Variant::STRING, "status")));
	ADD_SIGNAL(MethodInfo("icon_changed", PropertyInfo(Variant::BOOL, "ok"), PropertyInfo(Variant::STRING, "name")));
	ADD_SIGNAL(MethodInfo("age_range_result", PropertyInfo(Variant::DICTIONARY, "result")));
	ADD_SIGNAL(MethodInfo("notif_status", PropertyInfo(Variant::STRING, "status")));
	ADD_SIGNAL(MethodInfo("notif_permission", PropertyInfo(Variant::STRING, "status"), PropertyInfo(Variant::BOOL, "prompted")));
}

OtoSanayiNative *OtoSanayiNative::get_singleton() {
	return instance;
}

// Firebase must not be configured without its file (FIRApp configure throws): the cloud build adds it from a secret.
bool OtoSanayiNative::has_firebase_config() {
	return [[NSBundle mainBundle] pathForResource:@"GoogleService-Info" ofType:@"plist"] != nil;
}

// TestFlight (and Xcode-signed) installs carry a sandbox receipt; App Store installs do not.
bool OtoSanayiNative::is_testflight() {
	NSURL *receipt = [[NSBundle mainBundle] appStoreReceiptURL];
	return receipt != nil && [receipt.lastPathComponent isEqualToString:@"sandboxReceipt"];
}

// Firebase DebugView without Xcode: the same switches the -FIRDebugEnabled launch argument sets. Must run before
// FIRApp configure (Native is the autoload before Analytics). Only called for TestFlight installs.
void OtoSanayiNative::enable_analytics_debug_mode() {
	NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
	[d setBool:YES forKey:@"/google/firebase/debug_mode"];
	[d setBool:YES forKey:@"/google/measurement/debug_mode"];
}

// AdServices token for Apple Ads attribution (iOS 14.3+); the game POSTs it to Apple itself (no MMP).
String OtoSanayiNative::attribution_token() {
	if (@available(iOS 14.3, *)) {
		NSError *error = nil;
		NSString *token = [AAAttribution attributionTokenWithError:&error];
		if (error != nil || token == nil) {
			NSLog(@"[OtoSanayiNative] attribution token unavailable: %@", error);
			return String();
		}
		return to_godot(token);
	}
	return String();
}

String OtoSanayiNative::tracking_status() {
	if (@available(iOS 14, *)) {
		return status_name((NSUInteger)[ATTrackingManager trackingAuthorizationStatus]);
	}
	return "authorized"; // before iOS 14 there is no ATT
}

void OtoSanayiNative::emit_tracking_result(String p_status) {
	emit_signal("tracking_result", p_status);
}

void OtoSanayiNative::request_tracking() {
	if (@available(iOS 14, *)) {
		[ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
			String s = status_name((NSUInteger)status);
			dispatch_async(dispatch_get_main_queue(), ^{
				if (OtoSanayiNative::get_singleton()) {
					OtoSanayiNative::get_singleton()->emit_tracking_result(s);
				}
			});
		}];
	} else {
		dispatch_async(dispatch_get_main_queue(), ^{
			if (OtoSanayiNative::get_singleton()) {
				OtoSanayiNative::get_singleton()->emit_tracking_result("authorized");
			}
		});
	}
}

bool OtoSanayiNative::supports_alternate_icons() {
	return [UIApplication sharedApplication].supportsAlternateIcons;
}

void OtoSanayiNative::emit_icon_changed(bool p_ok, String p_name) {
	emit_signal("icon_changed", p_ok, p_name);
}

// "" = the primary icon. iOS shows its own short notice when the icon changes.
void OtoSanayiNative::set_alternate_icon(String p_name) {
	NSString *name = p_name.is_empty() ? nil : [NSString stringWithUTF8String:p_name.utf8().get_data()];
	String requested = p_name;
	dispatch_async(dispatch_get_main_queue(), ^{
		[[UIApplication sharedApplication] setAlternateIconName:name completionHandler:^(NSError *error) {
			if (error != nil) {
				NSLog(@"[OtoSanayiNative] alternate icon failed: %@", error);
			}
			bool ok = error == nil;
			dispatch_async(dispatch_get_main_queue(), ^{
				if (OtoSanayiNative::get_singleton()) {
					OtoSanayiNative::get_singleton()->emit_icon_changed(ok, requested);
				}
			});
		}];
	});
}

String OtoSanayiNative::current_alternate_icon() {
	return to_godot([UIApplication sharedApplication].alternateIconName);
}

// v1.2: StoreKit's rating dialog. iOS decides whether it shows (at most three times in 365 days per app); the game
// asks once per app version (scripts/game/rate_prompt.gd).
void OtoSanayiNative::request_review() {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIWindowScene *active = nil;
		for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
			if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
				active = (UIWindowScene *)scene;
				break;
			}
		}
		if (active == nil) {
			NSLog(@"[OtoSanayiNative] rating request skipped: no active window scene");
			return;
		}
		[SKStoreReviewController requestReviewInScene:active];
	});
}

// v1.2: Declared Age Range (iOS 26.2+, see age_range.swift).
bool OtoSanayiNative::age_range_supported() {
	return [OSNAgeRange isSupported];
}

void OtoSanayiNative::emit_age_range_result(Dictionary p_result) {
	emit_signal("age_range_result", p_result);
}

// Asks Apple whether age features apply to this person and, only then, for their age range. age_range_result fires
// once with {result, eligible, lower?, upper?, declaration?, parental_controls, error?}.
void OtoSanayiNative::request_age_range(int p_gate1, int p_gate2, int p_gate3) {
	[OSNAgeRange requestWithGate1:p_gate1 gate2:p_gate2 gate3:p_gate3
		completion:^(NSString *result, NSInteger eligible, NSInteger lower, NSInteger upper, NSString *declaration, BOOL parental, NSString *error) {
			Dictionary d;
			d["result"] = to_godot(result);
			d["eligible"] = (int)eligible;
			if (lower >= 0) {
				d["lower"] = (int)lower;
			}
			if (upper >= 0) {
				d["upper"] = (int)upper;
			}
			if (declaration.length > 0) {
				d["declaration"] = to_godot(declaration);
			}
			d["parental_controls"] = parental ? 1 : 0;
			if (error.length > 0) {
				d["error"] = to_godot(error);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				if (OtoSanayiNative::get_singleton()) {
					OtoSanayiNative::get_singleton()->emit_age_range_result(d);
				}
			});
		}];
}

// v1.2.4: day-1 return local notification (WR-034.2c). notif_status fires once with the current setting, read
// without prompting.
void OtoSanayiNative::emit_notif_status(String p_status) {
	emit_signal("notif_status", p_status);
}

void OtoSanayiNative::emit_notif_permission(String p_status, bool p_prompted) {
	emit_signal("notif_permission", p_status, p_prompted);
}

void OtoSanayiNative::notif_status() {
	[[UNUserNotificationCenter currentNotificationCenter] getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
		String s = notif_status_name(settings.authorizationStatus);
		dispatch_async(dispatch_get_main_queue(), ^{
			if (OtoSanayiNative::get_singleton()) {
				OtoSanayiNative::get_singleton()->emit_notif_status(s);
			}
		});
	}];
}

// Shows the iOS permission dialog when the setting is still undecided (prompted = true), otherwise only reports it.
// notif_permission fires once.
void OtoSanayiNative::notif_request() {
	UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
	[center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
		if (settings.authorizationStatus != UNAuthorizationStatusNotDetermined) {
			String s = notif_status_name(settings.authorizationStatus);
			dispatch_async(dispatch_get_main_queue(), ^{
				if (OtoSanayiNative::get_singleton()) {
					OtoSanayiNative::get_singleton()->emit_notif_permission(s, false);
				}
			});
			return;
		}
		[center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound)
							  completionHandler:^(BOOL granted, NSError *error) {
			if (error != nil) {
				NSLog(@"[OtoSanayiNative] notification permission error: %@", error);
			}
			[center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *after) {
				String s = error != nil && !granted ? String("error") : notif_status_name(after.authorizationStatus);
				dispatch_async(dispatch_get_main_queue(), ^{
					if (OtoSanayiNative::get_singleton()) {
						OtoSanayiNative::get_singleton()->emit_notif_permission(s, true);
					}
				});
			}];
		}];
	}];
}

// One pending request per id: adding the same identifier replaces the earlier one (at most one reminder a day).
void OtoSanayiNative::notif_schedule(String p_id, String p_title, String p_body, int p_seconds) {
	if (p_seconds < 60) {
		p_seconds = 60;
	}
	UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
	content.title = [NSString stringWithUTF8String:p_title.utf8().get_data()];
	content.body = [NSString stringWithUTF8String:p_body.utf8().get_data()];
	content.sound = [UNNotificationSound defaultSound];
	UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:(NSTimeInterval)p_seconds repeats:NO];
	NSString *ident = [NSString stringWithUTF8String:p_id.utf8().get_data()];
	UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:ident content:content trigger:trigger];
	[[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:request withCompletionHandler:^(NSError *error) {
		if (error != nil) {
			NSLog(@"[OtoSanayiNative] notification schedule failed: %@", error);
		}
	}];
}

void OtoSanayiNative::notif_cancel(String p_id) {
	NSString *ident = [NSString stringWithUTF8String:p_id.utf8().get_data()];
	UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
	[center removePendingNotificationRequestsWithIdentifiers:@[ ident ]];
	[center removeDeliveredNotificationsWithIdentifiers:@[ ident ]];
}

// {id, delay_min} of the notification whose tap opened the app since the last call, {} otherwise. delay_min = minutes
// from delivery to the tap (-1 unknown).
Dictionary OtoSanayiNative::notif_take_open() {
	Dictionary d;
	if (notif_delegate == nil || notif_delegate.openedId == nil) {
		return d;
	}
	d["id"] = to_godot(notif_delegate.openedId);
	NSDate *delivered = notif_delegate.openedDelivered;
	d["delay_min"] = delivered == nil ? -1 : (int)MAX(0.0, [[NSDate date] timeIntervalSinceDate:delivered] / 60.0);
	notif_delegate.openedId = nil;
	notif_delegate.openedDelivered = nil;
	return d;
}

OtoSanayiNative::OtoSanayiNative() {
	ERR_FAIL_COND(instance != nullptr);
	instance = this;
	if (notif_delegate == nil) {
		notif_delegate = [[OSNNotifDelegate alloc] init];
		[UNUserNotificationCenter currentNotificationCenter].delegate = notif_delegate;
	}
}

OtoSanayiNative::~OtoSanayiNative() {
	if (instance == this) {
		instance = nullptr;
	}
}
