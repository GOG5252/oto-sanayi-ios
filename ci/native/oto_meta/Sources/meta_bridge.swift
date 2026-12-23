// Meta (Facebook) SDK app events for Meta ads measurement: installs, app opens, the tutorial, levels and purchases.
// The SDK reads App Tracking Transparency itself: without ATT permission it sends no IDFA and Meta measures with
// Aggregated Event Measurement. Automatic event logging is off, so only what the game sends goes out
// (GDScript MetaSink, under the same analytics consent as Firebase and PostHog).
import Foundation
import UIKit
import FBSDKCoreKit

@objc(OSNMeta)
public final class OSNMeta: NSObject {
	private static var started = false

	/// Configures the SDK from the game's build_config (app id and client token are public client values) and logs
	/// the first app open. False when the ids are empty.
	@objc public static func start(appID: String, clientToken: String, displayName: String) -> Bool {
		if started {
			return true
		}
		if appID.isEmpty || clientToken.isEmpty {
			return false
		}
		let s = Settings.shared
		s.appID = appID
		s.clientToken = clientToken
		s.displayName = displayName
		s.isAutoLogAppEventsEnabled = false
		s.isAdvertiserIDCollectionEnabled = true
		_ = ApplicationDelegate.shared.application(UIApplication.shared, didFinishLaunchingWithOptions: nil)
		started = true
		AppEvents.shared.activateApp()
		return true
	}

	@objc public static func isStarted() -> Bool {
		return started
	}

	/// App back in front (automatic logging is off, so the game reports app opens itself).
	@objc public static func activate() {
		if started {
			AppEvents.shared.activateApp()
		}
	}

	@objc public static func logEvent(_ name: String, parameters: [String: Any]) {
		if !started {
			return
		}
		AppEvents.shared.logEvent(AppEvents.Name(name), parameters: names(parameters))
	}

	@objc public static func logPurchase(_ amount: Double, currency: String, parameters: [String: Any]) {
		if !started {
			return
		}
		AppEvents.shared.logPurchase(amount: amount, currency: currency, parameters: names(parameters))
	}

	private static func names(_ p: [String: Any]) -> [AppEvents.ParameterName: Any] {
		var out: [AppEvents.ParameterName: Any] = [:]
		for (k, v) in p {
			out[AppEvents.ParameterName(k)] = v
		}
		return out
	}
}
