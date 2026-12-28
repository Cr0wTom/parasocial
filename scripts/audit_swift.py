#!/usr/bin/env python3
"""Standalone SwiftUI audit: zero brutalist/backend/placebo leftovers, iOS 26 guards, pbxproj, Info.plist."""

from __future__ import annotations

import plistlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IOS_ROOT = ROOT / "ios" / "Parasocial"
SWIFT_SOURCES = IOS_ROOT / "Sources"
INFO_PLIST = IOS_ROOT / "Info.plist"
PBXPROJ = IOS_ROOT / "Parasocial.xcodeproj" / "project.pbxproj"

FORBIDDEN_PATTERNS = [
    (r"FF3B00", "brutalist signal hex"),
    (r"BrutalistTheme", "brutalist theme reference"),
    (r"cornerRadius\(0\)", "0pt corner radius"),
    (r"\[ APPROVE \]", "bracketed approve label"),
    (r"\[ KILL \]", "bracketed kill label"),
    (r"\[ TEST VOICE \]", "bracketed test voice label"),
    (r"ERR //", "terminal error prefix"),
    (r"NODE //", "terminal node prefix"),
    (r"ultraThinMaterial", "iOS 18 ultraThinMaterial blur"),
    (r"TranscriptionModelPreset", "placebo model picker"),
    (r"hexDownloadProgress", "simulated download progress"),
    (r"ParasocialAPIClient", "legacy backend API client"),
    (r"ErrandApprovalSheet", "legacy backend errand sheet"),
    (r"Optional Pi Node", "legacy Pi node UI copy"),
    (r"100\.127\.", "personal Tailscale IP"),
]

IOS26_APIS = [
    "SpeechAnalyzer",
    "SpeechTranscriber",
    "AssetInventory",
    "SystemLanguageModel",
    "LanguageModelSession",
    "GlassEffectContainer",
    ".glassEffect(",
    ".buttonStyle(.glass",
    ".safeAreaBar(",
]


def check_no_forbidden_patterns() -> list[str]:
    errors: list[str] = []
    for path in sorted(SWIFT_SOURCES.rglob("*.swift")):
        text = path.read_text(encoding="utf-8")
        for pattern, label in FORBIDDEN_PATTERNS:
            if re.search(pattern, text):
                errors.append(f"{path.relative_to(ROOT)}: found {label} ({pattern})")
        if "download" in path.name.lower() and "Task.sleep" in text:
            errors.append(f"{path.relative_to(ROOT)}: contains Task.sleep in download path")
        if path.name in ("AppState.swift", "NodeView.swift", "SystemView.swift") and "Task.sleep" in text:
            errors.append(f"{path.relative_to(ROOT)}: forbidden Task.sleep simulated delay")
    return errors


def check_ios26_availability_guards() -> list[str]:
    errors: list[str] = []
    for path in sorted(SWIFT_SOURCES.rglob("*.swift")):
        text = path.read_text(encoding="utf-8")
        for api in IOS26_APIS:
            if api in text and "available(iOS 26" not in text:
                errors.append(
                    f"{path.relative_to(ROOT)}: uses '{api}' without #available(iOS 26, *) guard"
                )
    return errors


def check_info_plist() -> list[str]:
    errors: list[str] = []
    with INFO_PLIST.open("rb") as fh:
        plist = plistlib.load(fh)
    for key in (
        "NSMicrophoneUsageDescription",
        "NSSpeechRecognitionUsageDescription",
    ):
        if not plist.get(key):
            errors.append(f"Info.plist missing {key}")
    if plist.get("LSRequiresIPhoneOS") is not True:
        errors.append("Info.plist missing LSRequiresIPhoneOS=true")
    appicon_json = IOS_ROOT / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json"
    if not appicon_json.is_file() or '"filename"' not in appicon_json.read_text(encoding="utf-8"):
        errors.append("AppIcon.appiconset/Contents.json missing icon filename")
    appicon_png = IOS_ROOT / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    if not appicon_png.is_file():
        errors.append("Missing 1024x1024 AppIcon.png in AppIcon.appiconset")
    return errors


def check_pbxproj_integrity() -> list[str]:
    errors: list[str] = []
    if not PBXPROJ.is_file():
        return [f"Missing {PBXPROJ.relative_to(ROOT)}"]
    pbx = PBXPROJ.read_text(encoding="utf-8")
    file_ref_block = re.search(
        r"/\* Begin PBXFileReference section \*/(.*?)/\* End PBXFileReference section \*/",
        pbx,
        flags=re.DOTALL,
    )
    if file_ref_block:
        for line in file_ref_block.group(1).splitlines():
            if "isa = PBXBuildFile" in line:
                errors.append("project.pbxproj has 'isa = PBXBuildFile' inside PBXFileReference section")
    for path in sorted((SWIFT_SOURCES).rglob("*.swift")):
        if path.name not in pbx:
            errors.append(f"project.pbxproj missing reference to {path.name}")
    return errors


def check_four_slider_schema() -> list[str]:
    errors: list[str] = []
    models_swift = (SWIFT_SOURCES / "ParasocialCore" / "Models.swift").read_text(encoding="utf-8")
    for expected in ("verbosity", "snark", "proactivity", "warmth"):
        if expected not in models_swift:
            errors.append(f"Models.swift missing slider field '{expected}'")
    if "autonomy" in models_swift:
        errors.append("Models.swift still references legacy 'autonomy' slider")
    return errors


def main() -> int:
    errors: list[str] = []
    errors.extend(check_no_forbidden_patterns())
    errors.extend(check_ios26_availability_guards())
    errors.extend(check_info_plist())
    errors.extend(check_pbxproj_integrity())
    errors.extend(check_four_slider_schema())

    if errors:
        for err in errors:
            print(f"FAIL: {err}")
        return 1
    print(
        "SWIFT_AUDIT_PASS: pure-iOS zero-backend, 4-slider schema, "
        "iOS 26 guards, pbxproj integrity, and Info.plist verified."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
