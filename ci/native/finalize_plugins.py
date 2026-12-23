"""Puts the Firebase SDK frameworks next to the built GodotX modules and writes their .gdip dependency lists.
- Every SDK xcframework the modules need (FirebaseAnalytics, FirebaseCrashlytics, FirebaseRemoteConfig folders of
  Firebase.zip) is stored once, in firebase_core/, and listed only in firebase_core.gdip (Godot de-duplicates by name,
  but one copy keeps the build repository small).
- Static frameworks go to "linked" (embedding a static binary makes App Store upload fail); dynamic ones to
  "embedded". Godot's exporter decides "static" only for .a xcframeworks, so the type is read from the binary here.
- Static frameworks' resource bundles (privacy manifests) are copied next to them and listed in "files", so they land
  in the app bundle as CocoaPods would place them; a bare PrivacyInfo.xcprivacy is wrapped in <Name>_Privacy.bundle.
usage: python3 finalize_plugins.py <ios/plugins dir> <Firebase.zip folder> [--report]"""
import os
import re
import shutil
import sys

PLUGINS, SDK = sys.argv[1], sys.argv[2]
SDK_FOLDERS = ["FirebaseAnalytics", "FirebaseCrashlytics", "FirebaseRemoteConfig"]
MODULES = {"firebase_core": "GodotxFirebaseCore", "firebase_analytics": "GodotxFirebaseAnalytics",
           "firebase_crashlytics": "GodotxFirebaseCrashlytics", "firebase_remote_config": "GodotxFirebaseRemoteConfig"}


def device_slice(xcf: str) -> str:
    for d in sorted(os.listdir(xcf)):
        if d.startswith("ios-arm64") and "simulator" not in d and "maccatalyst" not in d:
            return os.path.join(xcf, d)
    raise SystemExit(f"no device slice in {xcf}")


def is_static(xcf: str) -> bool:
    sl = device_slice(xcf)
    name = os.path.basename(xcf)[:-len(".xcframework")]
    for cand in (os.path.join(sl, name + ".framework", name), os.path.join(sl, "lib" + name + ".a")):
        if os.path.exists(cand):
            with open(cand, "rb") as f:
                return f.read(8) == b"!<arch>\n"
    fw = [d for d in os.listdir(sl) if d.endswith(".framework")]
    if fw:
        binary = os.path.join(sl, fw[0], fw[0][:-len(".framework")])
        with open(binary, "rb") as f:
            return f.read(8) == b"!<arch>\n"
    return True


def resource_bundles(xcf: str, dest: str) -> list:
    """copies the static framework's resource bundles (device slice) to dest; returns their names"""
    sl = device_slice(xcf)
    name = os.path.basename(xcf)[:-len(".xcframework")]
    fw = os.path.join(sl, name + ".framework")
    out = []
    if not os.path.isdir(fw):
        return out
    for root, dirs, files in os.walk(fw):
        for d in list(dirs):
            if d.endswith(".bundle"):
                shutil.copytree(os.path.join(root, d), os.path.join(dest, d), dirs_exist_ok=True)
                out.append(d)
                dirs.remove(d)
    if not out and os.path.exists(os.path.join(fw, "PrivacyInfo.xcprivacy")):
        b = name + "_Privacy.bundle"
        os.makedirs(os.path.join(dest, b), exist_ok=True)
        shutil.copy(os.path.join(fw, "PrivacyInfo.xcprivacy"), os.path.join(dest, b, "PrivacyInfo.xcprivacy"))
        out.append(b)
    return out


def strip_slices(xcf: str) -> None:
    """keeps only the iPhone device and simulator slices (no macOS / Catalyst / tvOS: smaller, and no symlinks, which a
    Windows checkout cannot keep)"""
    import plistlib
    info_path = os.path.join(xcf, "Info.plist")
    with open(info_path, "rb") as f:
        info = plistlib.load(f)
    keep = []
    for lib in info.get("AvailableLibraries", []):
        ident = lib.get("LibraryIdentifier", "")
        # device slices have no variant; "simulator" stays, "maccatalyst" goes
        if lib.get("SupportedPlatform") == "ios" and lib.get("SupportedPlatformVariant") in (None, "simulator"):
            keep.append(lib)
        else:
            shutil.rmtree(os.path.join(xcf, ident), ignore_errors=True)
    info["AvailableLibraries"] = keep
    with open(info_path, "wb") as f:
        plistlib.dump(info, f)


def write_deps(gdip: str, linked: list, embedded: list, files: list) -> None:
    text = open(gdip, encoding="utf-8").read()
    fmt = lambda xs: "[" + ", ".join('"%s"' % x for x in xs) + "]"
    text = re.sub(r"(?m)^linked=.*$", "linked=" + fmt(linked), text)
    text = re.sub(r"(?m)^embedded=.*$", "embedded=" + fmt(embedded), text)
    text = re.sub(r"(?m)^files=.*$", "files=" + fmt(files), text)
    open(gdip, "w", encoding="utf-8").write(text)


def main() -> None:
    # 1. drop the SDK copies the GodotX Makefile may have put into the module folders
    for mod, binary in MODULES.items():
        d = os.path.join(PLUGINS, mod)
        if not os.path.isdir(d):
            raise SystemExit(f"missing module {d}")
        for f in os.listdir(d):
            if f.endswith(".xcframework") and not f.startswith(binary + "."):
                shutil.rmtree(os.path.join(d, f))
        open(os.path.join(d, ".gdignore"), "w").close()
    # 2. one copy of every needed SDK framework in firebase_core/
    core = os.path.join(PLUGINS, "firebase_core")
    seen = {}
    for folder in SDK_FOLDERS:
        for f in sorted(os.listdir(os.path.join(SDK, folder))):
            if f.endswith(".xcframework") and f not in seen:
                seen[f] = os.path.join(SDK, folder, f)
    linked, embedded, files = [], [], []
    for f, path in sorted(seen.items()):
        dst = os.path.join(core, f)
        shutil.rmtree(dst, ignore_errors=True)
        shutil.copytree(path, dst, symlinks=True)
        strip_slices(dst)
        for root, dirs, _ in os.walk(dst):
            for d in list(dirs):
                if d == "_CodeSignature":
                    shutil.rmtree(os.path.join(root, d))
                    dirs.remove(d)
        if is_static(dst):
            linked.append(f)
            files += resource_bundles(dst, core)
        else:
            embedded.append(f)
    write_deps(os.path.join(core, "firebase_core.gdip"), linked, embedded, sorted(set(files)))
    for mod in MODULES:
        if mod != "firebase_core":
            write_deps(os.path.join(PLUGINS, mod, mod + ".gdip"), [], [], [])
    print("static (linked):", ", ".join(linked))
    print("dynamic (embedded):", ", ".join(embedded) or "-")
    print("resource bundles:", ", ".join(sorted(set(files))) or "-")


if __name__ == "__main__":
    main()
