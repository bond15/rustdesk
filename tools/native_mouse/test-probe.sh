#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
xcodebuild -version
xcodegen generate
work="$(mktemp -d)"
device=""
cleanup() {
  if [[ -n "$device" ]]; then
    xcrun simctl shutdown "$device" >/dev/null 2>&1 || true
    xcrun simctl delete "$device" >/dev/null 2>&1 || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT
# Create a disposable copy so we never reset an existing simulator.
xcrun simctl list devices available --json > "$work/devices.json"
python3 - "$work/devices.json" > "$work/target" <<'PY'
import json, sys
devices = json.load(open(sys.argv[1]))["devices"]
for runtime, items in sorted(devices.items(), reverse=True):
    if ".iOS-" in runtime:
        for device in items:
            if "iPhone Duo" in device["name"] and device.get("deviceTypeIdentifier"):
                print(device["deviceTypeIdentifier"], runtime)
                sys.exit(0)
sys.exit("No available iPhone Duo simulator. Check the Xcode 27.1+ runtime.")
PY
read -r model runtime < "$work/target"
device="$(xcrun simctl create "MouseProbe-$$" "$model" "$runtime")"
echo "iPhone Duo: $model / $runtime"
args=(-project MouseProbe.xcodeproj -scheme MouseProbe -configuration Debug -derivedDataPath "$work/Derived")
xcodebuild "${args[@]}" -destination "platform=iOS Simulator,id=$device" build
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$work/Derived/Build/Products/Debug-iphonesimulator/MouseProbe.app"
id=org.example.NativeMouseProbe
xcrun simctl launch "$device" "$id" --smoke-test
data="$(xcrun simctl get_app_container "$device" "$id" data)"
for _ in {1..30}; do
  if [[ -f "$data/Documents/ready.txt" ]]; then break; fi
  sleep 1
done
grep -qx ready "$data/Documents/ready.txt"
echo "Probe appeared in Simulator. No Bluetooth hardware test performed."
xcodebuild "${args[@]}" -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
