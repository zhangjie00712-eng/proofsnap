#!/usr/bin/env python3
"""Generate a clean, self-contained ProofSnap.xcodeproj using only Python stdlib."""
import hashlib
import pathlib

ROOT = pathlib.Path("/Users/zhangjie/Desktop/anti/ProofSnap")
XCODEPROJ = ROOT / "ProofSnap.xcodeproj"
WORKSPACE = XCODEPROJ / "project.xcworkspace"
SCHEMES = XCODEPROJ / "xcshareddata" / "xcschemes"


def pbx_id(seed: str) -> str:
    return hashlib.sha1(seed.encode("utf-8")).hexdigest()[:24].upper()


def rel(path: pathlib.Path) -> str:
    return path.relative_to(ROOT).as_posix()


def main():
    proofkit_swift = sorted((ROOT / "Sources" / "ProofKit").rglob("*.swift"))
    app_swift = sorted((ROOT / "ProofSnapApp").rglob("*.swift"))
    all_swift = proofkit_swift + app_swift

    l10n_langs = ["en", "de", "es", "fr"]

    objects = []
    def add_obj(oid: str, body: str):
        objects.append(f"\t\t{oid} = {{\n{body}\n\t\t}};")

    # Core IDs
    id_project = pbx_id("PBXProject:ProofSnap")
    id_main_group = pbx_id("PBXGroup:Main")
    id_products_group = pbx_id("PBXGroup:Products")
    id_proofkit_group = pbx_id("PBXGroup:ProofKit")
    id_app_group = pbx_id("PBXGroup:ProofSnapApp")
    id_resources_group = pbx_id("PBXGroup:Resources")
    id_target = pbx_id("PBXNativeTarget:ProofSnap")
    id_product_ref = pbx_id("PBXFileReference:ProofSnap.app")
    id_sources_phase = pbx_id("PBXSourcesBuildPhase:ProofSnap")
    id_frameworks_phase = pbx_id("PBXFrameworksBuildPhase:ProofSnap")
    id_resources_phase = pbx_id("PBXResourcesBuildPhase:ProofSnap")
    id_proj_cfg_list = pbx_id("XCConfigurationList:Project")
    id_tgt_cfg_list = pbx_id("XCConfigurationList:Target")
    id_proj_debug = pbx_id("XCBuildConfiguration:Project:Debug")
    id_proj_release = pbx_id("XCBuildConfiguration:Project:Release")
    id_tgt_debug = pbx_id("XCBuildConfiguration:Target:Debug")
    id_tgt_release = pbx_id("XCBuildConfiguration:Target:Release")

    # File refs & build files for Swift sources
    source_build_ids = []
    proofkit_file_ids = []
    app_file_ids = []

    for f in all_swift:
        rpath = rel(f)
        fid = pbx_id(f"FileRef:{rpath}")
        bid = pbx_id(f"BuildFile:{rpath}")
        add_obj(fid, (
            f"\t\t\tisa = PBXFileReference;\n"
            f"\t\t\tlastKnownFileType = sourcecode.swift;\n"
            f"\t\t\tname = \"{f.name}\";\n"
            f"\t\t\tpath = \"{rpath}\";\n"
            f"\t\t\tsourceTree = SOURCE_ROOT;"
        ))
        add_obj(bid, (
            f"\t\t\tisa = PBXBuildFile;\n"
            f"\t\t\tfileRef = {fid};"
        ))
        source_build_ids.append((bid, rpath))
        if f in proofkit_swift:
            proofkit_file_ids.append((fid, rpath))
        else:
            app_file_ids.append((fid, rpath))

    # Resource file refs
    id_infoplist = pbx_id("FileRef:Info.plist")
    add_obj(id_infoplist, (
        "\t\t\tisa = PBXFileReference;\n"
        "\t\t\tlastKnownFileType = text.plist.xml;\n"
        "\t\t\tname = \"Info.plist\";\n"
        "\t\t\tpath = \"ProofSnapApp/Resources/Info.plist\";\n"
        "\t\t\tsourceTree = SOURCE_ROOT;"
    ))

    id_assets = pbx_id("FileRef:Assets.xcassets")
    id_assets_build = pbx_id("BuildFile:Assets.xcassets")
    add_obj(id_assets, (
        "\t\t\tisa = PBXFileReference;\n"
        "\t\t\tlastKnownFileType = folder.assetcatalog;\n"
        "\t\t\tname = \"Assets.xcassets\";\n"
        "\t\t\tpath = \"ProofSnapApp/Resources/Assets.xcassets\";\n"
        "\t\t\tsourceTree = SOURCE_ROOT;"
    ))
    add_obj(id_assets_build, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {id_assets};")

    id_storekit = pbx_id("FileRef:ProofSnap.storekit")
    id_storekit_build = pbx_id("BuildFile:ProofSnap.storekit")
    add_obj(id_storekit, (
        "\t\t\tisa = PBXFileReference;\n"
        "\t\t\tlastKnownFileType = text;\n"
        "\t\t\tname = \"ProofSnap.storekit\";\n"
        "\t\t\tpath = \"ProofSnapApp/Resources/ProofSnap.storekit\";\n"
        "\t\t\tsourceTree = SOURCE_ROOT;"
    ))
    add_obj(id_storekit_build, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {id_storekit};")

    id_privacy = pbx_id("FileRef:PrivacyInfo.xcprivacy")
    id_privacy_build = pbx_id("BuildFile:PrivacyInfo.xcprivacy")
    add_obj(id_privacy, (
        "\t\t\tisa = PBXFileReference;\n"
        "\t\t\tlastKnownFileType = text.xml;\n"
        "\t\t\tname = \"PrivacyInfo.xcprivacy\";\n"
        "\t\t\tpath = \"ProofSnapApp/Resources/PrivacyInfo.xcprivacy\";\n"
        "\t\t\tsourceTree = SOURCE_ROOT;"
    ))
    add_obj(id_privacy_build, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {id_privacy};")

    # Localization variant group (Localizable.strings)
    id_l10n_group = pbx_id("PBXVariantGroup:Localizable.strings")
    id_l10n_build = pbx_id("BuildFile:Localizable.strings")
    l10n_children = []
    for lang in l10n_langs:
        rpath = f"ProofSnapApp/Resources/{lang}.lproj/Localizable.strings"
        fid = pbx_id(f"FileRef:{rpath}")
        add_obj(fid, (
            f"\t\t\tisa = PBXFileReference;\n"
            f"\t\t\tlastKnownFileType = text.plist.strings;\n"
            f"\t\t\tname = {lang};\n"
            f"\t\t\tpath = \"{rpath}\";\n"
            f"\t\t\tsourceTree = SOURCE_ROOT;"
        ))
        l10n_children.append(fid)

    add_obj(id_l10n_group, (
        "\t\t\tisa = PBXVariantGroup;\n"
        "\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{cid}," for cid in l10n_children) + "\n\t\t\t);\n"
        "\t\t\tname = Localizable.strings;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_l10n_build, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {id_l10n_group};")

    # Localization variant group (InfoPlist.strings)
    id_infoplist_l10n_group = pbx_id("PBXVariantGroup:InfoPlist.strings")
    id_infoplist_l10n_build = pbx_id("BuildFile:InfoPlist.strings")
    infoplist_l10n_children = []
    for lang in l10n_langs:
        rpath = f"ProofSnapApp/Resources/{lang}.lproj/InfoPlist.strings"
        fid = pbx_id(f"FileRef:{rpath}")
        add_obj(fid, (
            f"\t\t\tisa = PBXFileReference;\n"
            f"\t\t\tlastKnownFileType = text.plist.strings;\n"
            f"\t\t\tname = {lang};\n"
            f"\t\t\tpath = \"{rpath}\";\n"
            f"\t\t\tsourceTree = SOURCE_ROOT;"
        ))
        infoplist_l10n_children.append(fid)

    add_obj(id_infoplist_l10n_group, (
        "\t\t\tisa = PBXVariantGroup;\n"
        "\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{cid}," for cid in infoplist_l10n_children) + "\n\t\t\t);\n"
        "\t\t\tname = InfoPlist.strings;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_infoplist_l10n_build, f"\t\t\tisa = PBXBuildFile;\n\t\t\tfileRef = {id_infoplist_l10n_group};")

    # Product ref
    add_obj(id_product_ref, (
        "\t\t\tisa = PBXFileReference;\n"
        "\t\t\texplicitFileType = wrapper.application;\n"
        "\t\t\tincludeInIndex = 0;\n"
        "\t\t\tpath = ProofSnap.app;\n"
        "\t\t\tsourceTree = BUILT_PRODUCTS_DIR;"
    ))

    # Groups
    add_obj(id_proofkit_group, (
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n" + "\n".join(f"\t\t\t\t{fid}, /* {p} */" for fid, p in proofkit_file_ids) + "\n\t\t\t);\n"
        "\t\t\tname = ProofKit;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_resources_group, (
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"\t\t\t\t{id_infoplist},\n"
        f"\t\t\t\t{id_privacy},\n"
        f"\t\t\t\t{id_assets},\n"
        f"\t\t\t\t{id_storekit},\n"
        f"\t\t\t\t{id_l10n_group},\n"
        f"\t\t\t\t{id_infoplist_l10n_group},\n"
        "\t\t\t);\n"
        "\t\t\tname = Resources;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_app_group, (
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        + "\n".join(f"\t\t\t\t{fid}, /* {p} */" for fid, p in app_file_ids)
        + f"\n\t\t\t\t{id_resources_group},\n"
        "\t\t\t);\n"
        "\t\t\tname = ProofSnapApp;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_products_group, (
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"\t\t\t\t{id_product_ref},\n"
        "\t\t\t);\n"
        "\t\t\tname = Products;\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))
    add_obj(id_main_group, (
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"\t\t\t\t{id_proofkit_group},\n"
        f"\t\t\t\t{id_app_group},\n"
        f"\t\t\t\t{id_products_group},\n"
        "\t\t\t);\n"
        "\t\t\tsourceTree = \"<group>\";"
    ))

    # Build phases
    add_obj(id_sources_phase, (
        "\t\t\tisa = PBXSourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n" + "\n".join(f"\t\t\t\t{bid}, /* {p} */" for bid, p in source_build_ids) + "\n\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;"
    ))
    add_obj(id_frameworks_phase, (
        "\t\t\tisa = PBXFrameworksBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;"
    ))
    add_obj(id_resources_phase, (
        "\t\t\tisa = PBXResourcesBuildPhase;\n"
        "\t\t\tbuildActionMask = 2147483647;\n"
        "\t\t\tfiles = (\n"
        f"\t\t\t\t{id_assets_build},\n"
        f"\t\t\t\t{id_privacy_build},\n"
        f"\t\t\t\t{id_l10n_build},\n"
        f"\t\t\t\t{id_infoplist_l10n_build},\n"
        f"\t\t\t\t{id_storekit_build},\n"
        "\t\t\t);\n"
        "\t\t\trunOnlyForDeploymentPostprocessing = 0;"
    ))

    # Native Target
    add_obj(id_target, (
        "\t\t\tisa = PBXNativeTarget;\n"
        f"\t\t\tbuildConfigurationList = {id_tgt_cfg_list};\n"
        "\t\t\tbuildPhases = (\n"
        f"\t\t\t\t{id_sources_phase},\n"
        f"\t\t\t\t{id_frameworks_phase},\n"
        f"\t\t\t\t{id_resources_phase},\n"
        "\t\t\t);\n"
        "\t\t\tbuildRules = (\n\t\t\t);\n"
        "\t\t\tdependencies = (\n\t\t\t);\n"
        "\t\t\tname = ProofSnap;\n"
        "\t\t\tproductName = ProofSnap;\n"
        f"\t\t\tproductReference = {id_product_ref};\n"
        "\t\t\tproductType = \"com.apple.product-type.application\";"
    ))

    # Project
    add_obj(id_project, (
        "\t\t\tisa = PBXProject;\n"
        "\t\t\tattributes = {\n"
        "\t\t\t\tBuildIndependentTargetsInParallel = 1;\n"
        "\t\t\t\tLastSwiftUpdateCheck = 1500;\n"
        "\t\t\t\tLastUpgradeCheck = 1500;\n"
        "\t\t\t};\n"
        f"\t\t\tbuildConfigurationList = {id_proj_cfg_list};\n"
        "\t\t\tcompatibilityVersion = \"Xcode 14.0\";\n"
        "\t\t\tdevelopmentRegion = en;\n"
        "\t\t\thasScannedForEncodings = 0;\n"
        "\t\t\tknownRegions = (\n"
        "\t\t\t\ten,\n"
        "\t\t\t\tde,\n"
        "\t\t\t\tes,\n"
        "\t\t\t\tfr,\n"
        "\t\t\t\tBase,\n"
        "\t\t\t);\n"
        f"\t\t\tmainGroup = {id_main_group};\n"
        f"\t\t\tproductRefGroup = {id_products_group};\n"
        "\t\t\tprojectDirPath = \"\";\n"
        "\t\t\tprojectRoot = \"\";\n"
        "\t\t\ttargets = (\n"
        f"\t\t\t\t{id_target},\n"
        "\t\t\t);"
    ))

    # Build configurations
    common_project = (
        "\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;\n"
        "\t\t\t\tCLANG_ENABLE_MODULES = YES;\n"
        "\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;\n"
        "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;\n"
        "\t\t\t\tSDKROOT = iphoneos;\n"
        "\t\t\t\tSWIFT_VERSION = 5.0;"
    )
    add_obj(id_proj_debug, (
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{common_project}\n"
        "\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;\n"
        "\t\t\t\tENABLE_TESTABILITY = YES;\n"
        "\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;\n"
        "\t\t\t\tONLY_ACTIVE_ARCH = YES;\n"
        "\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;\n"
        "\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";\n"
        "\t\t\t};\n"
        "\t\t\tname = Debug;"
    ))
    add_obj(id_proj_release, (
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{common_project}\n"
        "\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";\n"
        "\t\t\t\tENABLE_NS_ASSERTIONS = NO;\n"
        "\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n"
        "\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-O\";\n"
        "\t\t\t\tVALIDATE_PRODUCT = YES;\n"
        "\t\t\t};\n"
        "\t\t\tname = Release;"
    ))

    common_target = (
        "\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n"
        "\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;\n"
        "\t\t\t\tCODE_SIGN_STYLE = Automatic;\n"
        "\t\t\t\tCURRENT_PROJECT_VERSION = 1;\n"
        "\t\t\t\tGENERATE_INFOPLIST_FILE = NO;\n"
        "\t\t\t\tINFOPLIST_FILE = ProofSnapApp/Resources/Info.plist;\n"
        "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;\n"
        "\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n"
        "\t\t\t\t\t\"$(inherited)\",\n"
        "\t\t\t\t\t\"@executable_path/Frameworks\",\n"
        "\t\t\t\t);\n"
        "\t\t\t\tMARKETING_VERSION = 1.0.0;\n"
        "\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = io.github.zhangjie00712.snapafter;\n"
        "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";\n"
        "\t\t\t\tSUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";\n"
        "\t\t\t\tSUPPORTS_MACCATALYST = NO;\n"
        "\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;\n"
        "\t\t\t\tSWIFT_VERSION = 5.0;\n"
        "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";"
    )
    add_obj(id_tgt_debug, (
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{common_target}\n"
        "\t\t\t};\n"
        "\t\t\tname = Debug;"
    ))
    add_obj(id_tgt_release, (
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{common_target}\n"
        "\t\t\t};\n"
        "\t\t\tname = Release;"
    ))

    add_obj(id_proj_cfg_list, (
        "\t\t\tisa = XCConfigurationList;\n"
        "\t\t\tbuildConfigurations = (\n"
        f"\t\t\t\t{id_proj_debug},\n"
        f"\t\t\t\t{id_proj_release},\n"
        "\t\t\t);\n"
        "\t\t\tdefaultConfigurationIsVisible = 0;\n"
        "\t\t\tdefaultConfigurationName = Release;"
    ))
    add_obj(id_tgt_cfg_list, (
        "\t\t\tisa = XCConfigurationList;\n"
        "\t\t\tbuildConfigurations = (\n"
        f"\t\t\t\t{id_tgt_debug},\n"
        f"\t\t\t\t{id_tgt_release},\n"
        "\t\t\t);\n"
        "\t\t\tdefaultConfigurationIsVisible = 0;\n"
        "\t\t\tdefaultConfigurationName = Release;"
    ))

    pbxproj = (
        "// !$*UTF8*$!\n"
        "{\n"
        "\tarchiveVersion = 1;\n"
        "\tclasses = {\n\t};\n"
        "\tobjectVersion = 56;\n"
        "\tobjects = {\n"
        + "\n".join(objects)
        + "\n\t};\n"
        f"\trootObject = {id_project};\n"
        "}\n"
    )

    XCODEPROJ.mkdir(parents=True, exist_ok=True)
    WORKSPACE.mkdir(parents=True, exist_ok=True)
    SCHEMES.mkdir(parents=True, exist_ok=True)

    (XCODEPROJ / "project.pbxproj").write_text(pbxproj, encoding="utf-8")

    (WORKSPACE / "contents.xcworkspacedata").write_text(
        """<?xml version="1.0" encoding="UTF-8"?>
<Workspace version = "1.0">
   <FileRef location = "self:">
   </FileRef>
</Workspace>
""",
        encoding="utf-8",
    )

    (SCHEMES / "ProofSnap.xcscheme").write_text(
        f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{id_target}"
               BuildableName = "ProofSnap.app"
               BlueprintName = "ProofSnap"
               ReferencedContainer = "container:ProofSnap.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{id_target}"
            BuildableName = "ProofSnap.app"
            BlueprintName = "ProofSnap"
            ReferencedContainer = "container:ProofSnap.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
      <StoreKitConfigurationFileReference
         identifier = "../../ProofSnapApp/Resources/ProofSnap.storekit">
      </StoreKitConfigurationFileReference>
   </LaunchAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
""",
        encoding="utf-8",
    )

    print(f"Generated ProofSnap.xcodeproj with {len(proofkit_swift)} ProofKit files and {len(app_swift)} app Swift files.")


if __name__ == "__main__":
    main()
