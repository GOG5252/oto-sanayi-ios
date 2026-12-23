/**************************************************************************/
/*  dummy.cpp                                                             */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/


extern void register_poing_godot_admob_ads_types();
extern void unregister_poing_godot_admob_ads_types();


void godot_apple_embedded_plugins_initialize() {{
	register_poing_godot_admob_ads_types();

    extern void godot_apple_embedded_plugins_initialize_admob();
    godot_apple_embedded_plugins_initialize_admob();
}}

void godot_apple_embedded_plugins_deinitialize() {{
	unregister_poing_godot_admob_ads_types();

    extern void godot_apple_embedded_plugins_deinitialize_admob();
    godot_apple_embedded_plugins_deinitialize_admob();
}}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wmacro-redefined"
#define godot_apple_embedded_plugins_initialize godot_apple_embedded_plugins_initialize_admob
#define godot_apple_embedded_plugins_deinitialize godot_apple_embedded_plugins_deinitialize_admob
#pragma clang diagnostic pop

// Godot Plugins
void godot_apple_embedded_plugins_initialize();
void godot_apple_embedded_plugins_deinitialize();
// Exported Plugins

// Plugin: GodotxFirebaseAnalytics
extern void initialize_godotx_firebase_analytics_module();
extern void uninitialize_godotx_firebase_analytics_module();

// Plugin: GodotxFirebaseCore
extern void initialize_godotx_firebase_core_module();
extern void uninitialize_godotx_firebase_core_module();

// Plugin: GodotxFirebaseCrashlytics
extern void initialize_godotx_firebase_crashlytics_module();
extern void uninitialize_godotx_firebase_crashlytics_module();

// Plugin: GodotxFirebaseRemoteConfig
extern void initialize_godotx_firebase_remote_config_module();
extern void uninitialize_godotx_firebase_remote_config_module();

// Plugin: godot-storekit2
extern void register_godot_storekit2_types();
extern void unregister_godot_storekit2_types();

// Plugin: OtoSanayiMeta
extern void initialize_oto_meta_module();
extern void uninitialize_oto_meta_module();

// Plugin: OtoSanayiNative
extern void initialize_oto_sanayi_native_module();
extern void uninitialize_oto_sanayi_native_module();

// Use Plugins
void godot_apple_embedded_plugins_initialize() {
	initialize_godotx_firebase_analytics_module();
	initialize_godotx_firebase_core_module();
	initialize_godotx_firebase_crashlytics_module();
	initialize_godotx_firebase_remote_config_module();
	register_godot_storekit2_types();
	initialize_oto_meta_module();
	initialize_oto_sanayi_native_module();
}

void godot_apple_embedded_plugins_deinitialize() {
	uninitialize_godotx_firebase_analytics_module();
	uninitialize_godotx_firebase_core_module();
	uninitialize_godotx_firebase_crashlytics_module();
	uninitialize_godotx_firebase_remote_config_module();
	unregister_godot_storekit2_types();
	uninitialize_oto_meta_module();
	uninitialize_oto_sanayi_native_module();
}


