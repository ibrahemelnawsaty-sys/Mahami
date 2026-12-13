#!/bin/bash
# Builds Mahami for the iOS Simulator with xtool, runs it on an iPhone
# simulator, and saves a screenshot of each screen in English and Arabic.
# Fails if the app does not stay running after launch.
#
# Requires macOS with Xcode and xtool (brew install xtool-org/tap/xtool).
# Usage: bash .github/scripts/simulator-screenshots.sh [output-directory]
#
# Written for the bash 3.2 that ships with macOS.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
OUT_DIR="${1:-$ROOT/screenshots}"
# Seconds to let the app draw before a screenshot. CI simulators are slow.
SETTLE_SECONDS="${SETTLE_SECONDS:-6}"

cd "$ROOT"
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

echo "==> Building for the iOS Simulator"
case "$(uname -m)" in
    arm64) TRIPLE="arm64-apple-ios-simulator" ;;
    *) TRIPLE="x86_64-apple-ios-simulator" ;;
esac
xtool dev build --triple "$TRIPLE"

APP="$ROOT/xtool/Mahami.app"
if [ ! -d "$APP" ]; then
    echo "error: the build did not produce $APP" >&2
    exit 1
fi
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
echo "    built $APP ($BUNDLE_ID)"

echo "==> Choosing a simulator"
UDID="$(xcrun simctl list devices available --json | python3 "$SCRIPT_DIR/pick_simulator.py")"
xcrun simctl list devices available | grep "$UDID" || true

echo "==> Booting"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override \
    --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 || true

echo "==> Installing"
xcrun simctl install "$UDID" "$APP"

is_running() {
    local jobs
    jobs="$(xcrun simctl spawn "$UDID" launchctl list)"
    case "$jobs" in
        *"UIKitApplication:$BUNDLE_ID"*) return 0 ;;
        *) return 1 ;;
    esac
}

# Prints the app's recent log lines, to explain a crash.
diagnose() {
    echo "---- recent log lines from the app ----" >&2
    xcrun simctl spawn "$UDID" log show --last 3m --style compact \
        --predicate 'process == "Mahami"' 2>/dev/null | tail -n 80 >&2 || true
}

require_running() {
    if ! is_running; then
        echo "error: the app is not running ($1); it probably crashed on launch" >&2
        diagnose
        exit 1
    fi
}

# seed en|ar|none: replaces the app's stored tasks with sample data, or with nothing.
seed() {
    local container support
    container="$(xcrun simctl get_app_container "$UDID" "$BUNDLE_ID" data)"
    support="$container/Library/Application Support/Mahami"
    mkdir -p "$support"
    if [ "$1" = "none" ]; then
        rm -f "$support/tasks.json"
    else
        python3 "$SCRIPT_DIR/seed_tasks.py" "$1" > "$support/tasks.json"
    fi
}

# capture NAME light|dark en|ar|none [launch arguments...]
capture() {
    local name="$1" appearance="$2" sample="$3"
    shift 3
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    xcrun simctl ui "$UDID" appearance "$appearance"
    seed "$sample"
    xcrun simctl launch "$UDID" "$BUNDLE_ID" "$@"
    sleep "$SETTLE_SECONDS"
    require_running "$name"
    xcrun simctl io "$UDID" screenshot "$OUT_DIR/$name.png"
    echo "    saved $name.png"
}

echo "==> First launch"
xcrun simctl launch "$UDID" "$BUNDLE_ID"
sleep 15
require_running "first launch"

echo "==> Capturing screenshots"
# The app keeps its settings in UserDefaults, so "-key value" launch arguments
# choose the tab and the language without touching the screen.
capture 01-tasks-english        light en   -AppleLanguages "(en)" -ui.selectedTab tasks
capture 02-overview-english     light en   -AppleLanguages "(en)" -ui.selectedTab overview
capture 03-settings-english     light en   -AppleLanguages "(en)" -ui.selectedTab settings
capture 04-tasks-arabic-dark    dark  ar   -AppleLanguages "(ar)" -AppleLocale ar_SA -ui.selectedTab tasks
capture 05-overview-arabic-dark dark  ar   -AppleLanguages "(ar)" -AppleLocale ar_SA -ui.selectedTab overview
capture 06-settings-arabic      light ar   -AppleLanguages "(ar)" -AppleLocale ar_SA -ui.selectedTab settings
capture 07-tasks-in-app-arabic  light ar   -AppleLanguages "(en)" -settings.language ar -ui.selectedTab tasks
capture 08-empty-list           light none -AppleLanguages "(en)" -ui.selectedTab tasks

xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
echo "==> Done. Screenshots are in $OUT_DIR"
ls -l "$OUT_DIR"
