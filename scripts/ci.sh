#!/usr/bin/env bash
# Build, test, and package a simulator build of Versae — the same steps CI runs.
#
#   scripts/ci.sh              build + test + package
#   SKIP_TESTS=1 scripts/ci.sh build + package only
#
# Tests run on a dedicated simulator (one per CI runner, one for local runs) that is
# reused between runs, so it's already set up, and shut down afterwards to free memory.
# Output goes to build/:
#   build/Versae-simulator.zip   the app, ready for scripts/try-build.sh
#   build/TestResults.xcresult   test results (open in Xcode for details)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/Versae/Versae.xcodeproj"
SCHEME="Versae"
DEVICE_TYPE="${DEVICE_TYPE:-iPhone 17}"
OUT="$ROOT/build"
DERIVED="${DERIVED_DATA_PATH:-$HOME/Library/Developer/Xcode/DerivedData/Versae-ci}"
PACKAGES="${SOURCE_PACKAGES_PATH:-$DERIVED/SourcePackages}"

rm -rf "$OUT"
mkdir -p "$OUT"

# Read the full output: piping xcodebuild into `head` makes it crash with a broken pipe.
XCODE_VERSION="$(xcodebuild -version)"
XCODE_VERSION="${XCODE_VERSION%%$'\n'*}"
echo "==> $XCODE_VERSION, $(sw_vers -productName) $(sw_vers -productVersion)"

SIM_NAME="versae-ci-${RUNNER_NAME:-local}"
SIM_ID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
for ds in json.load(sys.stdin)["devices"].values():
    for d in ds:
        if d["name"] == sys.argv[1]:
            print(d["udid"]); raise SystemExit
' "$SIM_NAME")"
if [[ -z "$SIM_ID" ]]; then
    SIM_ID="$(xcrun simctl create "$SIM_NAME" "$DEVICE_TYPE")"
    echo "==> Created simulator $SIM_NAME ($DEVICE_TYPE)"
fi
cleanup() { xcrun simctl shutdown "$SIM_ID" >/dev/null 2>&1 || true; }
trap cleanup EXIT
# Start booting now; it finishes while the app builds. Booting an already-booted simulator fails harmlessly.
echo "==> Booting simulator $SIM_NAME"
xcrun simctl boot "$SIM_ID" 2>/dev/null || true

# The simulator supports both arm64 and x86_64; pin the host architecture so the
# destination is unambiguous and build and test always use the same one.
XCODEBUILD=(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug
    -destination "platform=iOS Simulator,id=$SIM_ID,arch=$(uname -m)" -derivedDataPath "$DERIVED"
    -clonedSourcePackagesDirPath "$PACKAGES" -onlyUsePackageVersionsFromResolvedFile)

# Use exactly the package versions in Package.resolved; fails if it's out of date.
echo "==> Resolving packages"
"${XCODEBUILD[@]}" -resolvePackageDependencies

echo "==> Building"
"${XCODEBUILD[@]}" build-for-testing

if [[ "${SKIP_TESTS:-0}" != "1" ]]; then
    xcrun simctl bootstatus "$SIM_ID" >/dev/null
    echo "==> Testing"
    # Run on the simulator booted above. Parallel testing would clone and cold-boot a new
    # simulator instead; Swift Testing still runs the tests in parallel inside the app.
    "${XCODEBUILD[@]}" test-without-building -parallel-testing-enabled NO \
        -resultBundlePath "$OUT/TestResults.xcresult"
    xcrun xcresulttool get test-results summary --path "$OUT/TestResults.xcresult" | python3 -c '
import json, sys
s = json.load(sys.stdin)
print("==> Tests {}: {} passed, {} failed, {} skipped".format(
    s["result"].lower(), s["passedTests"], s["failedTests"], s["skippedTests"]))'
fi

echo "==> Packaging simulator build"
APP="$DERIVED/Build/Products/Debug-iphonesimulator/Versae.app"
BRANCH="${BRANCH_NAME:-$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)}"
COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
cat > "$OUT/build-info.txt" <<EOF
branch=$BRANCH
commit=$COMMIT
built=$(date -u +%Y-%m-%dT%H:%M:%SZ)
xcode=$XCODE_VERSION
EOF
STAGE="$OUT/package"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
cp "$OUT/build-info.txt" "$STAGE/"
(cd "$STAGE" && ditto -c -k --sequesterRsrc . "$OUT/Versae-simulator.zip")
rm -rf "$STAGE"

echo "==> Done: build/Versae-simulator.zip ($BRANCH @ ${COMMIT:0:7})"
