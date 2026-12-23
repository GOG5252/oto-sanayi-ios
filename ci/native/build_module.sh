#!/bin/sh
# Builds one Godot iOS plugin module into <out>/<Name>.debug.xcframework and <Name>.release.xcframework
# (device arm64 + simulator arm64/x86_64), the same way the GodotX Firebase Makefile does (MIT, github.com/godot-x/firebase).
# usage: build_module.sh <module dir with project.yml [and Podfile]> <target name> <out dir>
set -e
SRC=$1
NAME=$2
OUT=$3
cd "$SRC"
rm -rf build && mkdir -p build && touch build/.gdignore
xcodegen generate -s project.yml -p build/
if [ -f Podfile ]; then
	cp Podfile build/
	pod install --repo-update --project-directory=build
	CONTAINER="-workspace build/$NAME.xcworkspace -scheme $NAME"
else
	CONTAINER="-project build/$NAME.xcodeproj -target $NAME"
fi
mkdir -p "$OUT"
for CONFIG in Debug Release; do
	LC=$(echo "$CONFIG" | tr '[:upper:]' '[:lower:]')
	for SA in iphoneos/arm64 iphonesimulator/arm64 iphonesimulator/x86_64; do
		SDK=${SA%/*}
		ARCH=${SA#*/}
		echo "== $NAME $CONFIG $SDK $ARCH"
		# shellcheck disable=SC2086
		xcodebuild $CONTAINER -sdk "$SDK" -arch "$ARCH" -configuration "$CONFIG" \
			CONFIGURATION_BUILD_DIR="$PWD/build/bin/$LC-$SDK-$ARCH" SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
			CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO -quiet
	done
	mkdir -p "build/bin/$LC-simulator"
	lipo -create "build/bin/$LC-iphonesimulator-arm64/lib$NAME.a" "build/bin/$LC-iphonesimulator-x86_64/lib$NAME.a" \
		-output "build/bin/$LC-simulator/lib$NAME.a"
	rm -rf "$OUT/$NAME.$LC.xcframework"
	xcodebuild -create-xcframework -library "build/bin/$LC-iphoneos-arm64/lib$NAME.a" \
		-library "build/bin/$LC-simulator/lib$NAME.a" -output "$OUT/$NAME.$LC.xcframework"
done
lipo -info "$OUT/$NAME.release.xcframework/ios-arm64/lib$NAME.a"
