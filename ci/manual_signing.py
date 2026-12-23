"""Switches the app target's Release configuration to manual App Store signing.

The team has no registered devices, so Xcode's automatic signing cannot make the development profile an archive
asks for. The runner instead installs the Apple Distribution certificate and the App Store profile from the
repository secrets, and only the app target is pointed at them: a command-line override would also reach the Swift
package targets, which refuse provisioning profiles.
usage: python3 ci/manual_signing.py <project.pbxproj> <profile name>
"""
import re
import sys

BUNDLE = "com.lerma.otosanayi"


def main() -> int:
    path, profile = sys.argv[1], sys.argv[2]
    text = open(path, encoding="utf-8", newline="").read()
    blocks = list(re.finditer(r"\t\t\w+ /\* Release \*/ = \{\r?\n\t\t\tisa = XCBuildConfiguration;.*?\n\t\t\};\r?\n", text, re.S))
    targets = [b for b in blocks if f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};" in b.group(0)]
    if len(targets) != 1:
        print(f"expected one Release configuration for {BUNDLE}, found {len(targets)}")
        return 1
    block = targets[0].group(0)
    patched = block
    for key, value in (("CODE_SIGN_STYLE", "Manual"), ("CODE_SIGN_IDENTITY", "Apple Distribution"),
                       ("PROVISIONING_PROFILE_SPECIFIER", profile)):
        patched, n = re.subn(rf"(\n\t+{key} = )[^;\r\n]*;", rf'\g<1>"{value}";', patched)
        if n != 1:
            print(f"{key}: expected one setting, found {n}")
            return 1
    text = text.replace(block, patched)
    open(path, "w", encoding="utf-8", newline="").write(text)
    print(f"{BUNDLE} Release: manual signing, Apple Distribution, profile \"{profile}\"")
    return 0


if __name__ == "__main__":
    sys.exit(main())
