#!/usr/bin/env python3
"""One-off: add the NurseVaultWatchUITests UI-test target to project.pbxproj.

Clones the NurseVaultTests target pattern (synchronized folder, host
dependency, unit-test-style configs) for the watch app. The test file
(WatchUITests/NurseVaultWatchUITests.swift) already existed; only the
target and its scheme entry were missing. Exits cleanly if present.
"""
# NOTE: builtin open() only — pathlib is broken by the studio sandbox shim.
PBX = "NurseVault.xcodeproj/project.pbxproj"
with open(PBX, "r", encoding="utf-8") as _fh:
    _text = _fh.read()
if "C10000000000000000000300 /* NurseVaultWatchUITests */" in _text:
    print("NurseVaultWatchUITests target already present — nothing to do")
    raise SystemExit(0)
lines = _text.splitlines(keepends=True)

def _id(prefix, n):
    v = f"{prefix}{n:022d}"
    assert len(v) == 24, v
    return v

TGT = _id("C1", 300)   # PBXNativeTarget
PROD = _id("C1", 301)  # PBXFileReference (.xctest)
SYNC = _id("C1", 302)  # PBXFileSystemSynchronizedRootGroup
SRC = _id("C1", 303)   # PBXSourcesBuildPhase
FRM = _id("C1", 304)   # PBXFrameworksBuildPhase
BF = _id("C1", 305)    # PBXBuildFile (XCTest.framework)
DEP = _id("C1", 306)   # PBXTargetDependency
CFG = _id("C1", 307)   # XCConfigurationList
DBG = _id("C1", 308)   # XCBuildConfiguration Debug
REL = _id("C1", 309)   # XCBuildConfiguration Release
PROXY = _id("C1", 310) # PBXContainerItemProxy
HOST = "A10000000000000000000121"  # NurseVault Watch target
XCTEST = "A1000000000000000000224" # XCTest.framework file ref

def find_unique(needle, what):
    hits = [i for i, l in enumerate(lines) if needle in l]
    assert len(hits) == 1, f"{what}: expected 1 hit for {needle!r}, got {len(hits)}"
    return hits[0]

def insert_after(needle, block, what):
    lines.insert(find_unique(needle, what) + 1, block)

def insert_before(needle, block, what):
    lines.insert(find_unique(needle, what), block)

insert_after("0233 /* XCTest.framework in Frameworks */ = {isa = PBXBuildFile",
    f"\t\t{BF} /* XCTest.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {XCTEST} /* XCTest.framework */; }};\n",
    "XCTest PBXBuildFile")

insert_before("A1000000000000000000252 /* PBXContainerItemProxy */ = {",
    f"\t\t{PROXY} /* PBXContainerItemProxy */ = {{\n"
    "\t\t\tisa = PBXContainerItemProxy;\n"
    "\t\t\tcontainerPortal = A10000000000000000000101 /* Project object */;\n"
    "\t\t\tproxyType = 1;\n"
    f"\t\t\tremoteGlobalIDString = {HOST};\n"
    "\t\t\tremoteInfo = \"NurseVault Watch\";\n"
    "\t\t};\n\n",
    "host container proxy")

insert_after("A1000000000000000000220 /* NurseVaultUITests.xctest */ = {isa = PBXFileReference",
    f"\t\t{PROD} /* NurseVaultWatchUITests.xctest */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.cfbundle; path = NurseVaultWatchUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};\n",
    ".xctest file reference")

insert_after("A10000000000000000000108 /* Sources/Widget */ = {isa = PBXFileSystemSynchronizedRootGroup",
    f"\t\t{SYNC} /* WatchUITests */ = {{isa = PBXFileSystemSynchronizedRootGroup; explicitFileTypes = {{}}; explicitFolders = (); path = WatchUITests; sourceTree = \"<group>\"; }};\n",
    "synchronized group")

insert_before("/* End PBXFrameworksBuildPhase section */",
    f"\t\t{FRM} /* Frameworks */ = {{\n"
    "\t\t\tisa = PBXFrameworksBuildPhase;\n"
    "\t\t\tbuildActionMask = 2147483647;\n"
    "\t\t\tfiles = (\n"
    f"\t\t\t\t{BF} /* XCTest.framework in Frameworks */,\n"
    "\t\t\t);\n"
    "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
    "\t\t};\n",
    "frameworks phase")

insert_after("A1000000000000000000225 /* AppUITests */,",
    f"\t\t\t\t{SYNC} /* WatchUITests */,\n", "main group child")
insert_after("A1000000000000000000220 /* NurseVaultUITests.xctest */,",
    f"\t\t\t\t{PROD} /* NurseVaultWatchUITests.xctest */,\n", "products child")

