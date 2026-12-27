#!/usr/bin/env bash
# Build, test, and package a simulator build of Versae — the same steps CI runs.
#
#   scripts/ci.sh              build + test + package
#   SKIP_TESTS=1 scripts/ci.sh build + package only
#
# Each run uses its own throwaway simulator, so several runs can happen at once.
# Output goes to build/:
#   build/Versae-simulator.zip   the app, ready for scripts/try-build.sh
#   build/TestResults.xcresult   test results (open in Xcode for details)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/Versae/Versae.xcodeproj"
SCHEME="Versae"
DEVICE_TYPE="${DEVICE_TYPE:-iPhone 17}"
OUT="$ROOT/build"
DERIVED="$OUT/DerivedData"

rm -rf "$OUT"
mkdir -p "$OUT"

echo "==> $(xcodebuild -version | head -1), $(sw_vers -productName) $(sw_vers -productVersion)"

SIM_NAME="versae-ci-${GITHUB_RUN_ID:-local}-$$"
SIM_ID="$(xcrun simctl create "$SIM_NAME" "$DEVICE_TYPE")"
cleanup() { xcrun simctl delete "$SIM_ID" >/dev/null 2>&1 || true; }
trap cleanup EXIT
echo "==> Using throwaway simulator $SIM_NAME ($DEVICE_TYPE)"

XCODEBUILD=(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Debug
    -destination "platform=iOS Simulator,id=$SIM_ID" -derivedDataPath "$DERIVED")

echo "==> Building"
"${XCODEBUILD[@]}" build-for-testing

if [[ "${SKIP_TESTS:-0}" != "1" ]]; then
    echo "==> Testing"
    "${XCODEBUILD[@]}" test-without-building -resultBundlePath "$OUT/TestResults.xcresult"
fi

echo "==> Packaging simulator build"
APP="$DERIVED/Build/Products/Debug-iphonesimulator/Versae.app"
BRANCH="${BRANCH_NAME:-$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)}"
COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
cat > "$OUT/build-info.txt" <<EOF
branch=$BRANCH
commit=$COMMIT
built=$(date -u +%Y-%m-%dT%H:%M:%SZ)
xcode=$(xcodebuild -version | head -1)
EOF
STAGE="$OUT/package"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
cp "$OUT/build-info.txt" "$STAGE/"
(cd "$STAGE" && ditto -c -k --sequesterRsrc . "$OUT/Versae-simulator.zip")
rm -rf "$STAGE"

echo "==> Done: build/Versae-simulator.zip ($BRANCH @ ${COMMIT:0:7})"
