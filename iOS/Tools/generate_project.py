"""Reproduce the checked-in Xcode project and metadata using Python's standard library."""
from pathlib import Path
import hashlib
import json
import plistlib

ROOT = Path(__file__).resolve().parents[1]
objects = {}

def uid(name):
    return hashlib.sha1(name.encode()).hexdigest()[:24].upper()

def obj(key, isa, **values):
    ident = uid(key)
    objects[ident] = dict(isa=isa, **values)
    return ident

def plist(path, data):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(plistlib.dumps(data, sort_keys=False))

def file(path, kind):
    return obj("file:" + path, "PBXFileReference", lastKnownFileType=kind, path=path, sourceTree="<group>")

def config_list(name, settings, base=None, per_mode=None):
    ids = []
    for mode in ["Debug", "Release"]:
        values = dict(settings)
        values.update((per_mode or {}).get(mode, {}))
        values.update(SWIFT_OPTIMIZATION_LEVEL="-Onone" if mode == "Debug" else "-O",
                      DEBUG_INFORMATION_FORMAT="dwarf" if mode == "Debug" else "dwarf-with-dsym")
        if mode == "Debug":
            values["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = "DEBUG $(inherited)"
            values["ENABLE_TESTABILITY"] = "YES"
            # Xcode's usual Debug default. Swift packages build only the active architecture in Debug, so
            # targets must match or they fail to link against them when building for one simulator.
            values["ONLY_ACTIVE_ARCH"] = "YES"
        args = dict(buildSettings=values, name=mode)
        if base:
            args["baseConfigurationReference"] = base
        ids.append(obj(name + mode, "XCBuildConfiguration", **args))
    return obj(name + "Configs", "XCConfigurationList", buildConfigurations=ids,
               defaultConfigurationIsVisible=0, defaultConfigurationName="Release")

common_info = {
    "CFBundleDevelopmentRegion": "en", "CFBundleExecutable": "$(EXECUTABLE_NAME)",
    "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)", "CFBundleInfoDictionaryVersion": "6.0",
    "CFBundleName": "$(PRODUCT_NAME)", "CFBundleShortVersionString": "$(MARKETING_VERSION)",
    "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)", "GardenAppGroup": "$(GARDEN_APP_GROUP)",
}
plist("HabitBotany/Info.plist", dict(common_info, **{
    "CFBundleDisplayName": "HabitBotany", "CFBundlePackageType": "APPL",
    "LSRequiresIPhoneOS": True,
    "UILaunchScreen": {"UIColorName": "LaunchBackground"},
    "UIApplicationSceneManifest": {"UIApplicationSupportsMultipleScenes": False},
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait"],
    "UISupportedInterfaceOrientations~ipad": ["UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"],
    "CFBundleURLTypes": [{"CFBundleURLName": "$(APP_BUNDLE_ID)", "CFBundleURLSchemes": ["habitbotany"]}],
    "RevenueCatAPIKey": "$(REVENUECAT_API_KEY)", "RevenueCatTestAPIKey": "$(HB_REVENUECAT_TEST_KEY)",
    "OneSignalAppID": "$(ONESIGNAL_APP_ID)",
    "PrivacyPolicyURL": "$(PRIVACY_POLICY_URL)",
    "ITSAppUsesNonExemptEncryption": False,
}))
plist("HabitBotanyWidget/Info.plist", dict(common_info, **{
    "CFBundleDisplayName": "HabitBotany Garden", "CFBundlePackageType": "XPC!",
    "NSExtension": {"NSExtensionPointIdentifier": "com.apple.widgetkit-extension"},
}))
plist("HabitBotany/HabitBotany.entitlements", {
    "com.apple.security.application-groups": ["$(GARDEN_APP_GROUP)"],
    "aps-environment": "$(APS_ENVIRONMENT)",
})
plist("HabitBotanyWidget/HabitBotanyWidget.entitlements", {
    "com.apple.security.application-groups": ["$(GARDEN_APP_GROUP)"],
})
plist("HabitBotany/PrivacyInfo.xcprivacy", {
    "NSPrivacyTracking": False, "NSPrivacyTrackingDomains": [], "NSPrivacyCollectedDataTypes": [],
    "NSPrivacyAccessedAPITypes": [{"NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryUserDefaults", "NSPrivacyAccessedAPITypeReasons": ["CA92.1"]}],
})

config = file("Config/Development.xcconfig", "text.xcconfig")
app_sources = sorted(p.relative_to(ROOT).as_posix() for p in (ROOT / "HabitBotany").glob("*.swift"))
shared = sorted(p.relative_to(ROOT).as_posix() for p in (ROOT / "Shared").glob("*.swift"))
widget_sources = ["HabitBotanyWidget/GardenWidget.swift"]
uitest_sources = sorted(p.relative_to(ROOT).as_posix() for p in (ROOT / "HabitBotanyUITests").glob("*.swift"))
refs = {p: file(p, "sourcecode.swift") for p in app_sources + shared + widget_sources + uitest_sources}
for p in ["HabitBotany/Info.plist", "HabitBotanyWidget/Info.plist", "HabitBotany/HabitBotany.entitlements", "HabitBotanyWidget/HabitBotanyWidget.entitlements", "HabitBotany/PrivacyInfo.xcprivacy"]:
    refs[p] = file(p, "text.plist.xml")
assets = file("HabitBotany/Assets.xcassets", "folder.assetcatalog")
sound_refs = [file("HabitBotany/Resources/" + name + ".wav", "audio.wav") for name in ["water", "growth"]]
app_product = obj("appProduct", "PBXFileReference", explicitFileType="wrapper.application", path="HabitBotany.app", sourceTree="BUILT_PRODUCTS_DIR", includeInIndex=0)
widget_product = obj("widgetProduct", "PBXFileReference", explicitFileType="wrapper.app-extension", path="HabitBotanyWidget.appex", sourceTree="BUILT_PRODUCTS_DIR", includeInIndex=0)
uitest_product = obj("uitestProduct", "PBXFileReference", explicitFileType="wrapper.cfbundle", path="HabitBotanyUITests.xctest", sourceTree="BUILT_PRODUCTS_DIR", includeInIndex=0)
products = obj("products", "PBXGroup", children=[app_product, widget_product, uitest_product], name="Products", sourceTree="<group>")
main_group = obj("mainGroup", "PBXGroup", children=list(refs.values()) + [assets] + sound_refs + [config, products], sourceTree="<group>")

core = obj("corePackage", "XCLocalSwiftPackageReference", relativePath="HabitBotanyCore")
# The SPM mirror of purchases-ios (tags only, much faster to resolve). 5.43+ is required for Test Store keys.
rc = obj("revenuecatPackage", "XCRemoteSwiftPackageReference", repositoryURL="https://github.com/RevenueCat/purchases-ios-spm.git", requirement={"kind": "upToNextMajorVersion", "minimumVersion": "5.91.0"})
onesignal = obj("onesignalPackage", "XCRemoteSwiftPackageReference", repositoryURL="https://github.com/OneSignal/OneSignal-XCFramework.git", requirement={"kind": "upToNextMajorVersion", "minimumVersion": "5.2.9"})

def package_product(target, name, package):
    return obj(target + name, "XCSwiftPackageProductDependency", package=package, productName=name)

app_packages = [package_product("app", "HabitBotanyCore", core), package_product("app", "RevenueCat", rc),
                package_product("app", "RevenueCatUI", rc), package_product("app", "OneSignalFramework", onesignal)]
widget_packages = [package_product("widget", "HabitBotanyCore", core)]

def phase(key, isa, files, packages=False, **extra):
    builds = [obj(key + str(i), "PBXBuildFile", **({"productRef": ref} if packages else {"fileRef": ref})) for i, ref in enumerate(files)]
    return obj(key, isa, buildActionMask=2147483647, files=builds, runOnlyForDeploymentPostprocessing=0, **extra)

widget_id, app_id, uitest_id, project_id = uid("widgetTarget"), uid("appTarget"), uid("uitestTarget"), uid("project")
proxy = obj("widgetProxy", "PBXContainerItemProxy", containerPortal=project_id, proxyType=1, remoteGlobalIDString=widget_id, remoteInfo="HabitBotanyWidget")
dependency = obj("widgetDependency", "PBXTargetDependency", target=widget_id, targetProxy=proxy)
embed_build = obj("embedWidgetBuild", "PBXBuildFile", fileRef=widget_product, settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
embed = obj("embedWidget", "PBXCopyFilesBuildPhase", buildActionMask=2147483647, dstPath="", dstSubfolderSpec=13, files=[embed_build], name="Embed App Extensions", runOnlyForDeploymentPostprocessing=0)

project_configs = config_list("project", {
    "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "SWIFT_VERSION": "5.0", "SDKROOT": "iphoneos",
    "CLANG_ENABLE_MODULES": "YES", "CLANG_ENABLE_OBJC_ARC": "YES", "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
    "GCC_C_LANGUAGE_STANDARD": "gnu17", "SWIFT_STRICT_CONCURRENCY": "targeted",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
}, config)

def target(name, key, product, sources, packages, extension=False):
    settings = {
        "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID).widget" if extension else "$(APP_BUNDLE_ID)",
        # Automatic signing for local development. The release job sets HB_CODE_SIGN_STYLE=Manual and
        # HB_CODE_SIGN_IDENTITY="Apple Distribution"; the variables keep that away from package targets.
        "CODE_SIGN_STYLE": "$(HB_CODE_SIGN_STYLE:default=Automatic)",
        "CODE_SIGN_IDENTITY": "$(HB_CODE_SIGN_IDENTITY:default=Apple Development)",
        "CODE_SIGN_ENTITLEMENTS": f"{name}/{name}.entitlements",
        "INFOPLIST_FILE": f"{name}/Info.plist", "GENERATE_INFOPLIST_FILE": "NO",
        "TARGETED_DEVICE_FAMILY": "1,2", "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1",
        "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator", "SUPPORTS_MACCATALYST": "NO",
        "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"] + (["@executable_path/../../Frameworks"] if extension else []),
        "SKIP_INSTALL": "YES" if extension else "NO",
        "APPLICATION_EXTENSION_API_ONLY": "YES" if extension else "NO",
    }
    if not extension:
        settings["ASSETCATALOG_COMPILER_APPICON_NAME"] = "AppIcon"
        settings["ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME"] = "AccentColor"
        settings["PROVISIONING_PROFILE_SPECIFIER"] = "$(APP_PROFILE_NAME)"
    else:
        settings["PROVISIONING_PROFILE_SPECIFIER"] = "$(WIDGET_PROFILE_NAME)"
    phases = [phase(name + "Sources", "PBXSourcesBuildPhase", [refs[p] for p in sources]),
              phase(name + "Frameworks", "PBXFrameworksBuildPhase", packages, packages=True),
              phase(name + "Resources", "PBXResourcesBuildPhase", [] if extension else [assets, refs["HabitBotany/PrivacyInfo.xcprivacy"]] + sound_refs)]
    if not extension:
        phases.append(embed)
    # The RevenueCat Test Store key reaches Debug builds only: the SDK deliberately crashes release
    # builds (TestFlight, App Store) configured with a Test Store key.
    per_mode = None if extension else {"Debug": {"HB_REVENUECAT_TEST_KEY": "$(REVENUECAT_TEST_API_KEY)"},
                                       "Release": {"HB_REVENUECAT_TEST_KEY": ""}}
    obj(key, "PBXNativeTarget", buildConfigurationList=config_list(name, settings, per_mode=per_mode), buildPhases=phases,
        buildRules=[], dependencies=[] if extension else [dependency], name=name, packageProductDependencies=packages,
        productName=name, productReference=product,
        productType="com.apple.product-type.app-extension" if extension else "com.apple.product-type.application")

target("HabitBotany", "appTarget", app_product, app_sources + shared, app_packages)
target("HabitBotanyWidget", "widgetTarget", widget_product, widget_sources + shared, widget_packages, True)

# UI tests (purchase flow against the RevenueCat Test Store). Built only by `xcodebuild test`.
app_proxy = obj("appProxyForUITests", "PBXContainerItemProxy", containerPortal=project_id, proxyType=1, remoteGlobalIDString=app_id, remoteInfo="HabitBotany")
app_dependency = obj("appDependencyForUITests", "PBXTargetDependency", target=app_id, targetProxy=app_proxy)
uitest_settings = {
    "PRODUCT_NAME": "$(TARGET_NAME)", "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_ID).uitests",
    "TEST_TARGET_NAME": "HabitBotany", "GENERATE_INFOPLIST_FILE": "YES", "CODE_SIGN_STYLE": "Automatic",
    "TARGETED_DEVICE_FAMILY": "1,2", "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator", "SUPPORTS_MACCATALYST": "NO",
    "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks"],
}
obj("uitestTarget", "PBXNativeTarget", buildConfigurationList=config_list("HabitBotanyUITests", uitest_settings),
    buildPhases=[phase("HabitBotanyUITestsSources", "PBXSourcesBuildPhase", [refs[p] for p in uitest_sources]),
                 phase("HabitBotanyUITestsFrameworks", "PBXFrameworksBuildPhase", []),
                 phase("HabitBotanyUITestsResources", "PBXResourcesBuildPhase", [])],
    buildRules=[], dependencies=[app_dependency], name="HabitBotanyUITests", packageProductDependencies=[],
    productName="HabitBotanyUITests", productReference=uitest_product, productType="com.apple.product-type.bundle.ui-testing")
