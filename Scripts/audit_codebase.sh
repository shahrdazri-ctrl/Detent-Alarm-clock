#!/usr/bin/env bash
set -euo pipefail

echo "=== DETENT STATIC ANTI-SLOP & HYGIENE AUDIT ==="
FAIL=0

# 1. Zero TODO / FIXME / TBD / placeholder / fatalError("Not implemented") in Swift sources
if grep -rnIE "TODO:|FIXME:|TBD:|fatalError\(\"Not implemented|unimplemented\(" DETENT Shared DetentWidgetExtension 2>/dev/null; then
  echo "FAIL: Found unfinished TODO/FIXME/stub markers in Swift sources!"
  FAIL=1
fi

# 2. Zero raw print() calls in production Swift targets (must use OSLog Logger)
if grep -rnIE "(^|[^a-zA-Z0-9_])print\(" DETENT Shared DetentWidgetExtension 2>/dev/null; then
  echo "FAIL: Found raw print() statements in production code; use OSLog Logger instead!"
  FAIL=1
fi

# 3. Zero forbidden AI-slop terminology in user-facing Swift UI strings
if grep -rniIE "AI Coach|AI Sleep|ChatGPT|LLM|Weekly \$|per week" DETENT Shared DetentWidgetExtension 2>/dev/null; then
  echo "FAIL: Found banned AI-slop or weekly dark-pattern copy!"
  FAIL=1
fi

# 4. Zero third-party SPM dependencies in project.yml
if grep -qE "^packages:" project.yml 2>/dev/null; then
  echo "FAIL: External SwiftPM packages detected in project.yml; DETENT must stay 100% zero-SDK!"
  FAIL=1
fi

# 5. Verify NSAlarmKitUsageDescription exists in project.yml / Info-App.plist
if ! grep -q "NSAlarmKitUsageDescription" project.yml; then
  echo "FAIL: Missing NSAlarmKitUsageDescription in project.yml!"
  FAIL=1
fi

# 6. Verify all 6 .caf alarm chimes exist (active from Milestone M2 onward)
if [ -d DETENT/Resources/Sounds ]; then
  for tone in dieter_pulse warm_marimba analog_quartz alpine_bell tape_chord heavy_brass; do
    if [ ! -s "DETENT/Resources/Sounds/${tone}.caf" ]; then
      echo "WARN/CHECK: Missing or empty DETENT/Resources/Sounds/${tone}.caf"
      if [ -f Scripts/generate_alarm_chimes.py ]; then
        FAIL=1
      fi
    fi
  done
fi

# 7. Verify all 4 generated 1024x1024 App Icons exist (active once icon script exists)
if [ -f Scripts/generate_app_icons.py ]; then
  for icon in \
    "DETENT/Resources/Assets.xcassets/AppIcon.appiconset/icon_chalk_1024.png" \
    "DETENT/Resources/Assets.xcassets/AppIconGraphite.appiconset/icon_graphite_1024.png" \
    "DETENT/Resources/Assets.xcassets/AppIconAmber.appiconset/icon_amber_1024.png" \
    "DETENT/Resources/Assets.xcassets/AppIconOP1.appiconset/icon_op1_1024.png"; do
    if [ ! -s "$icon" ]; then
      echo "FAIL: Missing generated 1024x1024 App Icon: $icon"
      FAIL=1
    fi
  done
fi

# 8. Verify Detent.storekit is valid JSON (once created)
if [ -f Config/Detent.storekit ]; then
  python3 -m json.tool Config/Detent.storekit >/dev/null || { echo "FAIL: Invalid JSON in Config/Detent.storekit"; FAIL=1; }
fi

# 9. Verify project.yml is valid YAML
python3 - <<'PY' || FAIL=1
import sys
try:
    import yaml
    with open("project.yml") as f:
        yaml.safe_load(f)
except ImportError:
    print("PyYAML not installed locally; skipping YAML parse (XcodeGen validates in CI).")
except Exception as e:
    print(f"FAIL: Invalid YAML in project.yml: {e}")
    sys.exit(1)
PY

if [ "$FAIL" -ne 0 ]; then
  echo "=== STATIC AUDIT FAILED ==="
  exit 1
fi
echo "=== STATIC AUDIT PASSED 100% ==="
