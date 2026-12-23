"""Adds user properties and the user id to the GodotX Firebase Analytics module (v3.1.0 has log_event, set_consent and
set_analytics_collection_enabled only); scripts/autoload/analytics.gd needs set_user_property for the cohort
properties of gtm/events_schema.json. Also drops the Messaging module from the build (no push in Bubble Reef).
usage: python3 patch_godotx.py <godot-x/firebase checkout>"""
import os
import sys

root = sys.argv[1]
src = os.path.join(root, "source", "ios", "firebase_analytics", "Sources")


def patch(path: str, pairs) -> None:
    text = open(path, encoding="utf-8").read()
    for old, new in pairs:
        if new in text:
            continue
        assert old in text, f"{path}: anchor not found: {old[:60]}"
        text = text.replace(old, new, 1)
    open(path, "w", encoding="utf-8", newline="").write(text)
    print("patched", path)


patch(os.path.join(src, "godotx_firebase_analytics.h"), [(
    "    void set_analytics_collection_enabled(bool enabled);\n",
    "    void set_analytics_collection_enabled(bool enabled);\n"
    "    void set_user_property(String name, String value);\n"
    "    void set_user_id(String id);\n",
)])
patch(os.path.join(src, "godotx_firebase_analytics.mm"), [(
    '    ClassDB::bind_method(D_METHOD("set_analytics_collection_enabled", "enabled"), &GodotxFirebaseAnalytics::set_analytics_collection_enabled);\n',
    '    ClassDB::bind_method(D_METHOD("set_analytics_collection_enabled", "enabled"), &GodotxFirebaseAnalytics::set_analytics_collection_enabled);\n'
    '    ClassDB::bind_method(D_METHOD("set_user_property", "name", "value"), &GodotxFirebaseAnalytics::set_user_property);\n'
    '    ClassDB::bind_method(D_METHOD("set_user_id", "id"), &GodotxFirebaseAnalytics::set_user_id);\n',
), (
    "GodotxFirebaseAnalytics::GodotxFirebaseAnalytics() {\n",
    "void GodotxFirebaseAnalytics::set_user_property(String name, String value) {\n"
    "    @try {\n"
    "        NSString* nsName = [NSString stringWithUTF8String:name.utf8().get_data()];\n"
    "        NSString* nsValue = value.is_empty() ? nil : [NSString stringWithUTF8String:value.utf8().get_data()];\n"
    "        [FIRAnalytics setUserPropertyString:nsValue forName:nsName];\n"
    "    }\n"
    "    @catch (NSException *exception) {\n"
    "        emit_signal(\"analytics_error\", String::utf8([exception.reason UTF8String]));\n"
    "    }\n"
    "}\n\n"
    "void GodotxFirebaseAnalytics::set_user_id(String id) {\n"
    "    [FIRAnalytics setUserID:(id.is_empty() ? nil : [NSString stringWithUTF8String:id.utf8().get_data()])];\n"
    "}\n\n"
    "GodotxFirebaseAnalytics::GodotxFirebaseAnalytics() {\n",
)])