obj("project", "PBXProject", attributes={"BuildIndependentTargetsInParallel": "YES", "LastUpgradeCheck": "1600",
    "TargetAttributes": {app_id: {"CreatedOnToolsVersion": "16.0", "SystemCapabilities": {"com.apple.ApplicationGroups.iOS": {"enabled": 1}, "com.apple.Push": {"enabled": 1}}}, widget_id: {"CreatedOnToolsVersion": "16.0"}, uitest_id: {"CreatedOnToolsVersion": "16.0", "TestTargetID": app_id}}},
    buildConfigurationList=project_configs, compatibilityVersion="Xcode 14.0", developmentRegion="en", hasScannedForEncodings=0,
    knownRegions=["en", "Base"], mainGroup=main_group, productRefGroup=products,
    packageReferences=[core, rc, onesignal], projectDirPath="", projectRoot="", targets=[app_id, widget_id, uitest_id])

def encode(value, depth=0):
    if isinstance(value, dict):
        return "{\n" + "".join("\t" * (depth + 1) + json.dumps(str(k)) + " = " + encode(v, depth + 1) + ";\n" for k, v in value.items()) + "\t" * depth + "}"
    if isinstance(value, list):
        return "(" + ", ".join(encode(v, depth) for v in value) + ("," if value else "") + ")"
    if isinstance(value, int):
        return str(value)
    return json.dumps(value)

