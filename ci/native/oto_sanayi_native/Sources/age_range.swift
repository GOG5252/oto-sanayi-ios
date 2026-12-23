// v1.2 (GTM-40, a-20261130-v12-kapsam): Apple's Declared Age Range for US state age laws.
// The API is Swift-only, so oto_sanayi_native.mm calls this class through the generated OtoSanayiNative-Swift.h.
// Flow: isEligibleForAgeFeatures (iOS 26.2+) says whether age assurance applies to this person (their region and
// account); only then requestAgeRange shows the system sheet. Nothing is asked where the law does not apply, and the
// game falls back to its own neutral age gate. DeclaredAgeRange.framework is weak-linked (.gdip linker flags), so
// the app still starts on iOS 15-26.1.
import Foundation
import UIKit
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

@objc(OSNAgeRange)
public final class OSNAgeRange: NSObject {
	/// True on iOS 26.2+ (the eligibility check exists there).
	@objc public static func isSupported() -> Bool {
		#if canImport(DeclaredAgeRange)
		if #available(iOS 26.2, *) {
			return true
		}
		#endif
		return false
	}

	/// completion(result, eligible, lower, upper, declaration, parentalControls, error), always on the main thread.
	/// result: sharing | declined | not_eligible | unsupported | error. eligible: 1, 0, or -1 (unknown).
	/// lower / upper: the shared range's bounds, -1 = open end (no lower bound = below the lowest gate).
	@objc public static func request(gate1: Int, gate2: Int, gate3: Int,
	                                 completion: @escaping (String, Int, Int, Int, String, Bool, String) -> Void) {
		#if canImport(DeclaredAgeRange)
		if #available(iOS 26.2, *) {
			Task { @MainActor in
				let eligible: Bool
				do {
					eligible = try await AgeRangeService.shared.isEligibleForAgeFeatures
				} catch {
					completion("error", -1, -1, -1, "", false, "eligibility: \(error)")
					return
				}
				if !eligible {
					completion("not_eligible", 0, -1, -1, "", false, "")
					return
				}
				guard let vc = topViewController() else {
					completion("error", 1, -1, -1, "", false, "no view controller")
					return
				}
				do {
					let response = try await AgeRangeService.shared.requestAgeRange(
						ageGates: gate1, gate2 > 0 ? gate2 : nil, gate3 > 0 ? gate3 : nil, in: vc)
					switch response {
					case .declinedSharing:
						completion("declined", 1, -1, -1, "", false, "")
					case .sharing(let range):
						let declaration = range.ageRangeDeclaration.map { String(describing: $0) } ?? ""
						let hasControls = !range.activeParentalControls.isEmpty   // ParentalControls is an OptionSet
						completion("sharing", 1, range.lowerBound ?? -1, range.upperBound ?? -1, declaration, hasControls, "")
					@unknown default:
						completion("error", 1, -1, -1, "", false, "unknown response")
					}
				} catch {
					completion("error", 1, -1, -1, "", false, "\(error)")
				}
			}
			return
		}
		#endif
		DispatchQueue.main.async {
			completion("unsupported", -1, -1, -1, "", false, "")
		}
	}

	@MainActor
	private static func topViewController() -> UIViewController? {
		let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
		let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
		guard let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first else {
			return nil
		}
		var vc = window.rootViewController
		while let presented = vc?.presentedViewController {
			vc = presented
		}
		return vc
	}
}
