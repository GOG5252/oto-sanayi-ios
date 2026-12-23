#!/bin/bash
# Puts Meta's own signed FBSDKCoreKit / FBSDKCoreKit_Basics / FBAEMKit xcframeworks into the exported Xcode project.
# The Windows export cannot carry them (their Mac Catalyst slices use symlinks, and any change breaks Meta's
# signature, which Xcode checks), so export_xcode.sh leaves them out and this step fetches the release named in
# ci/meta_sdk_version from github.com/facebook/facebook-ios-sdk and verifies the signatures.
set -euo pipefail
V=$(cat ci/meta_sdk_version)
D=xcode/OtoSanayi/dylibs/ios/plugins/oto_meta
if [ ! -d "$D" ]; then
	echo "no Meta plugin in this export"
	exit 0
fi
T=$(mktemp -d)
for K in FBSDKCoreKit FBSDKCoreKit_Basics FBAEMKit; do
	curl -fsSL -o "$T/$K.zip" "https://github.com/facebook/facebook-ios-sdk/releases/download/v$V/$K-Dynamic_XCFramework.zip"
	unzip -q "$T/$K.zip" -d "$T/$K"
	X=$(find "$T/$K" -type d -name "$K.xcframework" | head -1)
	rm -rf "${D:?}/$K.xcframework"
	cp -R "$X" "$D/"
	codesign --verify --verbose=1 "$D/$K.xcframework"
done
echo "Meta SDK $V restored"
