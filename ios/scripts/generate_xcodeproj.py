#!/usr/bin/env python3
"""Generate ios/YBAB.xcodeproj without XcodeGen. Safe to re-run."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROJ = ROOT / "YBAB.xcodeproj"
PROJ.mkdir(exist_ok=True)

IDS = {
    "project": "A10000000000000000000001",
    "app": "A10000000000000000000002",
    "widget": "A10000000000000000000003",
    "app_sources": "A10000000000000000000004",
    "widget_sources": "A10000000000000000000005",
    "app_frameworks": "A10000000000000000000006",
    "widget_frameworks": "A10000000000000000000007",
    "app_resources": "A10000000000000000000008",
    "embed": "A10000000000000000000009",
    "app_product": "A1000000000000000000000A",
    "widget_product": "A1000000000000000000000B",
    "main_group": "A1000000000000000000000C",
    "products": "A1000000000000000000000D",
    "ybab_group": "A1000000000000000000000E",
    "widget_group": "A1000000000000000000000F",
    "shared_group": "A10000000000000000000010",
    "proj_configs": "A10000000000000000000011",
    "app_configs": "A10000000000000000000012",
    "widget_configs": "A10000000000000000000013",
    "proj_debug": "A10000000000000000000014",
    "proj_release": "A10000000000000000000015",
    "app_debug": "A10000000000000000000016",
    "app_release": "A10000000000000000000017",
    "widget_debug": "A10000000000000000000018",
    "widget_release": "A10000000000000000000019",
    "dep": "A1000000000000000000001A",
    "dep_proxy": "A1000000000000000000001B",
    "assets": "A1000000000000000000001C",
    "assets_build": "A1000000000000000000001D",
    "embed_build": "A1000000000000000000001E",
    "tests": "A100000000000000000000A1",
    "tests_sources": "A100000000000000000000A2",
    "tests_frameworks": "A100000000000000000000A3",
    "tests_resources": "A100000000000000000000A4",
    "tests_product": "A100000000000000000000A5",
    "tests_group": "A100000000000000000000A6",
    "tests_configs": "A100000000000000000000A7",
    "tests_debug": "A100000000000000000000A8",
    "tests_release": "A100000000000000000000A9",
    "content": "A100000000000000000000AA",
    "content_build": "A100000000000000000000AB",
    "content_test_build": "A100000000000000000000AC",
    "resources_group": "A100000000000000000000AD",
}

app_files = sorted((ROOT / "YBAB").glob("*.swift"))
widget_files = sorted((ROOT / "YBABWidget").glob("*.swift"))
shared_files = sorted((ROOT / "Shared").glob("*.swift"))
test_files = sorted((ROOT / "YBABTests").glob("*.swift"))
test_support = [
    ROOT / "YBAB" / "AgeMath.swift",
    ROOT / "YBAB" / "ContentLibrary.swift",
    ROOT / "YBAB" / "Models.swift",
    ROOT / "YBAB" / "FamilyModels.swift",
    ROOT / "YBAB" / "AdaptiveLayout.swift",
    ROOT / "Shared" / "TrackerCore.swift",
    ROOT / "Shared" / "FeedPresetStore.swift",
    ROOT / "Shared" / "VolumeEntryMath.swift",
    ROOT / "Shared" / "FeedIntentNormalizer.swift",
    ROOT / "Shared" / "PendingLogQueue.swift",
    ROOT / "Shared" / "FirstFoodsCatalog.swift",
    ROOT / "YBAB" / "SolidsCore.swift",
    ROOT / "YBAB" / "SleepCore.swift",
    ROOT / "YBAB" / "WHOGrowthData.swift",
    ROOT / "YBAB" / "GrowthMath.swift",
    ROOT / "YBAB" / "ActivityMath.swift",
    ROOT / "YBAB" / "HealthMath.swift",
    ROOT / "YBAB" / "ReminderMath.swift",
]

file_ids = {}
build_ids = {}
n = 0x100


def next_id():
    global n
    n += 1
    return f"A1000000000000000000{n:04X}"


for p in app_files + widget_files + shared_files + test_files:
    file_ids[str(p.relative_to(ROOT))] = next_id()
    build_ids[("app", str(p.relative_to(ROOT)))] = next_id()
    build_ids[("widget", str(p.relative_to(ROOT)))] = next_id()
    build_ids[("tests", str(p.relative_to(ROOT)))] = next_id()

for p in test_support:
    rel = str(p.relative_to(ROOT))
    if rel not in file_ids:
        file_ids[rel] = next_id()
    build_ids[("tests", rel)] = next_id()


def fileref(rel, name=None, last="sourcecode.swift"):
    return f'\t\t{file_ids[rel]} /* {name or Path(rel).name} */ = {{isa = PBXFileReference; lastKnownFileType = {last}; path = {Path(rel).name}; sourceTree = "<group>"; }};'


pbx = []
pbx.append("// !$*UTF8*$!")
pbx.append("{")
pbx.append("\tarchiveVersion = 1;")
pbx.append("\tclasses = {};")
pbx.append("\tobjectVersion = 56;")
pbx.append("\tobjects = {")
pbx.append("")
pbx.append("/* Begin PBXBuildFile section */")
for p in app_files + shared_files:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t{build_ids[('app', rel)]} /* {p.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ids[rel]} /* {p.name} */; }};")
for p in widget_files + shared_files:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t{build_ids[('widget', rel)]} /* {p.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ids[rel]} /* {p.name} */; }};")
for p in test_files + test_support:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t{build_ids[('tests', rel)]} /* {p.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ids[rel]} /* {p.name} */; }};")
pbx.append(f"\t\t{IDS['assets_build']} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {IDS['assets']} /* Assets.xcassets */; }};")
pbx.append(f"\t\t{IDS['content_build']} /* content.json in Resources */ = {{isa = PBXBuildFile; fileRef = {IDS['content']} /* content.json */; }};")
pbx.append(f"\t\t{IDS['content_test_build']} /* content.json in Resources */ = {{isa = PBXBuildFile; fileRef = {IDS['content']} /* content.json */; }};")
pbx.append(f"\t\t{IDS['embed_build']} /* YBABWidget.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {IDS['widget_product']} /* YBABWidget.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")
pbx.append("/* End PBXBuildFile section */\n")

pbx.append("/* Begin PBXContainerItemProxy section */")
pbx.append(f"\t\t{IDS['dep_proxy']} /* PBXContainerItemProxy */ = {{")
pbx.append("\t\t\tisa = PBXContainerItemProxy;")
pbx.append(f"\t\t\tcontainerPortal = {IDS['project']} /* Project object */;")
pbx.append("\t\t\tproxyType = 1;")
pbx.append(f"\t\t\tremoteGlobalIDString = {IDS['widget']};")
pbx.append("\t\t\tremoteInfo = YBABWidget;")
pbx.append("\t\t};")
pbx.append("/* End PBXContainerItemProxy section */\n")

pbx.append("/* Begin PBXCopyFilesBuildPhase section */")
pbx.append(f"\t\t{IDS['embed']} /* Embed Foundation Extensions */ = {{")
pbx.append("\t\t\tisa = PBXCopyFilesBuildPhase;")
pbx.append("\t\t\tbuildActionMask = 2147483647;")
pbx.append("\t\t\tdstPath = \"\";")
pbx.append("\t\t\tdstSubfolderSpec = 13;")
pbx.append("\t\t\tfiles = (")
pbx.append(f"\t\t\t\t{IDS['embed_build']} /* YBABWidget.appex in Embed Foundation Extensions */,")
pbx.append("\t\t\t);")
pbx.append("\t\t\tname = \"Embed Foundation Extensions\";")
pbx.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
pbx.append("\t\t};")
pbx.append("/* End PBXCopyFilesBuildPhase section */\n")

pbx.append("/* Begin PBXFileReference section */")
pbx.append(f"\t\t{IDS['app_product']} /* YBAB.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = YBAB.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
pbx.append(f"\t\t{IDS['widget_product']} /* YBABWidget.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = YBABWidget.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
pbx.append(f"\t\t{IDS['tests_product']} /* YBABTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = YBABTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};")
pbx.append(f"\t\t{IDS['assets']} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
pbx.append(f"\t\t{IDS['content']} /* content.json */ = {{isa = PBXFileReference; lastKnownFileType = text.json; path = content.json; sourceTree = \"<group>\"; }};")
for p in app_files + widget_files + shared_files + test_files:
    pbx.append(fileref(str(p.relative_to(ROOT))))
pbx.append(f"\t\tA100000000000000000000F1 /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
pbx.append(f"\t\tA100000000000000000000F2 /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
pbx.append("/* End PBXFileReference section */\n")

pbx.append("/* Begin PBXFrameworksBuildPhase section */")
for key in ("app_frameworks", "widget_frameworks", "tests_frameworks"):
    pbx.append(f"\t\t{IDS[key]} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};")
pbx.append("/* End PBXFrameworksBuildPhase section */\n")


def group(id_, name, children, path=None):
    pbx.append(f"\t\t{id_} /* {name} */ = {{")
    pbx.append("\t\t\tisa = PBXGroup;")
    pbx.append("\t\t\tchildren = (")
    for c in children:
        pbx.append(f"\t\t\t\t{c},")
    pbx.append("\t\t\t);")
    if path:
        pbx.append(f"\t\t\tpath = {path};")
    else:
        pbx.append(f"\t\t\tname = {name};")
    pbx.append("\t\t\tsourceTree = \"<group>\";")
    pbx.append("\t\t};")


pbx.append("/* Begin PBXGroup section */")
group(IDS["main_group"], "root", [
    f"{IDS['ybab_group']} /* YBAB */",
    f"{IDS['widget_group']} /* YBABWidget */",
    f"{IDS['shared_group']} /* Shared */",
    f"{IDS['tests_group']} /* YBABTests */",
    f"{IDS['products']} /* Products */",
])
group(IDS["products"], "Products", [
    f"{IDS['app_product']} /* YBAB.app */",
    f"{IDS['widget_product']} /* YBABWidget.appex */",
    f"{IDS['tests_product']} /* YBABTests.xctest */",
], path="Products")
group(IDS["ybab_group"], "YBAB", [f"{file_ids[str(p.relative_to(ROOT))]} /* {p.name} */" for p in app_files] + [
    f"{IDS['assets']} /* Assets.xcassets */",
    f"{IDS['resources_group']} /* Resources */",
    "A100000000000000000000F1 /* Info.plist */",
], path="YBAB")
group(IDS["resources_group"], "Resources", [
    f"{IDS['content']} /* content.json */",
], path="Resources")
group(IDS["widget_group"], "YBABWidget", [f"{file_ids[str(p.relative_to(ROOT))]} /* {p.name} */" for p in widget_files] + [
    "A100000000000000000000F2 /* Info.plist */",
], path="YBABWidget")
group(IDS["shared_group"], "Shared", [f"{file_ids[str(p.relative_to(ROOT))]} /* {p.name} */" for p in shared_files], path="Shared")
group(IDS["tests_group"], "YBABTests", [f"{file_ids[str(p.relative_to(ROOT))]} /* {p.name} */" for p in test_files], path="YBABTests")
pbx.append("/* End PBXGroup section */\n")

pbx.append("/* Begin PBXNativeTarget section */")
pbx.append(f"\t\t{IDS['app']} /* YBAB */ = {{")
pbx.append("\t\t\tisa = PBXNativeTarget;")
pbx.append(f"\t\t\tbuildConfigurationList = {IDS['app_configs']} /* Build configuration list for PBXNativeTarget \"YBAB\" */;")
pbx.append("\t\t\tbuildPhases = (")
pbx.append(f"\t\t\t\t{IDS['app_sources']} /* Sources */,")
pbx.append(f"\t\t\t\t{IDS['app_frameworks']} /* Frameworks */,")
pbx.append(f"\t\t\t\t{IDS['app_resources']} /* Resources */,")
pbx.append(f"\t\t\t\t{IDS['embed']} /* Embed Foundation Extensions */,")
pbx.append("\t\t\t);")
pbx.append("\t\t\tbuildRules = ();")
pbx.append("\t\t\tdependencies = (")
pbx.append(f"\t\t\t\t{IDS['dep']} /* PBXTargetDependency */,")
pbx.append("\t\t\t);")
pbx.append("\t\t\tname = YBAB;")
pbx.append("\t\t\tproductName = YBAB;")
pbx.append(f"\t\t\tproductReference = {IDS['app_product']} /* YBAB.app */;")
pbx.append("\t\t\tproductType = \"com.apple.product-type.application\";")
pbx.append("\t\t};")
pbx.append(f"\t\t{IDS['widget']} /* YBABWidget */ = {{")
pbx.append("\t\t\tisa = PBXNativeTarget;")
pbx.append(f"\t\t\tbuildConfigurationList = {IDS['widget_configs']} /* Build configuration list for PBXNativeTarget \"YBABWidget\" */;")
pbx.append("\t\t\tbuildPhases = (")
pbx.append(f"\t\t\t\t{IDS['widget_sources']} /* Sources */,")
pbx.append(f"\t\t\t\t{IDS['widget_frameworks']} /* Frameworks */,")
pbx.append("\t\t\t);")
pbx.append("\t\t\tbuildRules = ();")
pbx.append("\t\t\tdependencies = ();")
pbx.append("\t\t\tname = YBABWidget;")
pbx.append("\t\t\tproductName = YBABWidget;")
pbx.append(f"\t\t\tproductReference = {IDS['widget_product']} /* YBABWidget.appex */;")
pbx.append("\t\t\tproductType = \"com.apple.product-type.app-extension\";")
pbx.append("\t\t};")
pbx.append(f"\t\t{IDS['tests']} /* YBABTests */ = {{")
pbx.append("\t\t\tisa = PBXNativeTarget;")
pbx.append(f"\t\t\tbuildConfigurationList = {IDS['tests_configs']} /* Build configuration list for PBXNativeTarget \"YBABTests\" */;")
pbx.append("\t\t\tbuildPhases = (")
pbx.append(f"\t\t\t\t{IDS['tests_sources']} /* Sources */,")
pbx.append(f"\t\t\t\t{IDS['tests_frameworks']} /* Frameworks */,")
pbx.append(f"\t\t\t\t{IDS['tests_resources']} /* Resources */,")
pbx.append("\t\t\t);")
pbx.append("\t\t\tbuildRules = ();")
pbx.append("\t\t\tdependencies = ();")
pbx.append("\t\t\tname = YBABTests;")
pbx.append("\t\t\tproductName = YBABTests;")
pbx.append(f"\t\t\tproductReference = {IDS['tests_product']} /* YBABTests.xctest */;")
pbx.append("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
pbx.append("\t\t};")
pbx.append("/* End PBXNativeTarget section */\n")

pbx.append("/* Begin PBXProject section */")
pbx.append(f"\t\t{IDS['project']} /* Project object */ = {{")
pbx.append("\t\t\tisa = PBXProject;")
pbx.append("\t\t\tattributes = { LastUpgradeCheck = 1500; BuildIndependentTargetsInParallel = 1; };")
pbx.append(f"\t\t\tbuildConfigurationList = {IDS['proj_configs']} /* Build configuration list for PBXProject \"YBAB\" */;")
pbx.append("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
pbx.append("\t\t\tdevelopmentRegion = en;")
pbx.append("\t\t\thasScannedForEncodings = 0;")
pbx.append("\t\t\tknownRegions = (en, Base);")
pbx.append(f"\t\t\tmainGroup = {IDS['main_group']};")
pbx.append(f"\t\t\tproductRefGroup = {IDS['products']} /* Products */;")
pbx.append("\t\t\tprojectDirPath = \"\";")
pbx.append("\t\t\tprojectRoot = \"\";")
pbx.append("\t\t\ttargets = (")
pbx.append(f"\t\t\t\t{IDS['app']} /* YBAB */,")
pbx.append(f"\t\t\t\t{IDS['widget']} /* YBABWidget */,")
pbx.append(f"\t\t\t\t{IDS['tests']} /* YBABTests */,")
pbx.append("\t\t\t);")
pbx.append("\t\t};")
pbx.append("/* End PBXProject section */\n")

pbx.append("/* Begin PBXResourcesBuildPhase section */")
pbx.append(f"\t\t{IDS['app_resources']} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({IDS['assets_build']} /* Assets.xcassets in Resources */, {IDS['content_build']} /* content.json in Resources */,); runOnlyForDeploymentPostprocessing = 0; }};")
pbx.append(f"\t\t{IDS['tests_resources']} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({IDS['content_test_build']} /* content.json in Resources */,); runOnlyForDeploymentPostprocessing = 0; }};")
pbx.append("/* End PBXResourcesBuildPhase section */\n")

pbx.append("/* Begin PBXSourcesBuildPhase section */")
pbx.append(f"\t\t{IDS['app_sources']} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (")
for p in app_files + shared_files:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t\t{build_ids[('app', rel)]} /* {p.name} in Sources */,")
pbx.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
pbx.append(f"\t\t{IDS['widget_sources']} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (")
for p in widget_files + shared_files:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t\t{build_ids[('widget', rel)]} /* {p.name} in Sources */,")
pbx.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
pbx.append(f"\t\t{IDS['tests_sources']} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (")
for p in test_files + test_support:
    rel = str(p.relative_to(ROOT))
    pbx.append(f"\t\t\t{build_ids[('tests', rel)]} /* {p.name} in Sources */,")
pbx.append("\t\t); runOnlyForDeploymentPostprocessing = 0; };")
pbx.append("/* End PBXSourcesBuildPhase section */\n")

pbx.append("/* Begin PBXTargetDependency section */")
pbx.append(f"\t\t{IDS['dep']} /* PBXTargetDependency */ = {{isa = PBXTargetDependency; target = {IDS['widget']} /* YBABWidget */; targetProxy = {IDS['dep_proxy']} /* PBXContainerItemProxy */; }};")
pbx.append("/* End PBXTargetDependency section */\n")

common_proj = """
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				GCC_NO_COMMON_BLOCKS = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 17.0;
				SDKROOT = iphoneos;
				SWIFT_VERSION = 5.9;
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""

