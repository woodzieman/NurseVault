#!/usr/bin/env python3
"""One-off: add the NurseVaultTests unit-test target to project.pbxproj.

Line-based insertion anchored on unique substrings (not whole-line
matches), so whitespace/ID-length drift can't abort it midway. The
target already exists in the committed project (v5.14.0); this script
now exits cleanly if it is present, and is kept as documentation of how
the target was added.

NOTE (seventh-pass audit): the XCBuildConfiguration section marker
shares a line with the previous configuration's closing `};`, so the
new configs must be inserted AFTER that line — inserting before it
nests them inside the previous configuration and Xcode ignores them.
"""
# NOTE: builtin open() only — pathlib is broken by the studio sandbox shim.
PBX = "NurseVault.xcodeproj/project.pbxproj"
with open(PBX, "r", encoding="utf-8") as _fh:
    _text = _fh.read()
if "B10000000000000000000300 /* NurseVaultTests */" in _text:
    print("NurseVaultTests target already present — nothing to do")
    raise SystemExit(0)
lines = _text.splitlines(keepends=True)

TGT = "B10000000000000000000300"   # PBXNativeTarget
PROD = "B10000000000000000000301"  # PBXFileReference (.xctest)
SYNC = "B10000000000000000000302"  # PBXFileSystemSynchronizedRootGroup
SRC = "B10000000000000000000303"   # PBXSourcesBuildPhase
FRM = "B10000000000000000000304"   # PBXFrameworksBuildPhase
BF = "B10000000000000000000305"    # PBXBuildFile (XCTest.framework)
DEP = "B10000000000000000000306"   # PBXTargetDependency
CFG = "B10000000000000000000307"   # XCConfigurationList
DBG = "B10000000000000000000308"   # XCBuildConfiguration Debug
REL = "B10000000000000000000309"   # XCBuildConfiguration Release
PROXY = "B10000000000000000000310" # PBXContainerItemProxy
HOST = "A10000000000000000000120"  # NurseVault app target
XCTEST = "A1000000000000000000224" # XCTest.framework file ref

def find_unique(needle, what):
    hits = [i for i, l in enumerate(lines) if needle in l]
    assert len(hits) == 1, f"{what}: expected 1 hit for {needle!r}, got {len(hits)}"
    return hits[0]

def insert_after(needle, block, what):
    i = find_unique(needle, what)
    lines.insert(i + 1, block)

def insert_before(needle, block, what):
    i = find_unique(needle, what)
    lines.insert(i, block)

# 1. PBXBuildFile for XCTest.framework (new target's Frameworks phase).
insert_after("0233 /* XCTest.framework in Frameworks */ = {isa = PBXBuildFile",
    f"\t\t{BF} /* XCTest.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {XCTEST} /* XCTest.framework */; }};\n",
    "XCTest PBXBuildFile")

# 2. Container item proxy for the host dependency (insert before the
#    existing UITests proxy).
insert_before("A1000000000000000000252 /* PBXContainerItemProxy */ = {",
    f"\t\t{PROXY} /* PBXContainerItemProxy */ = {{\n"
    "\t\t\tcontainerPortal = A10000000000000000000101 /* Project object */;\n"
    "\t\t\tproxyType = 1;\n"
    f"\t\t\tremoteGlobalIDString = {HOST};\n"
    "\t\t\tremoteInfo = NurseVault;\n"
    "\t\t};\n\n",
    "host container proxy")

# 3. .xctest product file reference.
insert_after("A1000000000000000000220 /* NurseVaultUITests.xctest */ = {isa = PBXFileReference",
    f"\t\t{PROD} /* NurseVaultTests.xctest */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.cfbundle; path = NurseVaultTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};\n",
    ".xctest file reference")

# 4. Synchronized root group for the NurseVaultTests/ folder.
insert_after("A10000000000000000000108 /* Sources/Widget */ = {isa = PBXFileSystemSynchronizedRootGroup",
    f"\t\t{SYNC} /* NurseVaultTests */ = {{isa = PBXFileSystemSynchronizedRootGroup; explicitFileTypes = {{}}; explicitFolders = (); path = NurseVaultTests; sourceTree = \"<group>\"; }};\n",
    "synchronized group")

