#!/usr/bin/env bash
# Download a CI build of Versae and open it in the iPhone Simulator.
# No need to check out the branch or build anything yourself.
#
#   scripts/try-build.sh            latest build of main
#   scripts/try-build.sh 12         latest build of pull request #12
#   scripts/try-build.sh my-branch  latest build of a branch
#   scripts/try-build.sh --local    the build from your last scripts/ci.sh run
#
# Needs: Xcode with an iOS Simulator, and the GitHub CLI (gh) logged in.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="versae-app/astrology-app"
BUNDLE_ID="com.versae.Versae"
DEVICE="${DEVICE:-iPhone 17}"
TARGET="${1:-main}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [[ "$TARGET" == "--local" ]]; then
    ditto -x -k "$ROOT/build/Versae-simulator.zip" "$WORK"
else
    if [[ "$TARGET" =~ ^[0-9]+$ ]]; then
        BRANCH="$(gh pr view "$TARGET" --repo "$REPO" --json headRefName --jq .headRefName)"
        echo "==> PR #$TARGET is branch '$BRANCH'"
    else
        BRANCH="$TARGET"
    fi

    RUN_ID="$(gh run list --repo "$REPO" --workflow ci.yml --branch "$BRANCH" --status success \
        --limit 1 --json databaseId --jq '.[0].databaseId // empty')"
    if [[ -z "$RUN_ID" ]]; then
        echo "No successful CI build found for '$BRANCH'." >&2
        echo "Check https://github.com/$REPO/actions — it may still be building, or it failed." >&2
        exit 1
    fi

    echo "==> Downloading build from CI run $RUN_ID"
    gh run download "$RUN_ID" --repo "$REPO" --name versae-simulator --dir "$WORK/artifact"
    ditto -x -k "$WORK/artifact/Versae-simulator.zip" "$WORK"
fi

echo "==> Build info"
sed 's/^/    /' "$WORK/build-info.txt"

UDID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
devices = [d for runtime, ds in json.load(sys.stdin)["devices"].items()
           if "iOS" in runtime for d in ds if d["name"] == name]
booted = [d for d in devices if d["state"] == "Booted"]
print((booted or devices or [{"udid": ""}])[-1]["udid"])
' "$DEVICE")"
if [[ -z "$UDID" ]]; then
    echo "No '$DEVICE' simulator found. Pick one with DEVICE=\"iPhone 18 Pro Max\" $0 $*" >&2
    exit 1
fi

echo "==> Opening in $DEVICE simulator"
xcrun simctl boot "$UDID" 2>/dev/null || true
# Xcode 27 shows simulators in DeviceHub; older Xcode versions use Simulator.app.
for viewer in "Applications/DeviceHub.app" "Developer/Applications/Simulator.app"; do
    if [[ -d "$(xcode-select -p)/../$viewer" ]]; then
        open "$(xcode-select -p)/../$viewer"
        break
    fi
done
xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl install "$UDID" "$WORK/Versae.app"
xcrun simctl launch "$UDID" "$BUNDLE_ID" >/dev/null
echo "==> Versae is running in the simulator"