pbx.append("/* Begin XCBuildConfiguration section */")
pbx.append(f"\t\t{IDS['proj_debug']} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{common_proj}\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n\t\t\t}}; name = Debug; }};")
pbx.append(f"\t\t{IDS['proj_release']} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{common_proj}\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n\t\t\t}}; name = Release; }};")

app_settings = """
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = YBAB/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = \"Little Bean\";
				LD_RUNPATH_SEARCH_PATHS = \"$(inherited) @executable_path/Frameworks\";
				MARKETING_VERSION = 6.0.0;
				PRODUCT_BUNDLE_IDENTIFIER = app.ybab.tracker;
				PRODUCT_NAME = \"$(TARGET_NAME)\";
				SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";
				SUPPORTS_MACCATALYST = NO;
				SWIFT_EMIT_LOC_STRINGS = YES;
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""
widget_settings = """
				APPLICATION_EXTENSION_API_ONLY = YES;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = YBABWidget/Info.plist;
				INFOPLIST_KEY_CFBundleDisplayName = \"Little Bean Live Feed\";
				LD_RUNPATH_SEARCH_PATHS = \"$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks\";
				MARKETING_VERSION = 6.0.0;
				PRODUCT_BUNDLE_IDENTIFIER = app.ybab.tracker.widget;
				PRODUCT_NAME = \"$(TARGET_NAME)\";
				SKIP_INSTALL = YES;
				SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";
				SWIFT_EMIT_LOC_STRINGS = YES;
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""
tests_settings = """
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				GENERATE_INFOPLIST_FILE = YES;
				LD_RUNPATH_SEARCH_PATHS = \"$(inherited) @executable_path/Frameworks @loader_path/Frameworks\";
				MARKETING_VERSION = 6.0.0;
				PRODUCT_BUNDLE_IDENTIFIER = app.ybab.tracker.tests;
				PRODUCT_NAME = \"$(TARGET_NAME)\";
				SUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";
				SWIFT_EMIT_LOC_STRINGS = NO;
				TARGETED_DEVICE_FAMILY = \"1,2\";
"""
pbx.append(f"\t\t{IDS['app_debug']} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{app_settings}\t\t\t}}; name = Debug; }};")
pbx.append(f"\t\t{IDS['app_release']} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{app_settings}\t\t\t}}; name = Release; }};")
pbx.append(f"\t\t{IDS['widget_debug']} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{widget_settings}\t\t\t}}; name = Debug; }};")
pbx.append(f"\t\t{IDS['widget_release']} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{widget_settings}\t\t\t}}; name = Release; }};")
pbx.append(f"\t\t{IDS['tests_debug']} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{tests_settings}\t\t\t}}; name = Debug; }};")
pbx.append(f"\t\t{IDS['tests_release']} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{tests_settings}\t\t\t}}; name = Release; }};")
pbx.append("/* End XCBuildConfiguration section */\n")