project = ROOT / "HabitBotany.xcodeproj"
project.mkdir(exist_ok=True)
(project / "project.pbxproj").write_text("// !$*UTF8*$!\n" + encode({"archiveVersion": 1, "classes": {}, "objectVersion": 56, "objects": objects, "rootObject": project_id}) + "\n", encoding="utf-8")
scheme_dir = project / "xcshareddata/xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
ref = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{app_id}" BuildableName="HabitBotany.app" BlueprintName="HabitBotany" ReferencedContainer="container:HabitBotany.xcodeproj"/>'
uitest_ref = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uitest_id}" BuildableName="HabitBotanyUITests.xctest" BlueprintName="HabitBotanyUITests" ReferencedContainer="container:HabitBotany.xcodeproj"/>'
(scheme_dir / "HabitBotany.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref}</BuildActionEntry></BuildActionEntries></BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO">{uitest_ref}</TestableReference></Testables></TestAction>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></LaunchAction>
  <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></ProfileAction>
  <AnalyzeAction buildConfiguration="Debug"/>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''', encoding="utf-8")
workspace = project / "project.xcworkspace"
workspace.mkdir(exist_ok=True)
(workspace / "contents.xcworkspacedata").write_text('<?xml version="1.0" encoding="UTF-8"?><Workspace version="1.0"><FileRef location="self:"/></Workspace>', encoding="utf-8")
print(f"Generated {len(objects)} project objects, app and widget targets, shared scheme, and property lists.")