# 5. Frameworks build phase.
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

# 6. Main group + Products children.
insert_after("A1000000000000000000225 /* AppUITests */,",
    f"\t\t\t\t{SYNC} /* NurseVaultTests */,\n", "main group child")
insert_after("A1000000000000000000220 /* NurseVaultUITests.xctest */,",
    f"\t\t\t\t{PROD} /* NurseVaultTests.xctest */,\n", "products child")

# 7. Native target.
insert_before("/* End PBXNativeTarget section */",
    f"\t\t{TGT} /* NurseVaultTests */ = {{\n"
    "\t\t\tisa = PBXNativeTarget;\n"
    f"\t\t\tbuildConfigurationList = {CFG} /* Build configuration list for PBXNativeTarget \"NurseVaultTests\" */;\n"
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
    f"\t\t\t\t{SYNC} /* NurseVaultTests */,\n"
    "\t\t\t);\n"
    "\t\t\tname = NurseVaultTests;\n"
    "\t\t\tproductName = NurseVaultTests;\n"
    f"\t\t\tproductReference = {PROD} /* NurseVaultTests.xctest */;\n"
    '\t\t\tproductType = "com.apple.product-type.bundle.unit-test";\n'
    "\t\t};\n",
    "native target")

# 8. Project targets list.
insert_after("A1000000000000000000250 /* NurseVaultUITests */,",
    f"\t\t\t\t{TGT} /* NurseVaultTests */,\n", "project targets")

# 9. Target dependency on the host app.
insert_before("/* End PBXTargetDependency section */",
    f"\t\t{DEP} /* PBXTargetDependency */ = {{\n"
    "\t\t\tisa = PBXTargetDependency;\n"
    "\t\t\tplatformFilter = ios;\n"
    f"\t\t\ttarget = {HOST} /* NurseVault */;\n"
    f"\t\t\ttargetProxy = {PROXY} /* PBXContainerItemProxy */;\n"
    "\t\t};\n",
    "target dependency")

# 10. Sources build phase (empty; the synchronized group supplies files).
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
        "\t\t\t\tCURRENT_PROJECT_VERSION = 119;\n"
        "\t\t\t\tDEVELOPMENT_TEAM = 2LFBN27WK8;\n"
        "\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n"
        "\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;\n"
        "\t\t\t\tMACOSX_DEPLOYMENT_TARGET = 14.0;\n"
        "\t\t\t\tMARKETING_VERSION = 5.13.2;\n"
        "\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.josephwoods.nursevault.Tests;\n"
        '\t\t\t\tPRODUCT_BUNDLE_PACKAGE_TYPE = com.apple.product-type.bundle.unit-test;\n'
        "\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";\n"
        "\t\t\t\tSDKROOT = auto;\n"
        "\t\t\t\tSUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";\n"
        "\t\t\t\tSWIFT_VERSION = 6.0;\n"
        "\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";\n"
        "\t\t\t\tTEST_HOST = \"$(BUILT_PRODUCTS_DIR)/NurseVault.app/NurseVault\";\n"
        "\t\t\t\tTEST_TARGET_NAME = NurseVault;\n"
        "\t\t\t};\n"
        f"\t\t\tname = {name};\n"
        "\t\t};\n"
    )

# 11. Build configurations + configuration list. The marker line
# carries the previous configuration's closing `};` on the same line,
# so split it: keep the `};` closing the old config, put the new
# configs inside the section, then the marker on its own line. (A plain
# insert_before would nest the new configs inside the old one.)
_marker = find_unique("/* End XCBuildConfiguration section */",
                      "XCBuildConfiguration section end")
_marker_line = lines[_marker]
assert _marker_line.strip().startswith("};"), _marker_line
lines[_marker] = "\t\t};\n" + cfg("Debug", DBG) + cfg("Release", REL) \
    + "/* End XCBuildConfiguration section */\n"
insert_before('A1000000000000000000260 /* Build configuration list for PBXNativeTarget "NurseVaultUITests" */ = {',
    f"\t\t{CFG} /* Build configuration list for PBXNativeTarget \"NurseVaultTests\" */ = {{\n"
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
print("pbxproj patched: NurseVaultTests target added")