pbx.append("/* Begin XCConfigurationList section */")
pbx.append(f"\t\t{IDS['proj_configs']} = {{isa = XCConfigurationList; buildConfigurations = ({IDS['proj_debug']} /* Debug */, {IDS['proj_release']} /* Release */); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};")
pbx.append(f"\t\t{IDS['app_configs']} = {{isa = XCConfigurationList; buildConfigurations = ({IDS['app_debug']} /* Debug */, {IDS['app_release']} /* Release */); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};")
pbx.append(f"\t\t{IDS['widget_configs']} = {{isa = XCConfigurationList; buildConfigurations = ({IDS['widget_debug']} /* Debug */, {IDS['widget_release']} /* Release */); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};")
pbx.append(f"\t\t{IDS['tests_configs']} = {{isa = XCConfigurationList; buildConfigurations = ({IDS['tests_debug']} /* Debug */, {IDS['tests_release']} /* Release */); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};")
pbx.append("/* End XCConfigurationList section */")
pbx.append("\t};")
pbx.append(f"\trootObject = {IDS['project']} /* Project object */;")
pbx.append("}")

(PROJ / "project.pbxproj").write_text("\n".join(pbx) + "\n")

scheme_dir = PROJ / "xcshareddata" / "xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
(scheme_dir / "YBAB.xcscheme").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1500" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{IDS['app']}" BuildableName="YBAB.app" BlueprintName="YBAB" ReferencedContainer="container:YBAB.xcodeproj"/>
      </BuildActionEntry>
      <BuildActionEntry buildForTesting="YES" buildForRunning="NO" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{IDS['tests']}" BuildableName="YBABTests.xctest" BlueprintName="YBABTests" ReferencedContainer="container:YBAB.xcodeproj"/>
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
    <Testables>
      <TestableReference skipped="NO">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{IDS['tests']}" BuildableName="YBABTests.xctest" BlueprintName="YBABTests" ReferencedContainer="container:YBAB.xcodeproj"/>
      </TestableReference>
    </Testables>
  </TestAction>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{IDS['app']}" BuildableName="YBAB.app" BlueprintName="YBAB" ReferencedContainer="container:YBAB.xcodeproj"/>
    </BuildableProductRunnable>
  </LaunchAction>
</Scheme>
""")
print(f"Wrote {PROJ / 'project.pbxproj'}")