insert_before("/* End PBXNativeTarget section */",
    f"\t\t{TGT} /* NurseVaultWatchUITests */ = {{\n"
    "\t\t\tisa = PBXNativeTarget;\n"
    f"\t\t\tbuildConfigurationList = {CFG} /* Build configuration list for PBXNativeTarget \"NurseVaultWatchUITests\" */;\n"
    "\t\t\tbuildPhases = (\n"
    f"\t\t\t\t{SRC} /* Sources */,\n"
    f"\t\t\t\t{FRM} /* Frameworks */,\n"
    "\t\t\t);\n"
    "\t\t\tbuildRules = (\n"
    "\t\t\t);\n"
    "\t\t\tdependencies = (\n"
    f"\t\t\t\t{DEP} /* PBXTargetDependency */,\n"
    "\t\t\t);\n"
    "\t\t\tfileSystemSynchronizedGroups = (\n"
    f"\t\t\t\t{SYNC} /* WatchUITests */,\n"
    "\t\t\t);\n"
    "\t\t\tname = NurseVaultWatchUITests;\n"
    "\t\t\tproductName = NurseVaultWatchUITests;\n"
    f"\t\t\tproductReference = {PROD} /* NurseVaultWatchUITests.xctest */;\n"
    '\t\t\tproductType = "com.apple.product-type.bundle.ui-testing";\n'
    "\t\t};\n",
    "native target")

insert_after("B10000000000000000000300 /* NurseVaultTests */,",
    f"\t\t\t\t{TGT} /* NurseVaultWatchUITests */,\n", "project targets")

insert_before("/* End PBXTargetDependency section */",
    f"\t\t{DEP} /* PBXTargetDependency */ = {{\n"
    "\t\t\tisa = PBXTargetDependency;\n"
    "\t\t\tplatformFilter = watchos;\n"
    f"\t\t\ttarget = {HOST} /* NurseVault Watch */;\n"
    f"\t\t\ttargetProxy = {PROXY} /* PBXContainerItemProxy */;\n"
    "\t\t};\n",
    "target dependency")

insert_before("/* End PBXSourcesBuildPhase section */",
    f"\t\t{SRC} /* Sources */ = {{\n"
    "\t\t\tisa = PBXSourcesBuildPhase;\n"
    "\t\t\tbuildActionMask = 2147483647;\n"
    "\t\t\tfiles = (\n"
    "\t\t\t);\n"
    "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
    "\t\t};\n",
    "sources phase")

def cfg(name, cid):
    return (
        f"\t\t{cid} /* {name} */ = {{\n"
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        "\t\t\t\tBUNDLE_LOADER = \"$(TEST_HOST)\";\n"
        "\t\t\t\tCODE_SIGN_STYLE = Automatic;\n"
        "\t\t\t\tCURRENT_PROJECT_VERSION = 121;\n"
        "\t\t\t\tDEVELOPMENT_TEAM = 2LFBN27WK8;\n"
        "\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n"
        "\t\t\t\tMARKETING_VERSION = 5.15.0;\n"
        "\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.josephwoods.nursevault.watchkitapp.UITests;\n"
        '\t\t\t\tPRODUCT_BUNDLE_PACKAGE_TYPE = com.apple.product-type.bundle.ui-testing;\n'
        "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";\n"
        "\t\t\t\tSDKROOT = auto;\n"
        "\t\t\t\tSUPPORTED_PLATFORMS = \"watchos watchsimulator\";\n"
        "\t\t\t\tSWIFT_VERSION = 6.0;\n"
        "\t\t\t\tTARGETED_DEVICE_FAMILY = 4;\n"
        "\t\t\t\tTEST_HOST = \"$(BUILT_PRODUCTS_DIR)/NurseVault Watch.app/NurseVault Watch\";\n"
        "\t\t\t\tTEST_TARGET_NAME = \"NurseVault Watch\";\n"
        "\t\t\t\tWATCHOS_DEPLOYMENT_TARGET = 10.0;\n"
        "\t\t\t};\n"
        f"\t\t\tname = {name};\n"
        "\t\t};\n"
    )

# The XCBuildConfiguration marker may share a line with the previous
# config's closing `};` (original file) or stand alone (already split by
# patch_add_unit_test_target.py). Handle both: split if needed, else
# insert before the marker line.
_marker = find_unique("/* End XCBuildConfiguration section */", "XCBuildConfiguration section end")
if lines[_marker].strip().startswith("};"):
    lines[_marker] = "\t\t};\n" + cfg("Debug", DBG) + cfg("Release", REL) + "/* End XCBuildConfiguration section */\n"
else:
    lines.insert(_marker, cfg("Debug", DBG) + cfg("Release", REL))

insert_before('B10000000000000000000307 /* Build configuration list for PBXNativeTarget "NurseVaultTests" */ = {',
    f"\t\t{CFG} /* Build configuration list for PBXNativeTarget \"NurseVaultWatchUITests\" */ = {{\n"
    "\t\t\tisa = XCConfigurationList;\n"
    "\t\t\tbuildConfigurations = (\n"
    f"\t\t\t\t{DBG} /* Debug */,\n"
    f"\t\t\t\t{REL} /* Release */,\n"
    "\t\t\t);\n"
    "\t\t\tdefaultConfigurationIsVisible = 0;\n"
    "\t\t\tdefaultConfigurationName = Release;\n"
    "\t\t};\n\n",
    "configuration list")

with open(PBX, "w", encoding="utf-8") as _fh:
    _fh.write("".join(lines))
print("pbxproj patched: NurseVaultWatchUITests target added")
